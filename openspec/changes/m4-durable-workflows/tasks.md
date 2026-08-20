# Tasks: M4 — Durable Workflows

- [ ] 1. **Event store.** Create `Valoric.Workflows.EventStore` with Ecto + SQLite. Test: persist event, read events by workflow_id.
- [ ] 2. **Workflow executor.** Enhance `Valoric.Workflows.Executor` to drive steps and persist events. Test: execute 3-step workflow.
- [ ] 3. **Checkpoint/replay.** Implement `replay_from_events/2` — rebuilds workflow state from events. Test: replay from checkpoint.
- [ ] 4. **Idempotent tool calls.** Add dedup key to tool calls. Test: replaying a step returns cached result.
- [ ] 5. **Step type dispatch.** Implement `:llm`, `:tool`, `:condition` step execution. Test: each step type executes correctly.
