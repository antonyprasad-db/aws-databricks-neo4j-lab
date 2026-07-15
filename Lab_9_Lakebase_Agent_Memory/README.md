# Lab 9: Lakebase as the Agent-Memory Layer

Give the agent a **durable, cross-session memory** and an **operational store of record** using **Lakebase** (Databricks managed Postgres) — complementing AgentCore's in-flight memory and the Neo4j knowledge graph.

> **Where this fits:** Labs 4–8 give the agent a runtime (AgentCore), analytics (Databricks/Genie), and a graph (Neo4j). What's missing is a low-latency operational/transactional layer for durable agent state. This lab adds it, completing the "better together" story for production agents. See [`docs/BETTER_TOGETHER.md`](../docs/BETTER_TOGETHER.md).

**Duration:** ~40 minutes

---

## Why three stores, not one

A production agent needs three stores with **different semantics** — this lab keeps them visibly distinct rather than collapsing everything into one "memory" box:

| Store | Backend | Holds | Access pattern |
|-------|---------|-------|----------------|
| **Operational state** | **Lakebase** (Postgres) | Current work orders, assignments, workflow status | Low-latency read/write, store of record |
| **Durable memory** | **Lakebase** (Postgres) | Decisions, preferences, lessons, entity facts | Point lookups, "what do I already know?" |
| **Analytical graph + lakehouse** | **Neo4j + Delta** | Historical patterns, aggregate insight, relationships | Multi-hop traversal, aggregation |

> **Design principle — grounded, expirable memory.** Every durable-memory row carries **provenance** (`source_event_id` / `source_decision_id` / `source_uri`) and **lifecycle** fields (`valid_from`, `valid_to`, `confidence`, `status`). So a memory can always point back to the event or decision that produced it, and can be **aged out** rather than lingering as an ungrounded fact. Neo4j keeps an edge back to the same source id, so graph retrieval can resurface the grounding, and **Unity Catalog governs the lineage** across both stores.
>
> _This layering — raw evidence → durable memory → derived insight, kept distinct but connected — was sharpened by community feedback on [issue #3](https://github.com/neo4j-partners/aws-databricks-neo4j-lab/issues/3) (thanks [@hegu-1](https://github.com/hegu-1) and the [personal-memory-vault-starter](https://github.com/hegu-1/personal-memory-vault-starter) pattern)._

---

## Notebooks

| Notebook | Description | Required For |
|----------|-------------|--------------|
| [`01_lakebase_agent_memory.ipynb`](01_lakebase_agent_memory.ipynb) | Provision Lakebase, create the memory schema, seed operational + durable memory from the Aircraft Digital Twin, and link each memory back to its Neo4j source | This lab |

Schema DDL: [`setup/schema.sql`](setup/schema.sql). The notebook loads this from the local file when run inside a repo/Databricks Repo checkout, and falls back to fetching it from GitHub if you imported just the notebook on its own — so it runs either way.

---

## Prerequisites

Before starting this lab, ensure you have:

- [ ] Completed **Lab 5** (Aircraft data loaded into Neo4j) — provides the `MaintenanceEvent` nodes this lab grounds memory against
- [ ] Neo4j Aura credentials from Lab 1 (URI, username, password)
- [ ] Access to the shared Databricks workspace with **Lakebase enabled**
- [ ] A running personal compute cluster

---

## Quick Start

1. **Clone** the lab notebook into your Databricks home directory
2. **Attach** your compute cluster
3. **Run** `01_lakebase_agent_memory.ipynb` — fill in the Configuration cell (Lakebase + Neo4j) and **Run All**
4. **Inspect** the `agent_memory` schema in Lakebase and the new `:GROUNDED_BY` edges in Neo4j Aura

---

## Step-by-Step Instructions

### Step 1: Provision the Lakebase database

The Configuration cell creates (or connects to) a Lakebase Postgres instance and applies [`setup/schema.sql`](setup/schema.sql), which defines:

- `work_order` — operational state, keyed to aircraft / system / component and the `source_event_id` that opened it
- `agent_memory_node` — durable memory with mandatory-by-design provenance + lifecycle fields
- `current_memory` — a view exposing only **grounded and currently-valid** memories
- `expire_memory(...)` — ages a memory out (sets `status='expired'`, stamps `valid_to`) instead of deleting it

### Step 2: Seed operational state from maintenance events

The notebook reads open `MaintenanceEvent`s (Neo4j) and materializes them as `work_order` rows in Lakebase, carrying `source_event_id` so every work order traces back to the event that created it.

### Step 3: Write durable memory — grounded

As the agent reasons over a fault, it records **decisions** and **lessons** as `agent_memory_node` rows. Each row must set at least one provenance field (`source_event_id`, `source_decision_id`, or `source_uri`) — the schema enforces this with a `CHECK` constraint, so an ungrounded memory cannot be written.

### Step 4: Link memory back into the graph

For each grounded memory, the notebook creates a Neo4j edge

```cypher
MATCH (e:MaintenanceEvent {id: $source_event_id})
MERGE (m:AgentMemory {memory_id: $memory_id})
MERGE (m)-[:GROUNDED_BY]->(e)
```

so graph retrieval can traverse from a memory to the event (and onward to the aircraft/component/flight) that justifies it.

### Step 5: Age a memory out

Call `expire_memory('<memory_id>')` to demonstrate lifecycle: the row leaves `current_memory` but remains in the table (and the `:GROUNDED_BY` edge still resolves), preserving the audit trail.

### Step 6: Query "what do I already know?"

Finally, the agent queries `current_memory` for a given aircraft/component before acting — showing how durable memory shortcuts repeated reasoning while staying grounded and current.

---

## What you built

- A **governed operational + durable memory layer** in Lakebase, distinct from analytics and in-flight memory
- **Provenance and lifecycle** on every memory, so nothing becomes an ungrounded or stale fact
- A **graph edge back to source**, so Neo4j retrieval always resurfaces the grounding — with Unity Catalog governing lineage across Lakebase and the lakehouse

---

## Clean Up

Drop the `agent_memory` schema in Lakebase and remove the `:AgentMemory` nodes / `:GROUNDED_BY` edges in Neo4j (the final notebook cell does both). If you provisioned a dedicated Lakebase instance for this lab, delete it to avoid ongoing cost.
