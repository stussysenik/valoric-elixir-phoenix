defmodule Valoric.Workflows.EventStore do
  @moduledoc """
  Event store for durable workflows.

  Every workflow step completion is an event. Events are persisted to
  an ETS table (zero config, fast). On restart, the workflow replays
  from the events to rebuild its state.

  This is NOT Commanded/Axon (yet). It's a hand-rolled event store
  that's good enough for single-node durability. The Levelsio philosophy:
  build fast, validate, then scale.
  """

  alias Valoric.Workflows.Event

  @doc "Append an event to the event store."
  @spec append_event(String.t(), map()) :: {:ok, Event.t()} | {:error, term()}
  def append_event(workflow_id, data) do
    event = %{
      id: Valoric.ULID.generate(),
      workflow_id: workflow_id,
      step_index: Map.get(data, :step_index, 0),
      step_name: Map.get(data, :step_name, "unknown"),
      input: Jason.encode!(Map.get(data, :input, %{})),
      output: Jason.encode!(Map.get(data, :output, %{})),
      inserted_at: DateTime.utc_now()
    }

    :ets.insert(
      :valoric_events,
      {event.id, event.workflow_id, event.step_index, event.step_name, event.input, event.output,
       event.inserted_at}
    )

    {:ok, struct!(Event, Map.to_list(event))}
  end

  @doc "Get all events for a workflow, ordered by step_index."
  @spec get_events_by_workflow(String.t()) :: list(Event.t())
  def get_events_by_workflow(workflow_id) do
    :ets.select(:valoric_events, [
      {{:_, :"$1", :"$2", :"$3", :"$4", :"$5", :_}, [{:==, :"$1", workflow_id}],
       [{{:"$2", :"$3", :"$4", :"$5"}}]}
    ])
    |> Enum.map(fn {step_index, step_name, input, output} ->
      %Event{
        id: Valoric.ULID.generate(),
        workflow_id: workflow_id,
        step_index: step_index,
        step_name: step_name,
        input: input,
        output: output,
        inserted_at: DateTime.utc_now()
      }
    end)
    |> Enum.sort_by(& &1.step_index)
  end

  @doc "Get the last checkpoint (highest step_index) for a workflow."
  @spec last_checkpoint(String.t()) :: non_neg_integer()
  def last_checkpoint(workflow_id) do
    case get_events_by_workflow(workflow_id) do
      [] -> 0
      events -> events |> Enum.max_by(& &1.step_index) |> Map.get(:step_index)
    end
  end
end
