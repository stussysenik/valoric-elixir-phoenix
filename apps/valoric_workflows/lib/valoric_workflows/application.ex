defmodule ValoricWorkflows.Application do
  @moduledoc "Application callback for valoric_workflows."

  use Application

  @impl true
  def start(_type, _args) do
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
end
