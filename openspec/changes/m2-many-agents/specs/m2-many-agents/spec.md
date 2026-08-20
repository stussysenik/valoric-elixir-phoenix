# M2 — Many Agents, One Tenant Specification

## ADDED Requirements

### Requirement: Dynamic agent batch spawning

The runtime SHALL support starting multiple agents in a batch operation. `Valoric.Runtime.start_batch/1` accepts a list of agent definitions and returns a list of started PIDs.

#### Scenario: Batch start 10 agents
- **GIVEN** 10 valid agent definitions
- **WHEN** I call `Valoric.Runtime.start_batch(defs)`
- **THEN** it returns `{:ok, pids}` where length(pids) == 10
- **AND** all 10 agents appear in `Valoric.Runtime.list_agents/0`

#### Scenario: Batch start with one invalid definition
- **GIVEN** a list of 5 agent definitions where one has an empty name
- **WHEN** I call `Valoric.Runtime.start_batch(defs)`
- **THEN** it returns `{:error, :invalid_def, index}` indicating which definition failed

### Requirement: Tool sandbox with timeout

Each tool invocation SHALL run in a supervised process with a configurable timeout. If the tool exceeds its timeout, the process is terminated and the agent receives an error.

#### Scenario: Tool completes within timeout
- **GIVEN** a tool with `timeout_ms: 30000`
- **WHEN** the tool completes in 5 seconds
- **THEN** the result is returned to the agent

#### Scenario: Tool exceeds timeout
- **GIVEN** a tool with `timeout_ms: 1000`
- **WHEN** the tool runs for 2 seconds
- **THEN** the tool process is terminated
- **AND** the agent receives `{:error, :timeout}`

#### Scenario: Tool crashes
- **GIVEN** a tool that raises an exception
- **WHEN** the tool process crashes
- **THEN** the agent receives `{:error, :tool_crashed}`
- **AND** the agent continues running (does not crash)

### Requirement: Cost tracking per agent

Every LLM call SHALL record cost data to the agent's spend accumulator. The spend includes `dollars` (float) and `tokens` (non_neg_integer).

#### Scenario: Agent accumulates cost
- **GIVEN** a running agent
- **WHEN** an LLM call costs $0.02 and 150 tokens
- **THEN** the agent's spend increases by $0.02 and 150 tokens

#### Scenario: Agent hits budget ceiling
- **GIVEN** an agent with a daily budget of $1.00
- **WHEN** accumulated spend reaches $1.00
- **THEN** the agent transitions to `:paused` state
- **AND** no further LLM calls are made until budget resets

### Requirement: Agent list with filtering

`Valoric.Runtime.list_agents/0` SHALL return all running agents with their current state. An optional filter by state SHALL be supported.

#### Scenario: List all agents
- **GIVEN** 5 running agents
- **WHEN** I call `Valoric.Runtime.list_agents/0`
- **THEN** it returns a list of `{agent_id, state}` tuples

#### Scenario: Filter by state
- **GIVEN** 5 agents where 3 are `:idle` and 2 are `:running`
- **WHEN** I call `Valoric.Runtime.list_agents(state: :idle)`
- **THEN** it returns only the 3 idle agents

### Requirement: Cerebras provider integration

The Cerebras adapter SHALL make real HTTP calls to the Cerebras Inference API when `CEREBRAS_API_KEY` is set. When the key is not set, it returns an error.

#### Scenario: Live Cerebras call
- **GIVEN** `CEREBRAS_API_KEY` is set to a valid key
- **WHEN** I send a request through the gateway with `provider_chain: [{:cerebras, "llama3.1-8b"}]`
- **THEN** the response contains real model output

#### Scenario: Missing API key
- **GIVEN** `CEREBRAS_API_KEY` is not set
- **WHEN** I attempt a Cerebras call
- **THEN** the adapter returns `{:error, :missing_api_key}`
- **AND** the gateway falls through to the next provider in the chain

### Requirement: Dashboard real-time fleet view

The LiveView dashboard SHALL display all running agents with real-time state updates via Phoenix PubSub.

#### Scenario: Agents appear on dashboard
- **GIVEN** the dashboard is mounted
- **WHEN** a new agent is started
- **THEN** the dashboard shows the new agent within 100ms (PubSub push)

#### Scenario: Agent state updates in real-time
- **GIVEN** an agent displayed as `:idle`
- **WHEN** the agent transitions to `:running`
- **THEN** the dashboard updates to show `:running` without page refresh
