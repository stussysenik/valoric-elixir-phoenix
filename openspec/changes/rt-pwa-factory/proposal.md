# Proposal: RT PWA Factory — Generate Real-Time Apps

> **Language: Elixir 1.17+ / OTP 27+.** Laws are language-independent.

## Why

The original thesis sells an *agent runtime* — BEAM supervision as the moat, billed per agent-hour. That thesis is correct but its product is abstract: "run my agent reliably" is hard to demo in 30 seconds and harder to charge for before the customer feels the value.

This change **keeps the moat, changes the product**. The BEAM's free concurrency + LiveView's zero-polling realtime is not just useful for agents — it is a **communication protocol for a whole class of daily-life apps that the current stack cannot build cheaply**: shared, real-time, multi-user, installable PWAs. Rails/Node need Redis + a WebSocket service + horizontal-scaling math to fake what the BEAM gives for free. We ship that as a *product customers can see touch and install in 30 seconds*.

The new promise: **"Describe what you want to share, in real time, with the people you share it with. We generate a deployable, installable app. It just updates — live, on every phone."**

The golden mine is daily-life coordination: shared shopping lists, family boards, packing lists, "are we on?" planners. Real-time is not a feature here — it is the *protocol the app happens over*. The first generated app is the **shared shopping list**: smallest complete real-time daily-life app, two people, one list, instant sync, installable on both phones.

## What Changes

- **Intent interview (meta-frontend)** — a LiveView page that asks structured questions: *what are you sharing, with whom, what can change, how fast.* The answers drive the generator.
- **Layout generator** — from the interview answers, produces the best HEEx layout for the domain (a checkable list for shopping, a board for coordination, etc.). First template: real-time checkable list.
- **Real-time sync engine** — Phoenix PubSub + LiveView: one user's mutation broadcasts to all viewers instantly. No polling. Presence shows who's viewing. This is the protocol layer.
- **SQLite persistence** — Ecto + SQLite (via `exqlite`). The generated app stores its own state locally, deploys anywhere, needs no external DB. The whole app is a single binary-friendlable deploy.
- **PWA shell** — generated apps are installable: manifest + service worker + icons. Works offline-tolerant (spotty basement connectivity at the grocery store).
- **Deployable output** — the generator emits a complete Mix project the user can `mix phx.server` or release. SQLite means zero external dependencies.

## Dependencies

- **Existing stack** — the umbrella app, Phoenix, LiveView, PubSub, Presence are all in place (M1). This change builds *on top* of that infrastructure; it does not rebuild it.
- **SQLite** — `ecto_sql` + `exqlite` adapter replaces PostgreSQL for generated apps. The Valoric *platform* itself may keep Postgres; the *generated apps* use SQLite for zero-dependency deployability.
- **No LLM required for MVP** — the generator is template-driven (interview → template → rendered app). LLM-assisted layout generation is a future enrichment, not a dependency.

## Non-goals

- **LLM-powered generation** — the MVP uses structured templates. "Best layout" means the right template for the domain, filled from interview answers. Generative-AI layout is a later wave.
- **Multi-app management / canvas** — this change generates *one* app instance. A visual canvas for editing generated apps, a dashboard of many generated apps, multi-user accounts — all later.
- **Clustering / distribution** — single-node. The generated app runs on one machine. Distribution is a later wave.
- **Agent runtime features** — none of the agent algebra, provider chains, or workflow engines are in this product. This is a real-time PWA generator; the runtime was the previous product. The shared substrate (BEAM/LiveView/PubSub) is the only inheritance.

## Success criteria

- A student session implements the module from the spec alone, zero clarifying questions, in ≤3 burst days.
- `mix test` exits 0 with tests for: interview → app generation, real-time sync between two clients, SQLite persistence, PWA manifest validity.
- `verify.sh` exits 0 and prints "ALL GATES PASSED".
- Live demo: open the generated shopping list on two browser windows (or two phones), check an item off on one, watch it cross out on the other — live, no refresh. Install it as a PWA on a phone.
