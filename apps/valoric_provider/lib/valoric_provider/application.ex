defmodule ValoricProvider.Application do
  @moduledoc """
  Application callback for valoric_provider.

  Starts the Broadway pipeline for LLM request routing.
  """

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {Valoric.Provider.Gateway, []}
    ]

    Supervisor.start_link(children,
      strategy: :one_for_one,
      name: ValoricProvider.Supervisor
    )
  end
end
