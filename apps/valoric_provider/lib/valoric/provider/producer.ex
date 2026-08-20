defmodule Valoric.Provider.Producer do
  @moduledoc """
  Broadway producer for LLM requests.

  Uses a GenStage producer that holds an internal queue.
  Requests are pushed via `push_request/1` and dispatched
  on demand by Broadway's processor processes.
  """

  use GenStage

  require Logger

  def start_link(_opts) do
    GenStage.start_link(__MODULE__, [], name: __MODULE__)
  end

  @doc "Push a request into the pipeline."
  @spec push_request(map() | Valoric.Provider.Request.t()) :: :ok
  def push_request(request) do
    GenStage.cast(__MODULE__, {:push, request})
  end

  # ── GenStage callbacks ─────────────────────────────────────────

  def init(_) do
    {:producer, {:queue.new(), 0},
     dispatcher: {GenStage.DemandDispatcher, shuffle_demands_on_first_dispatch: true}}
  end

  def handle_cast({:push, request}, {queue, demand}) do
    queue = :queue.in(request, queue)
    dispatch(queue, demand)
  end

  def handle_demand(incoming_demand, {queue, demand}) when incoming_demand > 0 do
    dispatch(queue, demand + incoming_demand)
  end

  defp dispatch(queue, 0), do: {:noreply, [], {queue, 0}}

  defp dispatch(queue, demand) do
    {items, queue} = dequeue(queue, demand)
    {:noreply, items, {queue, demand - length(items)}}
  end

  defp dequeue(queue, n) do
    dequeue(queue, n, [])
  end

  defp dequeue(queue, 0, acc), do: {Enum.reverse(acc), queue}

  defp dequeue(queue, n, acc) do
    case :queue.out(queue) do
      {{:value, item}, queue} -> dequeue(queue, n - 1, [item | acc])
      {:empty, queue} -> {Enum.reverse(acc), queue}
    end
  end
end
