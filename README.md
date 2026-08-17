# Valoric B2B — Agentic Infrastructure

> The always-on runtime for autonomous AI agents.
> Supervision trees for your agents. Hot upgrades while they run. A Phoenix LiveView that never sleeps.

## The Pitch

Every company will run AI agents 24/7 within 3 years. None of them have infrastructure that can promise an agent won't silently die at 3 AM. **Valoric is the agent runtime that treats agent failure the way Erlang treated telecom failures:** as a first-class, expected, automatically-recovered event — not a PagerDuty incident.

The BEAM VM gives us what no other runtime can: supervised processes (auto-recovery in <100ms), preemptive scheduling (runaway agents get killed automatically), 2M processes per node, hot code upgrades (deploy without stopping agents), and native distribution (agents migrate between nodes on failure).

## Quick Start

### Prerequisites

- **Elixir 1.17+** and **OTP 27+** ([install](https://elixir-lang.org/install.html))
- **SQLite 3** (already on macOS, `apt install sqlite3` on Ubuntu)
- That's it. No Postgres. No Redis. No Docker. No API keys.

### Run Locally

```bash
# Clone
git clone https://github.com/valoric-b2b/valoric.git
cd valoric

# Install deps
mix deps.get

# Create and migrate the database (SQLite — single file, zero config)
mix ecto.setup

# Start the Phoenix server
mix phx.server
```

Visit [http://localhost:4000](http://localhost:4000) — the LiveView dashboard shows your agent fleet in real-time.

### Run the Gate Suite

```bash
./verify.sh
```

Runs: `deps.get` → `compile --warnings-as-errors` → `format --check-formatted` → `test`. All green means ship it.

### Run Tests Only

```bash
mix test
```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                 VALORIC CONTROL PLANE                        │
│            (Phoenix LiveView · Real-time Dashboard)          │
│   Agent Fleet · Tenant Isolation · Cost Attribution         │
├─────────────────────────────────────────────────────────────┤
│                  VALORIC RUNTIME (BEAM VM)                   │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐  │
│  │  Supervision  │  │   Provider   │  │  Durable Exec    │  │
│  │    Trees      │  │   Gateway    │  │  (Event Sourced) │  │
│  │  (per-agent)  │  │ (multi-LLM)  │  │                  │  │
│  └──────────────┘  └──────────────┘  └──────────────────┘  │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐  │
│  │   Tenant     │  │   Tool       │  │  Workflow        │  │
│  │  Isolation   │  │  Sandbox    │  │  Orchestrator    │  │
│  │ (quotas, $)  │  │ (supervised) │  │  (DAG + replay)  │  │
│  └──────────────┘  └──────────────┘  └──────────────────┘  │
├─────────────────────────────────────────────────────────────┤
│                  VALORIC SUBSTRATE                           │
│  GenServer · Registry · DynamicSupervisor · Broadway        │
│  Phoenix Channels · Ecto (SQLite) · Telemetry               │
└─────────────────────────────────────────────────────────────┘
```

### Umbrella Apps

| App | Purpose | Key Modules |
|-----|---------|-------------|
| `valoric_core` | Agent algebra, provider types, ULID | `Valoric.Agent.Def`, `Valoric.Provider.Request` |
| `valoric_runtime` | Supervision trees, agent lifecycle | `Valoric.DynamicSupervisor`, `Valoric.Agents.Agent` |
| `valoric_provider` | LLM gateway with failover | `Valoric.Provider.Gateway` (Broadway), `Valoric.Provider.Adapter` |
| `valoric_web` | Phoenix LiveView dashboard + REST API | `ValoricWeb.PageLive`, `ValoricWeb.Endpoint` |
| `valoric_workflows` | Durable, event-sourced execution | `Valoric.Workflows.Executor` |

### Why SQLite?

**Levelsio philosophy: build fast, validate, then scale.**

- Single file database — no external service to manage
- Zero config — `mix ecto.setup` creates `valoric_dev.db` in one command
- Ecto adapter — swap to Postgres by changing two lines in `config/runtime.exs`
- Perfect for validation, demos, and early production (handles millions of events)
- The BEAM's concurrency means SQLite's write lock is rarely a bottleneck at small-to-medium scale

When you need to scale: Postgres is a config change, not a rewrite.

## The Five-Constructor Algebra

Every agent is representable in exactly five constructors:

```elixir
defmodule Valoric.Agent.Def do
  defstruct [
    :id,            # ULID — unique, sortable, 26 chars
    :tenant_id,     # ULID — isolation boundary
    :name,          # String — human label
    :provider_chain, # [{provider, model}] — ordered failover chain
    :budget,        # Budget — hard ceiling, never overspends
    :memory,        # :rolling_window | :summarizing | :external
    :tools,         # [Tool] — what the agent can invoke
    :workflow       # Workflow — the step graph
  ]
end
```

Invalid agents are unrepresentable at the type level. Every widening of this algebra is a decision, not a convenience.

## Provider Chain & Failover

```elixir
# Ordered list — first is preferred, rest are fallbacks
provider_chain = [
  {:anthropic, "claude-sonnet-4-20250514"},
  {:openai, "gpt-4o"},
  {:gemini, "gemini-2.5-pro"}
]
```

If Anthropic rate-limits, the gateway transparently tries OpenAI. If OpenAI is down, Gemini. Format differences are normalized by adapters. You only pay for successful responses.

## REST API

```
POST   /api/v1/tenants                    # Create tenant
GET    /api/v1/tenants/:id                # Tenant details
POST   /api/v1/tenants/:id/agents         # Deploy agent
GET    /api/v1/agents/:id                 # Agent status
POST   /api/v1/agents/:id/invoke          # Trigger agent
DELETE /api/v1/agents/:id                 # Terminate agent
GET    /api/v1/agents/:id/costs           # Agent cost attribution
GET    /health                            # Health check
```

## Real-time Dashboard

The LiveView dashboard at `http://localhost:4000` shows:

- **Agent fleet** — every running agent, its state, its spend
- **Tenant isolation** — per-tenant quotas and cost attribution
- **Provider health** — latency, error rate, current routing
- **Cost burn rate** — real-time $/hour

No polling. Phoenix PubSub delivers state changes in <5ms.

## Development Workflow

This project uses OpenSpec for spec-driven development:

1. **Scholar** — study sources, write `DOCS/READINGS.md` entries
2. **Teacher** — write ONE OpenSpec change (proposal + spec + tasks)
3. **Student** — implement one approved change, task by task
4. **Gate** — `./verify.sh` proves it works
5. **Commit** — one unit, one commit, one `session.log` line

```
openspec/changes/<name>/
  proposal.md     # Why, What Changes, Capabilities, Non-goals
  specs/<name>/
    spec.md       # SHALL requirements with GIVEN/WHEN/THEN
  tasks.md        # Checklist of implementable units
```

## Deployment

### Self-hosted

```bash
# Build a release (hot code upgrades, clustering, observability)
MIX_ENV=prod mix release

# Run it
_build/prod/rel/valoric/bin/valoric start
```

### Fly.io (coming soon)

```bash
fly launch --dockerfile Dockerfile
fly secrets set SECRET_KEY_BASE=$(mix gen.secret)
fly deploy
```

## The Demo That Sells

```elixir
# Start 500 agents
for i <- 1..500 do
  Valoric.Runtime.start_agent(def: agent_def)
end

# Kill the node
# Watch them restart on the node next door in 3 seconds
# Resume from their last checkpoint
# No work lost. No human woken up.
```

That demo has never been given before because no one has ever built this. **That demo is Valoric.**

## License

BUSL-1.1 — Business Source License. Open-source core, commercial use requires a license. Contact us for enterprise terms.

---

*Because agents shouldn't need babysitters. Agents need supervisors. OTP supervisors.*
