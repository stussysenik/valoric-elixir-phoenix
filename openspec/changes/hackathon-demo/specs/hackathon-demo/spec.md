# Spec: Hackathon Demo

## ADDED Requirements

### R1 — Agent Supervision

**GIVEN** an agent definition, **WHEN** I create it via the dashboard, **THEN** a supervised GenServer starts and appears in the fleet view.

Scenarios:
- Submitting the deploy form creates a new agent process
- The agent appears in the fleet table within 1 second
- The agent's initial state is `:idle`

**GIVEN** a running agent, **WHEN** it crashes (via "Boom" button), **THEN** the supervisor restarts it within 100ms and the dashboard shows `:idle` again.

Scenarios:
- Clicking "Boom" kills the agent process
- The supervisor detects the crash and restarts it
- The dashboard updates to show the restarted agent in `:idle` state
- No user action is required for recovery

---

### R2 — Real-time Dashboard

**GIVEN** the dashboard is open, **WHEN** an agent starts, crashes, or processes a prompt, **THEN** the UI updates without polling.

Scenarios:
- Agent state changes broadcast via PubSub
- The fleet table updates in <5ms
- Metrics (total agents, active, spend, tokens) update automatically
- No page refresh required

---

### R3 — Zero-Setup

**GIVEN** a fresh clone, **WHEN** I run `mix deps.get && mix phx.server`, **THEN** the dashboard is at `localhost:4000` with no additional setup.

Scenarios:
- SQLite database is created automatically on first run
- No `docker-compose`, no `npm install`, no `.env` file required
- Demo agents are seeded on startup
- The dashboard renders with Tachyons + Alpine.js loaded from CDN

---

### R4 — Cost Tracking

**GIVEN** an agent processes a prompt, **THEN** tokens_used and cost_usd are recorded and shown in the dashboard.

Scenarios:
- After processing a prompt, the agent's token count increases
- The agent's cost increases (stub = $0.0, real providers = actual cost)
- The dashboard footer shows aggregated spend across all agents
- Spend persists for the lifetime of the agent process

---

### R5 — Provider Chain

**GIVEN** a provider chain `[{:stub, "default"}]`, **WHEN** the agent processes a prompt, **THEN** the stub returns a response and the agent completes.

Scenarios:
- The stub adapter returns a contextual response based on prompt keywords
- Token count is estimated from prompt length
- Cost is $0.0 for stub (configurable for real providers)
- If a provider fails, the next in the chain is tried (failover)
