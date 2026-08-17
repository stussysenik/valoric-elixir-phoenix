defmodule ValoricWeb.AgentController do
  @moduledoc "REST API for agent management."

  use ValoricWeb, :controller

  alias Valoric.Runtime
  alias Valoric.Agent.Def

  def index(conn, %{"tenant_id" => tenant_id}) do
    agents = Runtime.list_agents()
    json(conn, %{tenant_id: tenant_id, agents: agents})
  end

  def show(conn, %{"id" => agent_id}) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid}] ->
        json(conn, %{
          id: agent_id,
          state: Runtime.state(pid),
          spend: Runtime.spend(pid)
        })

      [] ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "agent not found"})
    end
  end

  def create(conn, %{"tenant_id" => tenant_id, agent_params: params}) do
    {:ok, agent_def} =
      Def.new(
        Keyword.merge(Map.to_list(params), tenant_id: tenant_id)
      )

    case Runtime.start_agent(def: agent_def) do
      {:ok, pid} ->
        conn
        |> put_status(:created)
        |> json(%{id: agent_def.id, name: agent_def.name, pid: inspect(pid)})

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: inspect(reason)})
    end
  end

  def invoke(conn, %{"id" => agent_id}) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid}] ->
        {:ok, agent_def} = Def.new(tenant_id: "invoke", name: "invoke")
        Runtime.start_agent(def: agent_def)
        json(conn, %{status: "invoked", agent_id: agent_id})

      [] ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "agent not found"})
    end
  end

  def delete(conn, %{"id" => agent_id}) do
    case Runtime.stop_agent(agent_id) do
      :ok -> send_resp(conn, :no_content, "")
      {:error, :not_found} -> send_resp(conn, :not_found, "")
    end
  end

  def costs(conn, %{"id" => agent_id}) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid}] ->
        json(conn, %{agent_id: agent_id, spend: Runtime.spend(pid)})

      [] ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "agent not found"})
    end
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
