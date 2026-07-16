# Demo Cold Open — The Multi-Agent Payoff (Facilitator Guide)

A **~15-minute opening demo** that shows attendees the finished payoff *before* they
build it: an **Agent Bricks supervisor** routing a plain-language question across two
specialists — **Genie** for time-series analytics and **Neo4j** (via the MCP server on
**AWS AgentCore**) for relationships/topology — with **Genie One** as the entry surface.

> **Why open with this?** The agent portion of the workshop is the payoff. Showing the
> end-to-end multi-agent handoff up front gives attendees the "aha" first, so every lab
> after it is building toward something they've already seen work. This is a **facilitator
> demo**, not a hands-on lab — attendees watch, then build the same supervisor themselves
> in [Lab 6](../Lab_6_AgentBricks/README.md).

See [`docs/BETTER_TOGETHER.md`](../docs/BETTER_TOGETHER.md) for the who-does-what map this
demo makes concrete, and [`SCRIPT.md`](SCRIPT.md) for the minute-by-minute talk track.

---

## What this demonstrates

| Moment | Component | What the audience sees |
|--------|-----------|------------------------|
| Ask in plain language | **Genie One** (entry surface) | A business user asks a question — no SQL, no Cypher, no "which system?" |
| Route the question | **Agent Bricks supervisor** | The supervisor classifies intent and picks the right specialist |
| Analytics answer | **Genie** → Lakehouse | "Average EGT trend" resolves to governed SQL over `sensor_readings` |
| Relationship answer | **Neo4j MCP** on **AgentCore** | "Which components caused delays?" resolves to a graph traversal |
| The payoff | **Supervisor synthesis** | A question spanning *both* gets one combined, cited answer |

This is the same supervisor attendees build in **Lab 6** — the demo just runs the
finished version so they see the destination first.

---

## Prerequisites (facilitator only)

Attendees need nothing for the cold open — they watch. The **facilitator** needs the
shared workshop resources already stood up (same ones Lab 6 relies on):

- [ ] **Genie space** over the Lakehouse tables (`sensor_readings`, `sensors`, `systems`, `aircraft`) — the Lab 6 Part A space works
- [ ] **Neo4j MCP connection** `neo4j_agentcore_mcp` registered in Unity Catalog, pointing at the Reference Aura instance (Lab 6 Part B prereq)
- [ ] **Agent Bricks supervisor** deployed as a serving endpoint (the Lab 6 Part B deliverable)
- [ ] Databricks workspace with a Serverless SQL warehouse running

> If the supervisor endpoint isn't deployed yet, run through [Lab 6 Part B](../Lab_6_AgentBricks/PART_B.md)
> once ahead of the session to produce it, then point this demo at that endpoint.

---

## Two ways to run it

**Option A — Live in Genie One (recommended for the wow factor).**
Open Genie One (the GA AI-coworker entry surface), backed by the Agent Bricks supervisor,
and ask the three questions from [`SCRIPT.md`](SCRIPT.md) live. Most visceral for a
business audience — plain language in, governed answer out.

**Option B — Notebook-driven (deterministic fallback).**
Run [`00_cold_open_demo.ipynb`](00_cold_open_demo.ipynb). It calls the deployed supervisor
serving endpoint with the same three questions and prints each answer, so the demo works
even if the Genie One UI isn't available in the room. Use this as your safety net.

---

## The three questions (arc: single → single → both)

1. **Analytics only (→ Genie):**
   *"What's the average EGT trend for the fleet over the last 30 days?"*
2. **Relationships only (→ Neo4j):**
   *"Which components are linked to maintenance events that caused flight delays?"*
3. **Spans both (→ supervisor synthesis):**
   *"Find aircraft with high EGT readings and show their recent maintenance history."*

Question 3 is the payoff: the supervisor pulls high-EGT aircraft from the Lakehouse via
Genie, retrieves their maintenance history from Neo4j, and returns one combined answer.

---

## Timing (~15 min)

| Time | Segment |
|------|---------|
| 0:00–2:00 | Frame the problem: two kinds of data, one plain-language question |
| 2:00–5:00 | Q1 → Genie (analytics) |
| 5:00–8:00 | Q2 → Neo4j via MCP/AgentCore (relationships) |
| 8:00–13:00 | Q3 → the both-at-once payoff (supervisor synthesis) |
| 13:00–15:00 | "Here's what you'll build" → hand off to the labs |

---

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Genie One UI not available in the room | Fall back to Option B (the notebook) |
| Supervisor endpoint returns 404 / not found | Confirm the Lab 6 Part B endpoint name in the notebook Config cell |
| Neo4j questions return nothing | Confirm `neo4j_agentcore_mcp` connection is healthy and the Reference Aura instance is loaded |
| Genie answers look wrong | Re-check the Genie space has all four tables and the join-chain instructions from Lab 6 Part A |
