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
      # Dynamic supervisor for tenant subtrees
      {DynamicSupervisor, strategy: :one_for_one, name: Valoric.DynamicSupervisor}
    ]

    Supervisor.start_link(children,
      strategy: :one_for_one,
      name: ValoricRuntime.Supervisor
    )
  end
end
