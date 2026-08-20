# M4 — Durable Workflows Specification

## ADDED Requirements

### Requirement: Event store persistence

Workflow events SHALL be persisted to the event store. Each event includes: workflow_id, step_index, step_name, input, output, timestamp.

#### Scenario: Event is persisted
- **GIVEN** a running workflow
- **WHEN** a step completes
- **THEN** an event is written to the event store
- **AND** the event includes the step index and output

### Requirement: Workflow replay from checkpoint

On restart, a workflow SHALL replay from the last checkpoint, not from the beginning.

#### Scenario: Workflow resumes from checkpoint
- **GIVEN** a workflow that completed steps 0, 1, 2
- **WHEN** the workflow process restarts
- **THEN** the workflow resumes at step 3
- **AND** the context from steps 0-2 is available

### Requirement: Idempotent tool calls

Tool calls SHALL be idempotent — replaying a completed call returns the cached result without re-executing.

#### Scenario: Tool call is not re-executed
- **GIVEN** a tool call that completed with result "cached_result"
- **WHEN** the workflow replays that step
- **THEN** the cached result is returned
- **AND** the tool function is not called again

### Requirement: Workflow step types

The workflow DSL SHALL support: `:llm` steps (call the LLM), `:tool` steps (invoke a tool), `:condition` steps (branch based on prior output).

#### Scenario: LLM step
- **GIVEN** a workflow with an LLM step
- **WHEN** the step executes
- **THEN** the LLM is called with the step's prompt
- **AND** the output is recorded

#### Scenario: Condition step
- **GIVEN** a workflow with a condition step
- **WHEN** the condition evaluates to true
- **THEN** the true branch is taken
