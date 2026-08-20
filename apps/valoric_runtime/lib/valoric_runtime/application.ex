defmodule ValoricRuntime.Application do
  @moduledoc """
  Application callback for valoric_runtime.

  Starts the root supervision tree:
    Valoric.DynamicSupervisor (:one_for_one)
    └── (dynamically spawned tenant supervisors and agents)

  Also starts the process registry and telemetry.
  """

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      # Registry for looking up agents by ID (distributed by default)
      {Registry, keys: :unique, name: Valoric.AgentRegistry},
      # Registry for tenant supervisors and agent supervisors
      {Registry, keys: :unique, name: Valoric.Tenants.Registry},
      # Dynamic supervisor for tenant subtrees
      {DynamicSupervisor, strategy: :one_for_one, name: Valoric.DynamicSupervisor},
      # Task supervisor for sandboxed tool execution
      {Task.Supervisor, name: Valoric.Tools.Supervisor}
    ]

    Supervisor.start_link(children,
      strategy: :one_for_one,
      name: ValoricRuntime.Supervisor
    )
  end
end
