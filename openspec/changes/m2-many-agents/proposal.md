# Proposal: M2 — Many Agents, One Tenant

> **Language: Elixir 1.17+ / OTP 27+.** Laws are language-independent.

## Why

M1 proved one supervised agent can start, pause, resume, and stop. The next proving ground is **concurrency at scale** — many agents running simultaneously under one tenant, with cost attribution, tool sandboxing, and dynamic spawning. This is the first capability a paying customer will validate: "Can you run 50 agents for me without them interfering with each other?"

The BEAM's process model makes this trivial for us and impossible for Python/Node competitors. 50 agents = 50 processes = 50 isolated fault domains. One agent's crash cannot affect the others because each runs in its own supervised process.

## What Changes

- **Dynamic agent spawning** — `Valoric.Runtime.start_agent/1` works; now we add `start_agent/2` for batch spawning, `stop_agent/1` by ID or PID, `list_agents/0` with filtering by state.
- **Tool sandbox** — each tool call runs in a supervised `Task` with configurable timeout (default 30s). Tool crashes are isolated; the agent continues.
- **Cost tracking per agent** — every LLM call records tokens and dollars to the agent's spend accumulator. The spend is visible via the dashboard and REST API.
- **Provider Gateway live** — Cerebras adapter with real HTTP calls (API key via env). Anthropic + OpenAI adapters with real HTTP skeleton.
- **Dashboard: agent fleet view** — real-time list of all agents with state, spend, provider used. PubSub-driven updates (no polling).

## Dependencies

- **M1 (umbrella-scaffold)** — the supervision tree, core algebra, provider gateway skeleton.
- **CEREBRAS_API_KEY** env var for live Cerebras inference (optional; falls back to stub).

## Non-goals

- **Multi-tenancy** — this change handles many agents under one tenant. Tenant isolation is M3.
- **Durable workflows** — agents can have workflow definitions, but checkpoint/replay is M4.
- **Clustering** — single-node only. Distribution is M5.
- **Authentication** — no auth yet. The REST API is open on localhost.

## Success criteria

- A student session implements the module from the spec alone, zero clarifying questions, in ≤2 burst days.
- `mix test` exits 0 with tests for: batch spawning, tool sandbox timeout, cost accumulation, agent list filtering.
- `verify.sh` exits 0 and prints "ALL GATES PASSED".
- Live demo: start 10 agents via REST, see them all on the dashboard, kill one, watch it restart.
