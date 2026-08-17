# Valoric B2B — Working Agreement

## Session Start (mandatory)

- **Read `AGENTS.md` first** — the multi-agent bootstrap, repo map, and gate rules.
- **Read `openspec/config.yaml`** — the change registry law; every non-trivial change opens an OpenSpec before code is touched.
- **Read `tasks/state.json`** — where the build stands right now, what gates are green, what is parked.
- **`SPEC_VALORIC_B2B.md`** is the product thesis — the "what" and "why". This file is the "how" and "what must be true right now." Where they disagree, the thesis wins and this file is the bug.

## The Factory is the Team

CLAUDE.md + OpenSpec + the build loop **replaces iterations of staff-level output**. One document set and one factory give a solo founder the ability to build what a team of MTs would produce. The factory is not a tool that assists a team; the factory **is** the team.

**Distributed on local machines.** Every machine that has this repo has the working parts. No server dependency, no SaaS gate. The factory runs locally, produces gate-verified output, and the user reviews and commits.

**Highest optimization gains first.** Every session asks: "what is the single change that moves the most needles?" and does that one. No filler, no scaffolding, no work that serves no demo.

## The Product — Valoric B2B Agentic Infrastructure

Valoric B2B is an always-on runtime for autonomous AI agents. Each agent runs as a supervised OTP process on the BEAM. Agents recover from failure in <100ms. Providers failover transparently. Tenants are isolated at the process level. A Phoenix LiveView dashboard shows every agent, every call, every dollar in real time.

**The substrate is the product.** The BEAM's process model IS the product. We do not simulate fault tolerance; we inherit it from OTP. We do not bolt on concurrency; the BEAM gives us 2M processes per node for free. We do not choose Elixir; we recognize that no other runtime can offer what we offer, so the choice is structural, not preferential.

**Immediate revenue: agent runtime as a service.** Companies running AI agents in production need guarantees their current stack cannot give them. We charge for agent-hours (time an agent is supervised and running), not per LLM call. LLM cost is pass-through (BYOK or cost+10%). This aligns incentives: we profit when agents are productive, not when they waste tokens.

**The vision: the agent operating system.** In three years, Valoric runs millions of agents across continents. Customers write agent definitions in Valoric Lisp. The Lisp compiles to Elixir AST → BEAM bytecode. The clusters heal themselves. The dashboard shows a single green dot.

## Tech Stack — Elixir/Phoenix, permanently

The tech stack is law, not preference:

- **Language: Elixir 1.17+ / OTP 27+** — the BEAM VM is the product's structural advantage. No other runtime offers supervised processes, preemptive scheduling, hot code upgrades, and native distribution in one package.
- **Web: Phoenix 1.7+ with LiveView** — real-time dashboard without polling, without a third-party WebSocket service, without a SPA framework. PubSub delivers state changes in <5ms.
- **Database: PostgreSQL via Ecto** — tenant data, event-sourced workflow state, billing attribution, agent definitions.
- **LLM Pipeline: Broadway** — back-pressure, exactly-once delivery, native concurrency for provider request routing.
- **Caching: Nebulex** — multi-level cache with TTL, sharded across cluster.
- **Event Sourcing: Commanded/Axon** — durable workflows, checkpointing, replay.
- **Observability: Telemetry + OpenTelemetry** — every agent event, every provider call, every workflow transition is traceable.
- **Distribution: libcluster** — automatic cluster formation, agent failover across nodes.
- **Deployment: Mix Releases + Docker** — hot code upgrades, zero-downtime deploys.

## Primitive Law — the agent algebra

An agent is representable in a closed algebra of exactly **five constructors**:

```elixir
defmodule Valoric.Agent.Def do
  defstruct [
    :id,            # Ulid.t() — unique, sortable, 26 chars
    :tenant_id,     # Ulid.t()
    :name,          # String.t() — human label
    :provider_chain, # [{Provider.t(), Model.t()}] — ordered failover chain
    :budget,        # %Budget{dollars: float(), tokens: integer(), per: :day | :hour | :run}
    :memory,        # :rolling_window | :summarizing | :external
    :tools,         # [Tool.t()]
    :workflow       # Workflow.t() — the step graph
  ]
end
```

Five constructors, one struct. An invalid agent is unrepresentable at the type level. Every widening of this algebra is a decision, not a convenience.

**The Lisp compiles to this struct.** Valoric Lisp is the surface syntax. This struct is the IR. Elixir AST → BEAM bytecode is the compilation target. The pipeline is:

```
Valoric Lisp → Reader → Expander → Typechecker → Elixir AST → BEAM bytecode
```

No interpreter. No runtime penalty. The agent definition *is* a process specification.

## Spec-Driven Workflow — OpenSpec is the default

**Every non-trivial change opens an OpenSpec change before code is touched.** This is the default, not an option.

### Three roles, never mixed in one session

- **Scholar session** — study reference material → write `DOCS/READINGS.md` entries. No spec text, no opinions without a source.
- **Teacher session** — brainstorm → converge → write ONE change (proposal + spec + tasks). Zero implementation code.
- **Student session** — implement exactly one approved change, task by task. If the spec is ambiguous, stop and flag it; never improvise around it.

### The OpenSpec structure

```
openspec/changes/<name>/
  proposal.md     # Why, What Changes, Capabilities, Non-goals
  design.md       # Technical design (for complex changes)
  specs/<name>/
    spec.md       # ADDED Requirements with GIVEN/WHEN/THEN scenarios
  tasks.md        # Checklist of implementable units
```

- `proposal.md` cites decision dependencies, the thesis, and the wave board.
- `spec.md` uses SHALL requirements with GIVEN/WHEN/THEN scenarios. Each requirement is falsifiable.
- `tasks.md` is a checklist of independently verifiable units.

### Gates

A gate is a script that exits non-zero, not a sentence that says "done." `verify.sh` runs the cumulative suite; each change carries its own. Gates print what they did NOT prove.

**The ledger rule:** A change's `tasks.md` checkboxes MUST be ticked in the same commit that lands the corresponding work. A tick is a claim — grep the identifier before building on any box you did not personally watch print.

## Loss Function (ranked tiebreaker)

When two legal implementations compete:

1. **Runtime guarantees** — supervision, recovery, tenant isolation come first.
2. **Observability** — every action traceable, every state visible.
3. **Simplicity** — smallest code surface, fewest moving parts.
4. **Performance** — throughput and latency (the BEAM gives us this for free most of the time).

A design that improves term 3 by regressing term 1 is rejected without a vote.

## Standing bars

- **Agent failure is a supervised event, never an incident.** If an agent dies without recovery, that is a P0.
- **No agent runs unsupervised.** Every agent process MUST be in a supervision tree. An agent started outside supervision is a defect.
- **Tenant isolation is process-level.** Tenant A's agents MUST NOT affect Tenant B's agents. Shared-nothing memory is the law.
- **LLM cost is pass-through, never a profit center.** We profit from agent-hours, not token markup.
- **Determinism.** The same agent definition, deployed twice, produces the same supervision tree structure. No randomness in topology.
