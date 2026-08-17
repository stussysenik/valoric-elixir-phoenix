# Proposal: m1-umbrella-scaffold

> **Language: Elixir 1.17+ / OTP 27+.** Laws are language-independent.

## Why

Before any agent can be supervised, before any provider can be routed, before any
tenant can be isolated, there must be a running Phoenix application. This change
creates the Valoric B2B umbrella application skeleton — the container in which
every subsequent change lands. It is the foundation without which nothing else
exists.

The umbrella structure mirrors the architecture defined in SPEC_VALORIC_B2B.md §4.1.
Each OTP application in `apps/` is a bounded context with its own supervision tree,
its own tests, and its own public API. The umbrella enforces the boundaries between
them — an app cannot call another app's internals, only its public API.

## What Changes

- **Root umbrella project** at `valoric/` with `mix.exs` defining the umbrella.
- **`apps/valoric_core/`** — the agent algebra, public types, and shared behaviors.
  This is the only app that every other app depends on. It has zero external
  dependencies beyond OTP itself.
- **`apps/valoric_runtime/`** — supervision trees, GenServer implementations,
  process registry, lifecycle management. Depends on `valoric_core`.
- **`apps/valoric_provider/`** — the LLM gateway: Broadway pipeline, provider
  adapters, failover, cost tracking. Depends on `valoric_core`.
- **`apps/valoric_web/`** — the Phoenix application: LiveView dashboard, REST API,
  WebSocket channels, router, templates. Depends on `valoric_core`,
  `valoric_runtime`, `valoric_provider`.
- **`apps/valoric_workflows/`** — durable execution, event sourcing, checkpointing.
  Depends on `valoric_core`, `valoric_runtime`.
- **Configuration** — `config/config.exs`, `config/dev.exs`, `config/test.exs`,
  `config/runtime.exs` with env var access for secrets.
- **Test infrastructure** — `test/test_helper.exs`, shared test utilities per app.
- **Verify script** — `verify.sh` that runs the cumulative gate suite.

## Dependencies

- **Elixir 1.17+ and OTP 27+** must be installed on the build machine.
- **PostgreSQL 16+** for Ecto (dev and test databases).
- **No other Valoric changes** — this is the first change, it has no internal deps.

## Non-goals

- **No agent logic yet** — this change creates the empty supervision structure.
  The first real agent GenServer is a separate change (m1-agent-supervision).
- **No database migrations yet** — no schemas, no tables. Schema definitions come
  in m1-tenants when the Tenant entity is needed.
- **No authentication** — no Pow, no JWT, no OAuth. Auth is Phase 2.
- **No deployment config** — no Dockerfile, no fly.toml, no K8s manifests.
  Deployment is a later change.
- **No provider integration** — no API keys, no HTTP calls. The provider stub is
  defined in `valoric_core` but the actual HTTP client is a later change.

## Success criteria

- A student session implements the module from the spec alone, zero clarifying
  questions, in ≤1 burst day.
- `mix deps.get && mix compile` exits 0 with no warnings on a clean clone.
- `mix test` exits 0 — every app has at least a smoke test proving it starts.
- `verify.sh` exits 0 and prints "ALL GATES PASSED" with no NOT PROVEN lines.
- The Phoenix app starts: `mix phx.server` serves a 200 on `http://localhost:4000/`.
