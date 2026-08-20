defmodule ValoricWeb.AgentLive.Index do
  @moduledoc "Agent fleet overview — real-time LiveView."

  use ValoricWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(Valoric.PubSub, "agents:*")
    end

    {:ok, assign(socket, agents: [], page_title: "Agents")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="agent-fleet">
      <h1>Agent Fleet</h1>
      <table>
        <thead>
          <tr>
            <th>ID</th>
            <th>State</th>
            <th>Actions</th>
          </tr>
        </thead>
        <tbody>
          <%= for {_pid, _state} <- @agents do %>
            <tr>
              <td>{_pid}</td>
              <td>{_state}</td>
              <td>
                <button>Stop</button>
              </td>
            </tr>
          <% end %>
        </tbody>
      </table>
    </div>
    """
  end
end

defmodule ValoricWeb.AgentLive.Show do
  @moduledoc "Single agent detail view."

  use ValoricWeb, :live_view

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    {:ok, assign(socket, agent_id: id, state: :unknown)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="agent-detail">
      <h1>Agent <%= @agent_id %></h1>
      <p>State: <%= @state %></p>
    </div>
    """
  end
end

defmodule ValoricWeb.TenantLive.Index do
  @moduledoc "Tenant overview."

  use ValoricWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, tenants: [])}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="tenants">
      <h1>Tenants</h1>
      <p>Multi-tenant isolation at the process level.</p>
    </div>
    """
  end
end

defmodule ValoricWeb.TenantLive.Show do
  @moduledoc "Single tenant detail."

  use ValoricWeb, :live_view

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    {:ok, assign(socket, tenant_id: id)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="tenant-detail">
      <h1>Tenant <%= @tenant_id %></h1>
    </div>
    """
  end
end
