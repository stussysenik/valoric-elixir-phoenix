# Tasks: m1-umbrella-scaffold

> **Language: Elixir 1.17+ / OTP 27+.** Laws are language-independent.

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. If the spec is ambiguous, write the question to
`openspec/changes/m1-umbrella-scaffold/NOTES.md` and stop that task — never improvise.

- [ ] 1. **Root umbrella project.** Create `mix.exs` at repo root defining the
      umbrella with `:apps_path: "apps"`, common dependencies (`phoenix`,
      `phoenix_live_view`, `ecto_sql`, `postgrex`, `broadway`, `nebulex`,
      `libcluster`, `jason`, `telemetry_metrics`, `telemetry_poller`),
      and aliases. Test: `mix deps.get && mix compile` exits 0.

- [ ] 2. **`apps/valoric_core/`.** Create the core OTP application with
      `mix new valoric_core --sup`. Define:
      - `Valoric.Agent.Def` — the five-constructor struct
      - `Valoric.Provider.Chain` — provider chain type
      - `Valoric.Agent.Budget` — budget ceiling struct
      - `Valoric.Agent.Workflow` — workflow struct
      - `Valoric.Agent.Memory` — memory strategy type
      - `Valoric.ULID` — ULID generation wrapper
      Test: `mix test` in `valoric_core/` — every struct creates and round-trips.

- [ ] 3. **`apps/valoric_runtime/`.** Create the runtime OTP application with
      `mix new valoric_runtime --sup`. Add dependency on `valoric_core`.
      Define:
      - `Valoric.DynamicSupervisor` — root supervisor (`:one_for_one`)
      - `Valoric.Tenants.TenantSupervisor` — per-tenant supervisor
      - `Valoric.Agents.Agent` — GenServer skeleton with `start_link/1`,
        `handle_call(:health, ...)` returning `:ok`
      - `Valoric.Runtime` — public API: `start_agent/1`, `stop_agent/1`,
        `list_agents/0`
      Test: start a DynamicSupervisor, start an agent, ping it via `:health`,
      verify it's in `which_children`.

- [ ] 4. **`apps/valoric_provider/`.** Create the provider OTP application with
      `mix new valoric_provider --sup`. Add dependency on `valoric_core`. Define:
      - `Valoric.Provider.Gateway` — Broadway pipeline with a stub producer
      - `Valoric.Provider.Request` — canonical request struct
      - `Valoric.Provider.Response` — canonical response struct
      - `Valoric.Provider.Behaviour` — provider behaviour callback
      - `Valoric.Provider.Adapter` — adapter helper module
      - `Valoric.Provider.Stub` — test double provider
      Test: Broadway topology starts; a message flows through the pipeline.

- [ ] 5. **`apps/valoric_web/`.** Create the Phoenix application with
      `mix phx.new valoric_web --no-ecto --no-mailer`. Add dependencies on
      `valoric_core`, `valoric_runtime`, `valoric_provider`. Define:
      - `ValoricWeb.Endpoint` — Phoenix endpoint (generated)
      - `ValoricWeb.Router` — root route → `PageController`
      - `ValoricWeb.PageController` — returns 200 with "Valoric B2B"
      - `ValoricWeb.PageLive` — minimal LiveView mount
      Test: `GET /` returns 200; LiveView mount renders.

- [ ] 6. **`apps/valoric_workflows/`.** Create the workflows OTP application with
      `mix new valoric_workflows --sup`. Add dependency on `valoric_core`.
      Define:
      - `Valoric.Workflows.Executor` — skeleton GenServer
      - `Valoric.Workflows.Step` — step struct
      - `Valoric.Workflows.Checkpoint` — checkpoint struct
      Test: Executor starts and responds to `:ping`.

- [ ] 7. **Configuration.** Create `config/config.exs`, `config/dev.exs`,
      `config/test.exs`, `config/runtime.exs`. Wire endpoint config,
      Ecto repo (for later), Broadway config, and Logger level per env.
      Test: `MIX_ENV=test mix compile` exits 0; `MIX_ENV=dev mix compile` exits 0.

- [ ] 8. **`verify.sh`.** Create a bash script that runs the cumulative gate:
      ```bash
      #!/usr/bin/env bash
      set -euo pipefail
      cd "$(dirname "$0")"
      GATES=("deps" "compile" "format" "test")
      for gate in "${GATES[@]}"; do
        case "$gate" in
          deps)     echo "=== GATE: deps ===" && mix deps.get || { echo "GATE FAILED: deps"; exit 1 };;
          compile)  echo "=== GATE: compile ===" && mix compile --warnings-as-errors || { echo "GATE FAILED: compile"; exit 1 };;
          format)   echo "=== GATE: format ===" && mix format --check-formatted || { echo "GATE FAILED: format"; exit 1 };;
          test)     echo "=== GATE: test ===" && mix test || { echo "GATE FAILED: test"; exit 1 };;
        esac
      done
      echo "ALL GATES PASSED"
      ```
      Test: `./verify.sh` exits 0 and prints "ALL GATES PASSED" on a clean build.

- [ ] 9. **Repository hygiene.** Create `.formatter.exs`, `.gitignore`,
      `.tool-versions` (or `.credo.exs` if desired), and a top-level
      `README.md` describing the project, the architecture, and the build plan.
      Test: `mix format --check-formatted` exits 0.
