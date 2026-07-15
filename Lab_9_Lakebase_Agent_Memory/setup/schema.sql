-- Lab 9 — Lakebase Agent Memory schema
-- ---------------------------------------------------------------------------
-- Lakebase (Databricks managed Postgres) as the operational / durable
-- agent-memory layer for the Aircraft Digital Twin workshop.
--
-- Design principle (see this lab's README): a production agent needs THREE
-- stores with different semantics, kept visibly distinct:
--
--   1. OPERATIONAL STATE  -> Lakebase (this file)   current work orders,
--                                                   assignments, workflow status
--   2. DURABLE MEMORY      -> Lakebase (this file)   decisions, preferences,
--                                                   lessons, entity facts
--   3. ANALYTICAL GRAPH +  -> Neo4j + Delta          historical patterns and
--      LAKEHOUSE                                     aggregate insight
--
-- Every durable-memory row carries PROVENANCE + LIFECYCLE fields so a memory
-- can always point back to the event or decision that produced it, and can be
-- aged out rather than lingering as an ungrounded fact. Neo4j keeps an edge
-- back to the same source id, so graph retrieval can resurface the grounding;
-- Unity Catalog governs lineage across both stores.
-- ---------------------------------------------------------------------------

CREATE SCHEMA IF NOT EXISTS agent_memory;
SET search_path TO agent_memory;

-- ===========================================================================
-- 1) OPERATIONAL STATE
--    The agent's live store of record: what work is open, who owns it, status.
--    Keyed to Aircraft Digital Twin entities (aircraft tail numbers, systems,
--    components, maintenance events).
-- ===========================================================================
CREATE TABLE IF NOT EXISTS work_order (
    work_order_id      TEXT PRIMARY KEY,
    aircraft_tail      TEXT        NOT NULL,          -- e.g. 'N95040A'
    system_id          TEXT,                          -- e.g. 'ENG-1'
    component_id       TEXT,                          -- e.g. 'TURB-014'
    -- source maintenance event this work order was opened from (graph grounding)
    source_event_id    TEXT,                          -- MaintenanceEvent id in Neo4j
    title              TEXT        NOT NULL,
    priority           TEXT        NOT NULL DEFAULT 'normal'
                       CHECK (priority IN ('low','normal','high','critical')),
    status             TEXT        NOT NULL DEFAULT 'open'
                       CHECK (status IN ('open','assigned','in_progress','blocked','closed')),
    assignee           TEXT,                          -- technician / agent id
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    closed_at          TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS ix_work_order_aircraft ON work_order (aircraft_tail);
CREATE INDEX IF NOT EXISTS ix_work_order_status   ON work_order (status);
CREATE INDEX IF NOT EXISTS ix_work_order_source   ON work_order (source_event_id);

-- ===========================================================================
-- 2) DURABLE MEMORY
--    Decisions, preferences, lessons, and entity facts the agent should carry
--    across sessions. Provenance + lifecycle fields are mandatory-by-design so
--    memories stay grounded and expirable.
-- ===========================================================================
CREATE TABLE IF NOT EXISTS agent_memory_node (
    memory_id          TEXT PRIMARY KEY,
    memory_type        TEXT        NOT NULL
                       CHECK (memory_type IN ('decision','preference','lesson','entity_fact')),
    subject            TEXT        NOT NULL,          -- what/who this memory is about
    content            TEXT        NOT NULL,          -- the memory itself

    -- entity linkage (lets a memory attach to a twin entity)
    aircraft_tail      TEXT,
    component_id       TEXT,

    -- PROVENANCE: where did this memory come from? at least one should be set.
    source_event_id    TEXT,                          -- grounding event (Neo4j MaintenanceEvent, sensor anomaly, ...)
    source_decision_id TEXT,                          -- decision/work-order that produced it
    source_uri         TEXT,                          -- optional raw-evidence pointer (doc, run, notebook)

    -- LIFECYCLE: when is this memory valid, and how much do we trust it?
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    valid_from         TIMESTAMPTZ NOT NULL DEFAULT now(),
    valid_to           TIMESTAMPTZ,                    -- NULL = still valid; set to age a memory out
    confidence         NUMERIC(3,2) NOT NULL DEFAULT 0.80
                       CHECK (confidence >= 0 AND confidence <= 1),
    status             TEXT        NOT NULL DEFAULT 'active'
                       CHECK (status IN ('active','superseded','retracted','expired')),
    superseded_by      TEXT REFERENCES agent_memory_node (memory_id),

    CONSTRAINT chk_has_provenance
        CHECK (source_event_id IS NOT NULL
               OR source_decision_id IS NOT NULL
               OR source_uri IS NOT NULL)
);

CREATE INDEX IF NOT EXISTS ix_mem_type     ON agent_memory_node (memory_type);
CREATE INDEX IF NOT EXISTS ix_mem_aircraft ON agent_memory_node (aircraft_tail);
CREATE INDEX IF NOT EXISTS ix_mem_source   ON agent_memory_node (source_event_id);
-- "currently valid" memories: active and not past their valid_to
CREATE INDEX IF NOT EXISTS ix_mem_active   ON agent_memory_node (status, valid_to);

-- Convenience view: only memories that are grounded and currently valid.
CREATE OR REPLACE VIEW current_memory AS
SELECT *
FROM   agent_memory_node
WHERE  status = 'active'
  AND  (valid_to IS NULL OR valid_to > now());

-- ---------------------------------------------------------------------------
-- Lifecycle helper: age a memory out instead of deleting it (keeps the audit
-- trail and lets the graph edge remain pointing at a superseded node).
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION expire_memory(p_memory_id TEXT, p_reason TEXT DEFAULT NULL)
RETURNS void AS $$
    UPDATE agent_memory_node
    SET    status   = 'expired',
           valid_to = COALESCE(valid_to, now())
    WHERE  memory_id = p_memory_id;
$$ LANGUAGE sql;
