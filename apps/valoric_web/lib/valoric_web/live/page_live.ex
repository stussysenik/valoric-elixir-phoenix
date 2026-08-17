defmodule ValoricWeb.PageLive do
  @moduledoc """
  Root dashboard — shows agent fleet overview in real-time.

  Subscribes to Phoenix PubSub for agent lifecycle events.
  No polling — state changes arrive in <5ms.
  """

  use ValoricWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(Valoric.PubSub, "agents:*")
      Phoenix.PubSub.subscribe(Valoric.PubSub, "tenants:*")
    end

    {:ok,
     assign(socket,
       agents: Valoric.Runtime.list_agents(),
       total_agents: 0,
       active_agents: 0,
       total_spend: %{dollars: 0.0, tokens: 0},
       uptime: "0s"
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="valoric-dashboard">
      <header class="dashboard-header">
        <h1>Valoric B2B</h1>
        <p class="tagline">Agentic Infrastructure — Always On</p>
      </header>

      <section class="metrics-grid">
        <div class="metric-card">
          <span class="metric-value">{@total_agents}</span>
          <span class="metric-label">Total Agents</span>
        </div>
        <div class="metric-card">
          <span class="metric-value">{@active_agents}</span>
          <span class="metric-label">Active Agents</span>
        </div>
        <div class="metric-card">
          <span class="metric-value">$ {@total_spend.dollars |> Float.round(2)}</span>
          <span class="metric-label">Total Spend</span>
        </div>
        <div class="metric-card">
          <span class="metric-value">{format_number(@total_spend.tokens)}</span>
          <span class="metric-label">Tokens Used</span>
        </div>
      </section>

      <section class="agents-section">
        <h2>Agent Fleet</h2>
        <%= if @agents == [] do %>
          <p class="empty-state">No agents running. Deploy your first agent to get started.</p>
        <% else %>
          <ul class="agent-list">
            <%= for {agent_id, state} <- @agents do %>
              <li class="agent-item">
                <span class="agent-status status-#{state}"></span>
                <span class="agent-id">{agent_id}</span>
                <span class="agent-state">{state}</span>
              </li>
            <% end %>
          </ul>
        <% end %>
      </section>

      <footer class="dashboard-footer">
        <span>Status: <strong>Nominal</strong></span>
        <span>BEAM: <strong><%= System.otp_release() %></strong></span>
        <span>Uptime: <strong><%= @uptime %></strong></span>
      </footer>
    </div>
    """
  end

  @impl true
  def handle_info({:agent_started, agent_id}, socket) do
    {:noreply, update(socket, :agents, &[{agent_id, :idle} | &1])}
  end

  def handle_info({:agent_state_changed, agent_id, state}, socket) do
    agents =
      socket.assigns.agents
      |> Enum.map(fn
        {^agent_id, _} -> {agent_id, state} -> {agent_id, state}
        other -> other
      end)

    {:noreply, assign(socket, agents: agents)}
  end

  def handle_info({:agent_stopped, agent_id}, socket) do
    {:noreply, update(socket, :agents, &Enum.reject(&1, fn {id, _} -> id == agent_id end))}
  end

  # ── Private ─────────────────────────────────────────────────────

  defp format_number(n) when is_integer(n) do
    n |> Integer.to_string() |> String.reverse() |> String.graphemes() |> Enum.chunk_every(3) |> Enum.join(",") |> String.reverse()
  end
end
