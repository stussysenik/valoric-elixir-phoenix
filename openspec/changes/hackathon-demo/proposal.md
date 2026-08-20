# OpenSpec Change: `/hackathon-demo`

## Proposal

Build a single-file-phoenix-port of Valoric that runs with zero setup: `mix phx.server` → dashboard at `localhost:4000`. Proves the thesis (supervised agents, real-time dashboard, cost tracking) in the fewest lines and fewest commits.

## What Changes

- Replace Postgres with **SQLite** (no `docker-compose up db`, no `mix ecto.create`).
- Replace the umbrella with a **single app** (one supervision tree, one config).
- Replace the build pipeline with **CDN Tachyons + Alpine.js** (zero build, zero npm).
- Consolidate `valoric_core + valoric_runtime + valoric_provider` into one context module.
- Dashboard is **one LiveView page** showing: metrics, agent fleet, create form.

## Capabilities

| Capability | Before (umbrella) | After (hackathon) |
|---|---|---|
| Agent supervision | 5 apps, 15 files | 1 app, 3 files |
| Database | Postgres (external) | SQLite (embedded) |
| Frontend build | webpack/esbuild/npm | CDN (zero build) |
| Time to running | 30 min setup | `mix phx.server` |
| Lines of code | ~2000 | ~400 |

## Non-Goals

- Multi-tenancy (Milestone 3 — hackathon proves Milestone 1)
- Valoric Lisp compiler (moat — save for v2)
- Clustering (Milestone 5)
- Real LLM provider (stub is enough for demo)

## Requirements

### R1 — Agent supervision

GIVEN an agent definition, WHEN I create it via the dashboard, THEN a supervised GenServer starts and appears in the fleet view.

GIVEN a running agent, WHEN I click "Boom" (simulate crash), THEN the supervisor restarts it within 100ms and the dashboard shows `:running` again.

### R2 — Real-time dashboard

GIVEN the dashboard is open, WHEN an agent starts or crashes or spends tokens, THEN the UI updates in <5ms via PubSub (no polling).

### R3 — Zero-setup

GIVEN a fresh clone, WHEN I run `mix deps.get && mix phx.server`, THEN the dashboard is at `localhost:4000` with no DB setup, no npm install, no environment variables.

### R4 — Cost tracking

GIVEN an agent processes a prompt, THEN tokens_used and cost_usd are recorded and shown in the dashboard.

### R5 — Provider failover

GIVEN a provider chain `[stub]`, WHEN the stub returns a response, THEN the agent completes and shows the output.

## Tasks

- [ ] Create `valoric_hackathon` app structure
- [ ] Implement `Valoric.Agent` GenServer with state machine
- [ ] Implement `Valoric.Provider.Stub` with canned responses
- [ ] Implement `Valoric.Tools.Sandbox` (supervised task)
- [ ] Implement `Valoric.Dashboard` LiveView (one page)
- [ ] Wire SQLite via Ecto for agent persistence
- [ ] Add Tachyons + Alpine.js via CDN
- [ ] Create seed data (3 demo agents)
- [ ] Write `verify.sh` (compile + test + demo flow)
- [ ] Single commit: `feat: hackathon demo — supervised agents + real-time dashboard`
