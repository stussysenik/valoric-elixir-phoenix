# Proposal: M4 — Durable Workflows

> **Language: Elixir 1.17+ / OTP 27+.** Laws are language-independent.

## Why

M3 proved multi-tenant agent isolation. M4 proves **workflow durability** — the property that makes Valoric a runtime, not just a process manager. An agent workflow that survives restarts is the difference between "tool you use" and "infrastructure you depend on."

The core idea: every step completion is an event persisted to the event store. On restart, the workflow replays from the last checkpoint, not from zero. Tool calls are idempotent — replaying an already-completed call returns the cached result.

## What Changes

- **Event store** — `Valoric.Workflows.EventStore` — persists workflow events (in SQLite via Ecto).
- **Workflow executor** — `Valoric.Workflows.Executor` — a GenServer that drives workflow steps, persists events, and supports replay.
- **Checkpointing** — before each tool call, the workflow state is checkpointed. On restart, the executor replays from the last checkpoint.
- **Idempotent tool calls** — each tool call has a dedup key. Replaying a completed call returns the cached result.
- **Workflow DSL** — the `Valoric.Agent.Workflow` struct supports steps, conditions, parallel branches.

## Dependencies

- **M3 (multi-tenancy)** — the tenant isolation, cost tracking.

## Non-goals

- **Clustering** — single-node event store only. Distributed event sourcing is M5.
- **Visual workflow builder** — workflows are defined in code/Lisp. Visual builder is Phase 3.
- **Complex Sagas** — no compensation transactions. Simple forward-only workflows.

## Success criteria

- `mix test` exits 0 with tests for: workflow replay from checkpoint, idempotent tool calls, event persistence.
- `verify.sh` exits 0.
- Live demo: 5-step workflow, kill at step 3, restart, resumes at step 3 with full context.
