defmodule Valoric.Tenants.TenantSupervisor do
  @moduledoc """
  Per-tenant supervisor — isolates one tenant's agents from another's.

  Each tenant gets its own supervisor subtree under Valoric.DynamicSupervisor.
  If Tenant A's supervisor crashes, Tenant B's agents are unaffected because
  they're in a different subtree. This is process-level isolation.

  ## Supervision tree

  ```
  Valoric.DynamicSupervisor (:one_for_one)
  └── Valoric.Tenants.TenantSupervisor (per-tenant, :one_for_one)
      ├── Valoric.Agents.Agent_001 (GenServer)
      ├── Valoric.Agents.Agent_002 (GenServer)
      └── Valoric.Agents.Agent_003 (GenServer)
  ```
  """

  use Supervisor, restart: :transient

  def start_link(opts) do
    tenant_id = Keyword.fetch!(opts, :tenant_id)
    Supervisor.start_link(__MODULE__, opts, name: via_tuple(tenant_id))
  end

  defp via_tuple(tenant_id) do
    {:via, Registry, {Valoric.Tenants.Registry, {:tenant_supervisor, tenant_id}}}
  end

  @impl true
  def init(opts) do
    tenant_id = Keyword.fetch!(opts, :tenant_id)

    children = [
      # Per-tenant agent dynamic supervisor
      {DynamicSupervisor, strategy: :one_for_one, name: tenant_agent_supervisor(tenant_id)}
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end

  defp tenant_agent_supervisor(tenant_id) do
    {:via, Registry, {Valoric.Tenants.Registry, {:tenant_agent_supervisor, tenant_id}}}
  end
end
