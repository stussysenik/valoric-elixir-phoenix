# AGENTS.md — Valoric B2B: Universal Agent Bootstrap & Multi-Implementation Harness

**Every model reads this file first.** Claude, Codex, Gemini, GPT — none is the source of truth. The documents are the source of truth. The gates are the quality enforcement. The model is a replaceable builder.

## Boot Sequence — In Order, Every Session

1. **This file** — `AGENTS.md` (shared bootstrap & repository map)
2. **`CLAUDE.md`** — local working law; what must be true right now
3. **`openspec/config.yaml`** — the change registry law
4. **`tasks/state.json`** — where the build stands right now
5. **`SPEC_VALORIC_B2B.md`** — product thesis, the "what" and "why"

Do not read broadly. Read the slice's spec and its source. Research is 2–3 targeted reads per question, not a full-repo scan.

## The Document Map — Where Each Question Is Answered

| Question | Primary File |
|---|---|
| What must be true right now? | `CLAUDE.md` |
| Where does the build stand? | `tasks/state.json` |
| How is a change specified and gated? | `openspec/config.yaml` |
| What are we building and why? | `SPEC_VALORIC_B2B.md` |
| What happened, in order? | `tasks/session.log` |
| Who decided what, at what confidence? | `DOCS/DECISIONS.md` |
| What evidence does a claim rest on? | `DOCS/READINGS.md` |
| What are the canon laws and design system? | `DESIGN.md` |

A settled question is re-read, never re-derived.

## Before Acting — The Five Gates

1. Translate the raw request from `-1 → 0`: user, job, artifact, constraints, approval boundary, loss functions, mode, and falsifiable gate.
2. Translate the brief from `0 → 1`: relevant context, red repro, smallest vertical slice, focused verification, critic pass, and durable checkpoint.
3. State facts, inferences, hypotheses, and `NOT PROVEN` claims separately.
4. Ask only a blocking question. Otherwise choose a reversible default and act.
5. Never use generated LOC, agent activity, or green internal tests as a substitute for user value, trust, payment, or artifact quality.

## The Tech Stack (closed — deviations are a decision)

Valoric B2B is built on Elixir/Phoenix. This is not a preference; it is a structural property of the product.

| Layer | Technology | Why |
|---|---|---|
| Language | **Elixir 1.17+ / OTP 27+** | BEAM VM: supervised processes, preemptive scheduling, hot code upgrades, native distribution. The product IS the runtime. |
| Web Framework | **Phoenix 1.7+** | LiveView for real-time dashboard, Channels for agent streaming, Presence for fleet visibility. |
| Database | **PostgreSQL via Ecto** | Tenants, billing, event-sourced workflow state, agent definitions. Best-in-class DB library. |
| LLM Pipeline | **Broadway** | Back-pressure, exactly-once delivery, concurrent provider requests. Built for this. |
| Caching | **Nebulex** | Multi-level cache with TTL, sharded across cluster. |
| Event Sourcing | **Commanded / Axon** | Durable workflows, checkpointing, replay from last event. |
| Observability | **Telemetry + OpenTelemetry** | Every agent event traceable. Grafana/Datadog compatible. |
| Clustering | **libcluster** | Automatic cluster formation, node discovery, agent failover. |
| Deployment | **Mix Releases + Docker** | Hot code upgrades, zero-downtime deploys, self-hosted or managed. |
| Testing | **ExUnit + Wallaby** | Unit, integration, and browser tests. |

A stack choice that creates a second web framework, another database, or a different language is refused. The BEAM is the product.

## The Agent Algebra — Closed Constructors

An agent is representable in exactly **five constructors**:

```elixir
defmodule Valoric.Agent.Def do
  # The five constructors:
  defstruct [:id, :tenant_id, :name, :provider_chain, :budget, :memory, :tools, :workflow]
  # Every agent IS these fields. No more, no less. Invalid agents are unrepresentable.
end

defmodule Valoric.Provider.Chain do
  # Provider chain: ordered list of {provider, model} pairs for failover
  # [{Anthropic, "claude-sonnet-4-20250514"}, {OpenAI, "gpt-4o"}, {Gemini, "gemini-2.5-pro"}]
end

defmodule Valoric.Agent.Budget do
  # Hard ceiling: agent pauses at cap, never overspends
  defstruct [:dollars, :tokens, :per]  # per: :day | :hour | :run
end

defmodule Valoric.Agent.Workflow do
  # Durable, event-sourced, re-entrant
  defstruct [:steps, :current_step, :checkpoints]
end
```

Every widening of this algebra is a decision recorded in `DOCS/DECISIONS.md`.

## The Supervision Tree — The Product Architecture

```
Valoric.DynamicSupervisor (:one_for_one)
├── Valoric.Tenants.TenantSupervisor (per-tenant, :one_for_one)
│   ├── Valoric.Agents.Agent_001 (GenServer)
│   ├── Valoric.Agents.Agent_002 (GenServer)
│   └── Valoric.Agents.Agent_003 (GenServer)
├── Valoric.Tenants.TenantSupervisor (per-tenant, :one_for_one)
│   └── ...
├── Valoric.Provider.Gateway (Broadway pipeline)
├── Valoric.Workflows.Executor (event-sourced)
├── Valoric.Tools.Supervisor (per-call sandbox)
└── Valoric.PubSub (Phoenix PubSub for real-time events)
```

**Rules:**
- One agent = one process. Not a Task, not a raw process — a supervised GenServer.
- One tenant = one supervisor subtree. Tenant A cannot take down Tenant B.
- One tool call = one supervised Task. Timeout-enforced, result reported via message.
- The root supervisor never dies. If it does, the node is restarted by the orchestrator.

## The Factory Loop — How Work Gets Done

1. **Scholar** reads sources, writes `DOCS/READINGS.md` entries.
2. **Teacher** brainstorms, converges, writes ONE OpenSpec change.
3. **Student** implements exactly one approved change, task by task.
4. **Gate** verifies the change. Prints what it did NOT prove.
5. **Commit** — one unit, one commit, one `session.log` line.
6. **Next** — the next session reads `state.json` and repeats.

Mixing roles in one session is how specs acquire bias and implementations acquire scope. Never do it.

## Generative Quality — The Depth Gate

Every generated module, component, or migration must pass:
1. **Compiles clean** — `mix compile --warnings-as-errors` green.
2. **Typespec'd** — every public function has a `@spec`.
3. **Tested** — every requirement in the spec has a corresponding test.
4. **Gated** — the change's `verify.sh` or test suite exits 0.
5. **Spec-traceable** — every line of code traces to a task, every task to a requirement.
6. **No raw values** — configuration is via Application env or compiled module attributes, never hardcoded in business logic.

## Operational Rules

- **Git Protocol:** One closed slice = one commit. Commits are local and frequent. The diff is the proof.
- **Kintsugi Learning:** Refusals are recorded as labeled data. Every error logged with file, line, and rule informs the next repair.
- **No scaffolding.** If a file does not serve a gate-verified requirement, it does not exist.
- **No placeholders.** A function that returns `nil` with a TODO is a defect. Either implement it or delete the need for it.
- **Disk is the only memory.** Every decision, every state, every lesson lives in a file. Conversation is ephemeral.

## The Six Records

| Record | Answers | Written by |
|---|---|---|
| `SPEC_VALORIC_B2B.md` | What are we building and why | teacher, from user direction |
| `DOCS/DECISIONS.md` | Who decided what, when, at what confidence | any role; only the user promotes to `agreed` |
| `DOCS/READINGS.md` | What evidence a claim rests on | scholar |
| `openspec/changes/*/` | What exactly gets built | teacher |
| `tasks/state.json` | Where the build stands right now | every pass |
| `tasks/session.log` | What happened, in order | every pass |

Plus git: one commit per completed unit, and the diff is the proof.

## The Trace

Any line of code answers "why do you exist?" by walking backwards:

```
line of code
  → the task in openspec/changes/<change>/tasks.md that required it
  → the requirement in that change's spec/spec.md
  → the proposal that framed it
  → the DECISIONS.md entry the proposal cites
  → the READINGS.md entry that decision rests on
  → the source itself
```

**A claim with no reachable source is a defect**, not a style problem.

## Standing Approval

A change the roadmap (`SPEC_VALORIC_B2B.md` §10) already implies is approved on sight. Open it, spec it, implement it, gate it — the user vetoes after, reading a working thing. Asking "which of these two should I open" when both are required for the product to be whole is the failure mode, not the safeguard.

Stop only for a genuine fork where proceeding either way would waste effort.
