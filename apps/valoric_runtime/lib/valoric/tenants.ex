defmodule Valoric.Tenants do
  @moduledoc """
  The tenant boundary — multi-tenancy for Valoric B2B.

  Each tenant is an isolation boundary:
  - Process isolation: separate supervisor subtree
  - Resource isolation: per-tenant quotas (agents, tokens, dollars)
  - Observability isolation: costs attributed by tenant_id

  The tenant_id is the ULID that identifies a tenant across the cluster.
  """

  require Logger

  @doc "Create a new tenant and return its ID."
  @spec create_tenant(String.t(), keyword()) :: {:ok, String.t()} | {:error, atom()}
  def create_tenant(name, _opts \\ []) when is_binary(name) do
    tenant_id = Valoric.ULID.generate()

    child_spec = %{
      id: {Valoric.Tenants.TenantSupervisor, tenant_id},
      start:
        {Valoric.Tenants.TenantSupervisor, :start_link, [[tenant_id: tenant_id, name: name]]},
      restart: :transient,
      type: :supervisor
    }

    case DynamicSupervisor.start_child(Valoric.DynamicSupervisor, child_spec) do
      {:ok, _pid} ->
        Logger.info("Created tenant #{tenant_id} (#{name})")
        :telemetry.execute([:valoric, :tenant, :created], %{}, %{tenant_id: tenant_id})
        {:ok, tenant_id}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc "List all active tenant IDs."
  @spec list_tenants() :: list(String.t())
  def list_tenants do
    Registry.select(Valoric.Tenants.Registry, [
      {{:tenant_supervisor, :"$1"}, [], [:"$1"]}
    ])
    |> List.flatten()
    |> Enum.uniq()
  end
end
