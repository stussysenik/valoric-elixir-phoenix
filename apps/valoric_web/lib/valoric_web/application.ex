defmodule ValoricWeb.Application do
  @moduledoc """
  Application callback for valoric_web.

  Starts:
  - Phoenix PubSub (for real-time dashboard updates)
  - Ecto repository (SQLite)
  - Phoenix Endpoint (HTTP + WebSocket)
  """

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      # PubSub for real-time events
      {Phoenix.PubSub, name: Valoric.PubSub},
      # SQLite repository
      ValoricWeb.Repo,
      # Phoenix endpoint (HTTP + WebSocket)
      ValoricWeb.Endpoint
    ]

    Supervisor.start_link(children,
      strategy: :one_for_one,
      name: ValoricWeb.Supervisor
    )
  end

  @impl true
  def config_change(changed, _new, removed) do
    ValoricWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
