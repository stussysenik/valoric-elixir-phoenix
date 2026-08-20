# RT PWA Factory — Specification

## ADDED Requirements

### Domain Types (closed algebraic)

```elixir
defmodule Valoric.RT.Intent do
  @type t :: %__MODULE__
    domain: domain(),
    shared_with: non_neg_integer(),       # 1..50
    changes: [change()],
    cadence: :instant | :frequent | :occasional
  }

  @type domain :: :shopping_list | :coordination_board | :packing_list | :availability
  @type change :: :add | :check | :assign | :update | :remove
end

defmodule Valoric.RT.Interview do
  @type t :: %__MODULE_{
    questions: [question()],
    answers: %{atom() => term()},
    complete: boolean()
  }

  @type question :: %{
    id: atom(),
    prompt: String.t(),
    options: [option()] | nil   # nil => free text
  }

  @type option :: %{value: term(), label: String.t()}
end

defmodule Valoric.RT.GeneratedApp do
  @type t :: %__MODULE_
    name: String.t(),                 # kebab-case app name
    module: atom(),                   # root module, e.g. ShoppingListApp
    schema: [schema_field()],
    live_view: atom(),                # the generated LiveView module
    template: Valoric.RT.Intent.domain(),
    deployable: boolean()
  }

  @type schema_field :: %{name: atom(), type: :string | :boolean | :integer | :references}
end
```

---

### Requirement: Intent interview captures domain, collaborators, change types, cadence

`Valoric.RT.Interview` SHALL present a structured set of questions and accumulate answers. When all required answers are present, `complete` becomes `true` and an `Intent` can be derived.

#### Scenario: Complete interview produces a valid Intent
- **GIVEN** the interview asks the four required questions (domain, shared_with, changes, cadence)
- **WHEN** all four are answered with valid values
- **THEN** `Interview.to_intent/1` returns `{:ok, %Intent{}}`
- **AND** `complete` is `true`

#### Scenario: Partial interview cannot produce an Intent
- **GIVEN** only two of the four required questions are answered
- **WHEN** `Interview.to_intent/1` is called
- **THEN** it returns `{:error, :incomplete}`
- **AND** `complete` is `false`

#### Scenario: shared_with is bounded 1..50
- **GIVEN** the user answers `shared_with: 0`
- **WHEN** the interview validates the answer
- **THEN** it returns `{:error, :out_of_range}`

#### Scenario: unknown domain is rejected
- **GIVEN** the user answers `domain: :spaceship_fleet`
- **WHEN** the interview validates the answer
- **THEN** it returns `{:error, :unsupported_domain}`

---

### Requirement: Layout generator selects the right template from the Intent

`Valoric.RT.Generator` SHALL map each `Intent.domain()` to exactly one LiveView + schema template. The mapping is total over the four supported domains.

#### Scenario: shopping_list domain generates a checkable list
- **GIVEN** an `Intent` with `domain: :shopping_list`, `changes: [:add, :check, :remove]`
- **WHEN** `Generator.generate(intent)` is called
- **THEN** it returns `{:ok, %GeneratedApp{template: :shopping_list}}`
- **AND** the schema contains `{:name, :string}`, `{:checked, :boolean}`, `{:added_by, :string}`
- **AND** the generated LiveView handles `add_item`, `toggle_item`, `remove_item` events

#### Scenario: each supported domain maps to a distinct template
- **GIVEN** one Intent per domain (`:shopping_list`, `:coordination_board`, `:packing_list`, `:availability`)
- **WHEN** each is passed to `Generator.generate/1`
- **THEN** each returns a `GeneratedApp` whose `live_view` module is distinct
- **AND** no two domains share the same schema

#### Scenario: unsupported domain produces an error, not a crash
- **GIVEN** an `Intent` with `domain: :spaceship_fleet` (escaped past interview)
- **WHEN** `Generator.generate/1` is called
- **THEN** it returns `{:error, :unsupported_domain}`

---

### Requirement: Real-time sync broadcasts mutations to all viewers via PubSub

A generated app's LiveView SHALL broadcast every mutation on a per-resource topic. All mounted viewers of that resource SHALL update within 100ms with no polling.

#### Scenario: mutation on one client appears on another
- **GIVEN** two clients mounted on the same generated shopping list
- **WHEN** client A fires `add_item` with "milk"
- **THEN** client B's view contains "milk" without a page refresh
- **AND** the update arrives via PubSub cast, not a client poll

#### Scenario: mutations are persisted before broadcast
- **GIVEN** a client fires `toggle_item`
- **WHEN** the event is handled
- **THEN** the SQLite row is updated before the broadcast is sent
- **AND** a viewer reconnecting sees the toggled state

#### Scenario: presence shows live viewer count
- **GIVEN** one client mounted on a resource
- **WHEN** a second client mounts the same resource
- **THEN** the first client's view shows a viewer count of 2 via `ValoricWeb.Presence`

#### Scenario: a client with stale state resyncs from DB on remount
- **GIVEN** a client that was disconnected during 5 mutations
- **WHEN** the client remounts the LiveView
- **THEN** the `mount/3` reads current state from SQLite
- **AND** the view matches the live state of other clients

---

### Requirement: SQLite persistence with reversible, idempotent migrations

Each generated app SHALL use SQLite via Ecto (`exqlite`). All migrations SHALL be reversible and idempotent.

#### Scenario: migration creates the items table
- **GIVEN** a freshly generated app with no database
- **WHEN** `mix ecto.migrate` is run
- **THEN** an `items` table exists with the generated schema fields
- **AND** the migration is reversible (`mix ecto.rollback` drops it cleanly)

#### Scenario: migration is idempotent
- **GIVEN** a generated app whose `items` table already exists
- **WHEN** migration runs again
- **THEN** it does not raise or duplicate — it no-ops via `IF NOT EXISTS` or equivalent

#### Scenario: the app runs with zero external services
- **GIVEN** a generated app on a machine with no PostgreSQL, no Redis
- **WHEN** `mix phx.server` is run
- **THEN** the app boots and serves the LiveView
- **AND** all state is read/written to the SQLite file

---

### Requirement: Generated app is an installable PWA

Each generated app SHALL ship a valid web app manifest and a service worker so it is installable on desktop and mobile.

#### Scenario: manifest is valid and installable
- **GIVEN** a generated and running app
- **WHEN** the PWA manifest at `/manifest.json` is fetched
- **THEN** it contains `name`, `short_name`, `start_url`, `display: "standalone"`, and `icons`
- **AND** the manifest passes the Lighthouse "Installable" audit

#### Scenario: service worker registers
- **GIVEN** a generated and running app loaded in a PWA-capable browser
- **WHEN** the page loads
- **THEN** a service worker is registered at `/service-worker.js`

#### Scenario: app launches in standalone mode when installed
- **GIVEN** the PWA has been installed to the home screen
- **WHEN** the user launches it
- **THEN** it opens without a browser chrome (display mode `standalone`)

---

### Requirement: Deployable output is a complete, runnable Mix project

`Generator.generate/1` SHALL emit a directory that is a self-contained Mix project — not a fragment.

#### Scenario: generated project compiles
- **GIVEN** the output of `Generator.generate/1` for a shopping list
- **WHEN** `mix deps.get` and `mix compile` are run in the output directory
- **THEN** compilation succeeds with no errors

#### Scenario: generated project runs end-to-end
- **GIVEN** a compiled generated shopping list app
- **WHEN** `mix phx.server` is run and the homepage is loaded
- **THEN** the shopping list LiveView renders
- **AND** an item can be added and appears in the list

#### Scenario: generated project includes a release
- **GIVEN** a generated app
- **WHEN** `mix release` is run
- **THEN** a self-contained OTP release is produced
- **AND** the release starts with `sqlite` as the only data dependency
