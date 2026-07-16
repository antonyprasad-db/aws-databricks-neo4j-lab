# Cold Open — Talk Track (~15 min)

A minute-by-minute script for the facilitator. Keep it conversational; the goal is the
"aha," not completeness. Attendees watch — they build it themselves starting in Lab 6.

---

## 0:00–2:00 — Frame the problem

> "Before we build anything, let me show you where we're headed.
>
> Real questions about a fleet mix two very different kinds of data. Some are
> **analytical** — averages, trends, anomalies over millions of sensor readings. Some
> are **relational** — how a component connects to a maintenance event that caused a
> flight delay. Those want *different engines*: a lakehouse for the first, a graph for
> the second.
>
> The problem: a business user shouldn't have to know which is which, or write SQL, or
> write Cypher. They should just *ask*. That's what you're looking at here."

*(Have Genie One open — the entry surface. If running the notebook, have it open instead.)*

---

## 2:00–5:00 — Q1: Analytics → Genie

**Ask:**
```
What's the average EGT trend for the fleet over the last 30 days?
```

> "Watch the supervisor read that as an analytics question and route it to **Genie**,
> which turns it into governed SQL over the lakehouse — 345,000+ sensor readings — and
> hands back a trend. No SQL from me. And because it's Unity Catalog underneath, that
> answer is governed and auditable, not a one-off export."

*(Point at the result. Note it never touched the graph.)*

---

## 5:00–8:00 — Q2: Relationships → Neo4j via MCP / AgentCore

**Ask:**
```
Which components are linked to maintenance events that caused flight delays?
```

> "Different question — this one's about *relationships*. The supervisor routes it to
> **Neo4j**, reached through the **MCP server running on AWS AgentCore**. That's a
> multi-hop traversal — component → maintenance event → flight → delay — the kind of
> thing that'd be a pile of JOINs in a warehouse but is native in a graph.
>
> Same plain-language front door. Completely different engine behind it. The user never
> had to care."

---

## 8:00–13:00 — Q3: Spans both → the payoff

**Ask:**
```
Find aircraft with high EGT readings and show their recent maintenance history.
```

> "Here's the payoff. This one needs **both**. The supervisor asks **Genie** for the
> high-EGT aircraft from the lakehouse, then asks **Neo4j** for those aircraft's
> maintenance history from the graph — and synthesizes **one** answer.
>
> That's the whole 'better together' story in a single question: AWS AgentCore is *how*
> the agent runs, Agent Bricks is *which* specialist answers, Genie is *what* the
> analytics resolves to, and Neo4j is *where* the relationships live."

*(Let it land. This is the moment the room should lean in.)*

---

## 13:00–15:00 — Hand off to the labs

> "Everything you just saw, you're going to build. Over the next few labs you'll set up
> Neo4j Aura, stand up the AgentCore agent and MCP server, ETL the data into the graph,
> create that Genie space, and wire up the Agent Bricks supervisor yourself — the exact
> one that just answered these questions.
>
> Let's start."

*(Transition to Lab 0 / Lab 1.)*

---

## Facilitator notes

- **Keep Q1 and Q2 single-engine on purpose** — the contrast is what makes Q3 land.
- If a live answer is slow or off, don't fight it — narrate and cut to the notebook
  (Option B) which has canned, deterministic runs of the same three questions.
- Resist explaining the architecture in depth here. The [`docs/BETTER_TOGETHER.md`](../docs/BETTER_TOGETHER.md)
  doc and Lab 6 do that. The cold open sells the *outcome*.
