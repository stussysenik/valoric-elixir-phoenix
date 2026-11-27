# valoric-elixir-phoenix

Five OTP applications supervise AI agents behind a LiveView fleet dashboard.

**Reviewed 2026-11-27** · 2026-08-18 → 2026-08-20 · 8 commits

- **What it is** — Umbrella split into core, runtime, provider, web, and workflows
- **Focus** — Runs agents as supervised processes with budgets and provider failover
- **Learning outcome** — Deploy, invoke, and inspect agents through LiveView pages and a versioned REST API
- **Innovation** — Broadway supplies back-pressure and replay; supervision owns recovery
- **Build** — 2 days, 8 commits

## Screenshots / evidence

No captured visual surface — no screenshot was committed, and `./verify.sh` currently fails on a missing LiveDashboard CSS asset

## Run

```bash
mix deps.get
mix cmd --cd apps/valoric_web assets.build
mix ecto.setup
mix phx.server
mix test
./verify.sh
```

## Details

- SQLite path is set by `DATABASE_PATH`; `mix verify` mirrors the gate script
- A pinned distributed Erlang cookie prepares the cluster described by the latest spec commit
