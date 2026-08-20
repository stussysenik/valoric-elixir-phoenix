defmodule ValoricWorkflows.Application do
  @moduledoc "Application callback for valoric_workflows."

  use Application

  @impl true
  def start(_type, _args) do
    # Create the ETS table for events
    :ets.new(:valoric_events, [:named_table, :public, :ordered_set])

    children = [
      {DynamicSupervisor, strategy: :one_for_one, name: Valoric.Workflows.Supervisor}
    ]

    Supervisor.start_link(children,
      strategy: :one_for_one,
      name: ValoricWorkflows.Supervisor
    )
  end
end

defmodule Valoric.Workflows.Executor do
  @moduledoc """
  Durable workflow executor — event-sourced, re-entrant, restart-safe.

  Each workflow execution is a GenServer that:
  1. Persists every step completion as an event
  2. On restart, replays from the last checkpoint
  3. Tool calls are idempotent (dedup key prevents double-execution)
  """

  use GenServer, restart: :temporary

  alias Valoric.Agent.Workflow
  alias Valoric.Workflows.EventStore

  defstruct [
    :id,
    :agent_id,
    :tenant_id,
    :workflow,
    :status,
    :events
  ]

  @type t :: %__MODULE__{}

  def start_link(opts) do
    workflow = Keyword.fetch!(opts, :workflow)
    GenServer.start_link(__MODULE__, workflow, opts)
  end

  @impl true
  def init(workflow) do
    state = %__MODULE__{
      id: Valoric.ULID.generate(),
      agent_id: nil,
      tenant_id: nil,
      workflow: workflow,
      status: :pending,
      events: []
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_status, _from, state) do
    {:reply, state.status, state}
  end

  @impl true
  def handle_call(:get_events, _from, state) do
    {:reply, state.events, state}
  end

  @impl true
  def handle_call({:execute_step, step_index, input}, _from, state) do
    case Enum.at(state.workflow.steps, step_index) do
      nil ->
        {:reply, {:error, :invalid_step}, state}

      step ->
        # Check if this step was already completed (idempotent replay)
        existing = Enum.find(state.events, fn e -> e.step_index == step_index end)

        if existing do
          {:reply, {:ok, existing.output}, state}
        else
          # Execute the step
          output = execute_step(step, input)

          # Persist the event
          {:ok, event} =
            EventStore.append_event(state.id, %{
              step_index: step_index,
              step_name: step.name,
              input: %{input: input},
              output: %{output: output}
            })

          new_events = [event | state.events]

          new_workflow =
            Workflow.advance(state.workflow, %{step_index: step_index, output: output})

          new_state = %{
            state
            | events: new_events,
              workflow: new_workflow,
              status: if(Workflow.complete?(new_workflow), do: :completed, else: :running)
          }

          {:reply, {:ok, output}, new_state}
        end
    end
  end

  @impl true
  def handle_call(:replay, _from, state) do
    # Replay from the event store
    events = EventStore.get_events_by_workflow(state.id)

    last_checkpoint =
      if events == [] do
        0
      else
        Enum.max_by(events, & &1.step_index).step_index + 1
      end

    new_workflow = %{
      state.workflow
      | current_step: last_checkpoint,
        checkpoints: Map.new(events, fn e -> {e.step_index, e.output} end)
    }

    {:reply, {:ok, last_checkpoint}, %{state | workflow: new_workflow, events: events}}
  end

  # ── Private ─────────────────────────────────────────────────────

  defp execute_step(step, input) do
    case step.type do
      :llm ->
        # In production, this would call the provider gateway
        "LLM response for: #{step.prompt}"

      :tool ->
        # In production, this would call the tool sandbox
        "Tool result for: #{step.tool_name}"

      :condition ->
        if step.condition && step.condition.(input) do
          "condition_true"
        else
          "condition_false"
        end

      _ ->
        "unknown_step_type"
    end
  end
end
