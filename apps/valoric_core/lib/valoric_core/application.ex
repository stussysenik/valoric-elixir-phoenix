defmodule ValoricCore.Application do
  @moduledoc """
  Application callback for valoric_core.
  Starts the top-level supervisor for the core domain.
  """

  use Application

  @impl true
  def start(_type, _args) do
    children = []

    Supervisor.start_link(children,
      strategy: :one_for_one,
      name: ValoricCore.Supervisor
    )
  end
end
