# Better Together: Databricks + AWS + Neo4j

A reference for how the three platforms combine in this lab — and which component
owns which job. The agent portion of an AWS + Databricks + Neo4j stack can read as
"muddy" because three different agent/AI surfaces show up (AgentCore, Agent Bricks,
Genie). This doc draws clean lines so learners know what each piece does, when it is
invoked, and why all three are present.

> This is an architecture/orientation doc. It does not change any existing lab steps —
> the runnable labs (1, 4, 5, 6, 7, 8) remain the source of truth for the hands-on flow.

## The one-paragraph version

**AWS** provides the secure runtime and model access; **Databricks** provides the
governed Lakehouse, analytics, and the multi-agent surface; **Neo4j** provides the
knowledge graph. Data lands and is governed once in the **Databricks Lakehouse**
(Unity Catalog), the richly connected entities are projected into **Neo4j Aura** for
graph traversal, and agents reason over both through a single supervisor — with
**Amazon Bedrock** models reached through a governed gateway. The result is one
governed path from raw telemetry to a production agent, with no platform doing a job
it is not built for.

## Who does what

| Layer | Component | Job in this stack |
|-------|-----------|-------------------|
| Model access | **Amazon Bedrock** | Foundation models (Claude, etc.) for agent reasoning |
| Agent runtime | **AWS Bedrock AgentCore** | Serverless runtime, identity, memory, and Gateway for tools/MCP — *how an agent runs and authenticates* |
| Multi-agent surface | **Databricks Agent Bricks** | No-code supervisor that routes a question to the right specialist and synthesizes a combined answer — *which tool answers* |
| NL analytics | **Databricks Genie** (Genie One) | Natural-language → SQL over governed Lakehouse tables — *the business-facing analytics surface* |
| Time-series + analytics | **Databricks Lakehouse** (Delta + Unity Catalog) | High-volume sensor telemetry, aggregations, trends; one governance plane |
| Knowledge graph | **Neo4j Aura** | Topology, component hierarchies, maintenance chains, multi-hop traversals |
| Tool transport | **Model Context Protocol (MCP)** | Standard interface connecting agents to Neo4j and other tools |
| Governance | **Unity Catalog** | Lineage, access, and quality across data, models, and AI assets |

A simple way to remember it: **AgentCore is *how* an agent runs, Agent Bricks is *which*
tool answers, Genie is *what* the analytics question resolves to, and Neo4j is *where*
the relationships live.**

## Where the strategy is heading (proposed additions)

The current lab demonstrates the core flow well. Three additions would strengthen the
better-together story and reflect the latest Databricks GA capabilities. These are
proposed for follow-on labs, kept additive so the existing (blog-referenced) labs stay
stable.

- **Genie One (GA) as the front door.** Genie One is the GA AI coworker for business
  users (chat, search, Slack/Teams/mobile). Featuring it as the entry surface — with the
  Agent Bricks supervisor behind it — makes the "ask in plain language, get a governed
  answer" story land for a non-technical audience.
- **Lakebase as the operational/memory layer.** The lab today uses the Lakehouse
  (analytics) and Neo4j (graph). Adding **Lakebase** (Databricks managed Postgres) gives
  the agent a low-latency operational store for durable, cross-session agent memory and
  work-order / dispatch state — complementing AgentCore's in-flight memory with a
  governed, multi-session store of record.
- **Unity AI Gateway for governed model access.** Routing the Bedrock model calls
  through the **Unity AI Gateway** adds payload logging, guardrails, and cost controls
  under the same Unity Catalog governance plane — so the model layer is governed like
  every other asset, not bolted on.

## When each piece is invoked (end-to-end flow)

1. A user asks a question in natural language (Genie One / the agent client).
2. The **Agent Bricks** supervisor classifies intent and routes:
   - time-series / statistical → **Genie** (NL→SQL over Lakehouse tables, governed by Unity Catalog)
   - relationship / topology / multi-hop → **Neo4j** via the **MCP** server
3. Specialist agents run on **AgentCore Runtime**; tool calls flow through the
   **AgentCore Gateway** (JWT / OAuth2), and model reasoning uses **Amazon Bedrock**.
4. For questions spanning both, the supervisor queries each and synthesizes one answer.
5. Operational state and durable agent memory persist in **Lakebase**; all data and
   model assets stay governed by **Unity Catalog**.

## Naming note

This stack uses current product names: **Agent Bricks**, **Unity AI Gateway**,
**Genie One**, **Model Serving**, **MLflow**, **Lakebase**, **Lakeflow**. ("Mosaic AI"
is retired for partner-facing material — use the capability names above.)
