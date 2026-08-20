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
    end

    agents = Valoric.Runtime.list_agents()

    {:ok,
     assign(socket,
       agents: agents,
       total_agents: length(agents),
       active_agents: count_by_state(agents, :running),
       total_spend: %{dollars: 0.0, tokens: 0}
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
          <span class="metric-value"><%= @total_agents %></span>
          <span class="metric-label">Total Agents</span>
        </div>
        <div class="metric-card">
          <span class="metric-value"><%= @active_agents %></span>
          <span class="metric-label">Active Agents</span>
        </div>
        <div class="metric-card">
          <span class="metric-value">$ <%= Float.round(@total_spend.dollars, 2) %></span>
          <span class="metric-label">Total Spend</span>
        </div>
        <div class="metric-card">
          <span class="metric-value"><%= format_number(@total_spend.tokens) %></span>
          <span class="metric-label">Tokens Used</span>
        </div>
      </section>

      <section class="agents-section">
        <h2>Agent Fleet</h2>
        <%= if @agents == [] do %>
          <p class="empty-state">No agents running. Deploy your first agent to get started.</p>
        <% else %>
          <ul class="agent-list">
            <%= for {_agent_id, state} <- @agents do %>
              <li class="agent-item">
                <span class={"agent-status status-#{state}"}></span>
                <span class="agent-state"><%= state %></span>
              </li>
            <% end %>
          </ul>
        <% end %>
      </section>

      <footer class="dashboard-footer">
        <span>Status: <strong>Nominal</strong></span>
        <span>BEAM: <strong><%= System.otp_release() %></strong></span>
      </footer>
    </div>
    """
  end

  @impl true
  def handle_info({:agent_started, _agent_id}, socket) do
    agents = Valoric.Runtime.list_agents()

    {:noreply,
     assign(socket,
       agents: agents,
       total_agents: length(agents),
       active_agents: count_by_state(agents, :running)
     )}
  end

  def handle_info({:agent_state_changed, _agent_id, _state}, socket) do
    agents = Valoric.Runtime.list_agents()

    {:noreply,
     assign(socket,
       agents: agents,
       active_agents: count_by_state(agents, :running)
     )}
  end

  def handle_info({:agent_stopped, _agent_id}, socket) do
    agents = Valoric.Runtime.list_agents()

    {:noreply,
     assign(socket,
       agents: agents,
       total_agents: length(agents),
       active_agents: count_by_state(agents, :running)
     )}
  end

  # ── Private ─────────────────────────────────────────────────────

  defp count_by_state(agents, state) do
    Enum.count(agents, fn {_id, s} -> s == state end)
  end

  def format_number(n) when is_integer(n) do
    n
    |> Integer.to_string()
    |> String.reverse()
    |> String.graphemes()
    |> Enum.chunk_every(3)
    |> Enum.join(",")
    |> String.reverse()
  end
end
