defmodule ValoricWeb.Router do
  @moduledoc """
  Valoric B2B Router — REST + WebSocket + LiveView routes.
  """

  use ValoricWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {ValoricWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  # ── Browser ─────────────────────────────────────────────────────

  scope "/", ValoricWeb do
    pipe_through :browser

    # LiveView dashboard at root
    live "/", PageLive, :index
    live "/agents", AgentLive.Index, :index
    live "/agents/:id", AgentLive.Show, :show
    live "/tenants", TenantLive.Index, :index
    live "/tenants/:id", TenantLive.Show, :show
  end

  # ── API ─────────────────────────────────────────────────────────

  scope "/api/v1", ValoricWeb do
    pipe_through :api

    post "/tenants", TenantController, :create
    get "/tenants/:id", TenantController, :show
    get "/tenants/:id/agents", AgentController, :index
    post "/tenants/:id/agents", AgentController, :create
    get "/agents/:id", AgentController, :show
    post "/agents/:id/invoke", AgentController, :invoke
    delete "/agents/:id", AgentController, :delete
    get "/agents/:id/costs", AgentController, :costs
    get "/tenants/:id/costs", TenantController, :costs
  end

  # ── Health check ────────────────────────────────────────────────

  scope "/", ValoricWeb do
    get "/health", HealthController, :index
  end
end
