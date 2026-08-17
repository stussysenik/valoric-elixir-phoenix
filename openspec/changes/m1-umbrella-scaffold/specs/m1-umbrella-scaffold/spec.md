# m1-umbrella-scaffold Specification

## ADDED Requirements

### Requirement: Root umbrella project compiles and starts

The root project SHALL be an Elixir umbrella application named `valoric` with a
`mix.exs` that defines the umbrella structure, common dependencies, and per-app
build paths. Running `mix deps.get && mix compile` SHALL exit 0.

#### Scenario: Clean clone compiles
- **GIVEN** a clean clone of the repository
- **WHEN** I run `mix deps.get && mix compile`
- **THEN** the command exits 0 with no warnings when `--warnings-as-errors` is set

#### Scenario: Umbrella lists all child apps
- **GIVEN** the umbrella project
- **WHEN** I run `mix app.tree`
- **THEN** it lists `valoric_core`, `valoric_runtime`, `valoric_provider`, `valoric_web`, `valoric_workflows`

### Requirement: valoric_core defines the agent algebra

`valoric_core` SHALL define the five-constructor agent struct (`Valoric.Agent.Def`),
the provider chain struct, the budget struct, and the workflow struct. These types
SHALL be the single source of truth for agent representation across all apps.

#### Scenario: Agent struct has exactly the five fields
- **GIVEN** `Valoric.Agent.Def` is loaded
- **WHEN** I inspect its `__struct__` fields
- **THEN** it has exactly: `:id`, `:tenant_id`, `:name`, `:provider_chain`, `:budget`, `:memory`, `:tools`, `:workflow`

#### Scenario: Invalid agent struct cannot be constructed
- **GIVEN** `Valoric.Agent.Def`
- **WHEN** I attempt to create one without required fields
- **THEN** it raises at compile time or struct validation fails at runtime

### Requirement: valoric_runtime defines the supervision structure

`valoric_runtime` SHALL define `Valoric.DynamicSupervisor` (root supervisor),
`Valoric.Tenants.TenantSupervisor` (per-tenant), and `Valoric.Agents.Agent`
(GenServer skeleton). The supervision tree SHALL start with the application.

#### Scenario: Supervision tree starts on application boot
- **GIVEN** the application is started
- **WHEN** I call `which_children(Valoric.DynamicSupervisor)`
- **THEN** it returns a non-empty list of running children

#### Scenario: Agent GenServer starts and responds to ping
- **GIVEN** `Valoric.Agents.Agent` is implemented
- **WHEN** I start an agent via `Valoric.Runtime.start_agent/1`
- **THEN** the agent responds to a health check call

### Requirement: valoric_provider defines the gateway skeleton

`valoric_provider` SHALL define `Valoric.Provider.Gateway` as a Broadway pipeline
with no real providers yet (stub producer). It SHALL define the canonical LLM
request/response types and the provider behavior.

#### Scenario: Gateway Broadway pipeline starts
- **GIVEN** the provider gateway is started
- **WHEN** I call `Broadway.topology(Valoric.Provider.Gateway)`
- **THEN** it returns a running Broadway topology

### Requirement: valoric_web serves a dashboard

`valoric_web` SHALL define a Phoenix application with a root route (`/`) that
returns 200 with a minimal HTML response. The Phoenix endpoint SHALL start
and bind to the configured port.

#### Scenario: Root path returns 200
- **GIVEN** the Phoenix server is running
- **WHEN** I send `GET /`
- **THEN** the response status is 200

#### Scenario: Dashboard mount renders without error
- **GIVEN** a `ValoricWeb.PageLive` LiveView
- **WHEN** I mount the live view
- **THEN** it renders without raising

### Requirement: verify.sh gates the cumulative build

A `verify.sh` script SHALL exist at the repo root. It SHALL run:
1. `mix deps.get`
2. `mix compile --warnings-as-errors`
3. `mix test`
4. `mix format --check-formatted`

It SHALL exit 0 only if all gates pass. It SHALL print "ALL GATES PASSED" on
success and "GATE FAILED: <name>" on each failure.

#### Scenario: All gates pass
- **GIVEN** all requirements are implemented
- **WHEN** I run `./verify.sh`
- **THEN** it exits 0 and prints "ALL GATES PASSED"

#### Scenario: Compile warning fails the gate
- **GIVEN** there is a compiler warning
- **WHEN** I run `./verify.sh`
- **THEN** it exits non-zero and prints "GATE FAILED: compile"
