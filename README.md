# Valoric B2B

> The always-on runtime for autonomous AI agents. Built with Elixir/Phoenix on the BEAM.

## Prerequisites

| Requirement | Version | Install |
|-------------|---------|---------|
| Elixir | 1.17+ | `brew install elixir` or [asdf](https://asdf-vm.com/) |
| Erlang/OTP | 27+ | Installed automatically with Elixir |
| SQLite 3 | any | Pre-installed on macOS / `apt install -y libsqlite3-dev sqlite3` on Ubuntu |

> **Note:** This project uses `.tool-versions` for [asdf](https://asdf-vm.com/). Run `asdf install` to pin the correct versions.

---

## Quick Start

```bash
# 1. Install dependencies
mix deps.get

# 2. Build frontend assets
mix cmd --cd apps/valoric_web assets.build

# 3. Setup the database (SQLite — single file, zero config)
mix ecto.setup

# 4. Start the server
mix phx.server
```

Visit [http://localhost:4000](http://localhost:4000)

---

## Common Commands

### Development

| Command | Description |
|---------|-------------|
| `mix deps.get` | Fetch dependencies |
| `mix compile` | Compile the project |
| `mix phx.server` | Start the Phoenix dev server |
| `iex -S mix phx.server` | Start server with interactive console |
| `mix format` | Auto-format code |

### Database

| Command | Description |
|---------|-------------|
| `mix ecto.setup` | Create DB, run migrations, seed |
| `mix ecto.create` | Create the database |
| `mix ecto.migrate` | Run pending migrations |
| `mix ecto.reset` | Drop, recreate, and migrate |

### Testing

| Command | Description |
|---------|-------------|
| `mix test` | Run all tests in the umbrella |
| `mix test.all` | Run tests per-app (core, runtime, provider, web, workflows) |
| `mix test path/to/test.exs` | Run a specific test file |

### Verification & CI

| Command | Description |
|---------|-------------|
| `./verify.sh` | Run the full gate suite (deps → compile → format → test) |
| `mix verify` | Same as above (Mix alias) |

### Production Release

```bash
# Build a release
MIX_ENV=prod mix release

# Start the release
_build/prod/rel/valoric/bin/valoric start

# Connect to a running node (distributed Erlang)
_build/prod/rel/valoric/bin/valoric remote
```

---

## Environment Variables

| Variable | Default | Purpose |
|----------|---------|---------|
| `PORT` | `4000` | HTTP port |
| `DATABASE_PATH` | `valoric_dev.db` | SQLite database file path |
| `LOG_LEVEL` | `info` | Logger level (`debug`, `info`, `warn`, `error`) |
| `MIX_ENV` | `dev` | Environment (`dev`, `test`, `prod`) |

---

## Umbrella Architecture

```
valoric-elixir-phoenix/
├── apps/
│   ├── valoric_core/         # Agent algebra, provider types, ULID
│   ├── valoric_runtime/      # Supervision trees, agent lifecycle
│   ├── valoric_provider/     # LLM gateway with failover (Broadway)
│   ├── valoric_web/          # Phoenix LiveView dashboard + REST API
│   └── valoric_workflows/    # Durable, event-sourced execution
├── config/                   # Shared configuration
├── openspec/                 # Spec-driven development changes
├── mix.exs                   # Umbrella project definition
└── verify.sh                 # Gate suite script
```

---

## REST API

```
GET    /health                   # Health check

# Browser routes (LiveView)
GET    /                         # Dashboard
GET    /agents                   # Agent list
GET    /agents/:id               # Agent detail
GET    /tenants                  # Tenant list
GET    /tenants/:id              # Tenant detail

# API routes
POST   /api/v1/tenants           # Create tenant
GET    /api/v1/tenants/:id       # Get tenant
POST   /api/v1/tenants/:id/agents    # Deploy agent
GET    /api/v1/tenants/:id/agents    # List tenant agents
GET    /api/v1/agents/:id        # Get agent
POST   /api/v1/agents/:id/invoke # Invoke agent
DELETE /api/v1/agents/:id        # Delete agent
GET    /api/v1/agents/:id/costs  # Agent costs
GET    /api/v1/tenants/:id/costs # Tenant costs
```

---

*Because agents shouldn't need babysitters. Agents need supervisors. OTP supervisors.*
