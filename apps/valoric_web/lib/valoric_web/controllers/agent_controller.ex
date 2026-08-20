defmodule ValoricWeb.AgentController do
  @moduledoc "REST API for agent management."

  use ValoricWeb, :controller

  alias Valoric.Runtime
  alias Valoric.Agent.Def

  def index(conn, %{"id" => tenant_id}) do
    agents = Runtime.list_agents()
    json(conn, %{tenant_id: tenant_id, agents: agents})
  end

  def show(conn, %{"id" => agent_id}) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid, _value}] ->
        json(conn, %{
          id: agent_id,
          state: Runtime.state(pid),
          spend: Runtime.spend(pid),
          context: Runtime.context(pid)
        })

      [] ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "agent not found"})
    end
  end

  def create(conn, %{"id" => tenant_id} = params) do
    agent_params = Map.get(params, "agent_params", %{})

    provider_chain = parse_provider_chain(agent_params["provider_chain"])

    budget_dollars = String.to_float(agent_params["budget_dollars"] || "1.0")
    budget_tokens = String.to_integer(agent_params["budget_tokens"] || "100000")

    name = agent_params["name"] || "agent-#{String.slice(Valoric.ULID.generate(), 0, 8)}"

    {:ok, agent_def} =
      Def.new(
        tenant_id: tenant_id,
        name: name,
        provider_chain: provider_chain,
        budget: Valoric.Agent.Budget.daily(budget_dollars, budget_tokens)
      )

    case Runtime.start_agent(def: agent_def) do
      {:ok, _pid} ->
        conn
        |> put_status(:created)
        |> json(%{
          id: agent_def.id,
          name: agent_def.name,
          provider_chain: Enum.map(provider_chain, fn {p, m} -> [to_string(p), m] end),
          budget: %{dollars: budget_dollars, tokens: budget_tokens, per: :day}
        })

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: inspect(reason)})
    end
  end

  def invoke(conn, %{"id" => agent_id, "prompt" => prompt} = _params) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid, _value}] ->
        case Runtime.process_prompt(pid, prompt, system_prompt: "You are a helpful AI assistant. Be concise and useful.") do
          {:ok, response} ->
            json(conn, %{
              agent_id: agent_id,
              response: response.content,
              provider: to_string(response.provider),
              model: response.model,
              tokens_used: response.tokens_used,
              cost_usd: Float.round(response.cost_usd, 6),
              latency_ms: response.latency_ms
            })

          {:error, reason} ->
            conn
            |> put_status(:unprocessable_entity)
            |> json(%{agent_id: agent_id, error: inspect(reason)})
        end

      [] ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "agent not found"})
    end
  end

  def invoke(conn, %{"id" => agent_id}) do
    # No prompt provided
    conn
    |> put_status(:bad_request)
    |> json(%{error: "missing 'prompt' field", agent_id: agent_id})
  end

  def delete(conn, %{"id" => agent_id}) do
    case Runtime.stop_agent(agent_id) do
      :ok -> send_resp(conn, :no_content, "")
      {:error, :not_found} -> send_resp(conn, :not_found, "")
    end
  end

  def costs(conn, %{"id" => agent_id}) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid, _value}] ->
        json(conn, %{agent_id: agent_id, spend: Runtime.spend(pid)})

      [] ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "agent not found"})
    end
  end

  # ── Private ─────────────────────────────────────────────────────

  defp parse_provider_chain(nil), do: [{:cerebras, "llama3.1-8b"}]

  defp parse_provider_chain(chain) when is_list(chain) do
    Enum.flat_map(chain, fn
      [provider, model] -> [{String.to_atom(provider), model}]
      {provider, model} -> [{provider, model}]
      _ -> []
    end)
  end
end

defmodule ValoricWeb.TenantController do
  @moduledoc "REST API for tenant management."

  use ValoricWeb, :controller

  def create(conn, %{"tenant_params" => params}) do
    tenant_id = Valoric.ULID.generate()

    conn
    |> put_status(:created)
    |> json(%{id: tenant_id, name: params["name"] || "untitled"})
  end

  def show(conn, %{"id" => tenant_id}) do
    json(conn, %{id: tenant_id, status: "active"})
  end

  def costs(conn, %{"id" => tenant_id}) do
    json(conn, %{tenant_id: tenant_id, total_spend: %{dollars: 0.0, tokens: 0}})
  end
end
