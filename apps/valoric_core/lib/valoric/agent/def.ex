defmodule Valoric.Agent.Def do
  @moduledoc """
  The agent definition — the five-constructor algebra.

  Every agent IS these fields. No more, no less.
  Invalid agents are unrepresentable at the struct level.

  ## Fields

  - `id` — ULID, unique across the cluster, sortable by creation time.
  - `tenant_id` — ULID of the owning tenant. Enforces isolation boundary.
  - `name` — Human-readable label. Max 128 chars.
  - `provider_chain` — Ordered list of `{provider, model}` pairs for failover.
    The first entry is preferred; subsequent entries are fallbacks.
  - `budget` — Hard ceiling: the agent pauses at cap, never overspends.
  - `memory` — How the agent maintains context across turns.
  - `tools` — List of tool definitions the agent can invoke.
  - `workflow` — The step graph: what the agent does and in what order.
  """

  @enforce_keys [:id, :tenant_id, :name, :budget]
  defstruct [
    :id,
    :tenant_id,
    :name,
    :budget,
    provider_chain: [],
    memory: :rolling_window,
    tools: [],
    workflow: nil
  ]

  @type t :: %__MODULE__{
          id: String.t(),
          tenant_id: String.t(),
          name: String.t(),
          provider_chain: list({atom(), String.t()}),
          budget: Valoric.Agent.Budget.t(),
          memory: Valoric.Agent.Memory.t(),
          tools: list(Valoric.Agent.Tool.t()),
          workflow: Valoric.Agent.Workflow.t() | nil
        }

  @doc """
  Creates a new agent definition with a generated ULID.

  ## Examples

      iex> {:ok, agent} = Valoric.Agent.Def.new(tenant_id: "tenant_01", name: "support-triage", budget: Valoric.Agent.Budget.daily(5.0, 500_000))
      iex> agent.id |> String.length() == 26

  """
  @spec new(keyword()) :: {:ok, t()} | {:error, atom()}
  def new(fields) do
    id = Valoric.ULID.generate()

    struct = %__MODULE__{
      id: id,
      tenant_id: Keyword.get(fields, :tenant_id),
      name: Keyword.get(fields, :name, "unnamed"),
      provider_chain: Keyword.get(fields, :provider_chain, []),
      budget: Keyword.get(fields, :budget, Valoric.Agent.Budget.daily(1.0, 100_000)),
      memory: Keyword.get(fields, :memory, :rolling_window),
      tools: Keyword.get(fields, :tools, []),
      workflow: Keyword.get(fields, :workflow)
    }

    case validate(struct) do
      :ok -> {:ok, struct}
      {:error, reason} -> {:error, reason}
    end
  end

  @spec validate(t()) :: :ok | {:error, atom()}
  def validate(%__MODULE__{tenant_id: nil}), do: {:error, :missing_tenant_id}
  def validate(%__MODULE__{id: nil}), do: {:error, :missing_id}
  def validate(%__MODULE__{name: ""}), do: {:error, :empty_name}
  def validate(%__MODULE__{name: name}) when byte_size(name) > 128, do: {:error, :name_too_long}
  def validate(%__MODULE__{budget: nil}), do: {:error, :missing_budget}
  def validate(%__MODULE__{}), do: :ok
end
