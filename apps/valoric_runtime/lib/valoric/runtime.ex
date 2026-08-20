defmodule Valoric.Runtime do
  @moduledoc """
  Public API for the Valoric runtime.

  This is the interface every other app uses to interact with agents.
  It delegates to the GenServer processes and the supervision tree.
  """

  require Logger

  alias Valoric.Agents.Agent
  alias Valoric.Agent.Def

  @doc """
  Start a new agent from a definition map.

  ## Options

  - `:def` (required) — a `Valoric.Agent.Def` struct

  ## Examples

      iex> {:ok, agent} = Valoric.Runtime.start_agent(def: my_agent_def)
      iex> Valoric.Runtime.state(agent)

  """
  @spec start_agent(keyword()) :: {:ok, pid()} | {:error, term()}
  def start_agent(def: %Def{} = def) do
    # Register under the tenant supervisor for isolation
    child_spec = %{
      id: {Agent, def.id},
      start:
        {Agent, :start_link,
         [[def: def, name: {:via, Registry, {Valoric.AgentRegistry, def.id}}]]},
      restart: :transient,
      type: :worker
    }

    supervisor = get_tenant_supervisor(def.tenant_id)

    case DynamicSupervisor.start_child(supervisor, child_spec) do
      {:ok, pid} ->
        Logger.info("Started agent #{def.id} (#{def.name})")
        {:ok, pid}

      {:ok, pid, _info} ->
        Logger.info("Started agent #{def.id} (#{def.name})")
        {:ok, pid}

      {:error, reason} ->
        Logger.error("Failed to start agent #{def.id}: #{inspect(reason)}")
        {:error, reason}
    end
  end

  def start_agent(_), do: {:error, :invalid_def}

  defp get_tenant_supervisor(tenant_id) do
    case Registry.lookup(Valoric.Tenants.Registry, {:tenant_agent_supervisor, tenant_id}) do
      [{pid, _}] when is_pid(pid) -> pid
      [] -> Valoric.DynamicSupervisor
    end
  end

  @doc """
  Start multiple agents from a list of definitions.

  Returns `{:ok, pids}` on full success, or `{:error, :invalid_def, index}`
  indicating which definition failed.
  """
  @spec start_batch(list(Def.t())) ::
          {:ok, list(pid())} | {:error, :invalid_def, non_neg_integer()}
  def start_batch(defs) when is_list(defs) do
    defs
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, [], []}, fn {defn, idx}, {:ok, pids, errors} ->
      case start_agent(def: defn) do
        {:ok, pid} -> {:cont, {:ok, [pid | pids], errors}}
        {:error, reason} -> {:halt, {:error, reason, idx}}
      end
    end)
    |> case do
      {:ok, pids, _} -> {:ok, Enum.reverse(pids)}
      {:error, reason, idx} -> {:error, reason, idx}
    end
  end

  @doc "Stop an agent gracefully."
  @spec stop_agent(pid() | String.t()) :: :ok | {:error, :not_found}
  def stop_agent(agent) when is_pid(agent) do
    DynamicSupervisor.terminate_child(Valoric.DynamicSupervisor, agent)
  end

  def stop_agent(agent_id) when is_binary(agent_id) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid, _value}] -> stop_agent(pid)
      [] -> {:error, :not_found}
    end
  end

  @doc "Get the current state of an agent."
  @spec state(pid() | String.t()) :: atom()
  def state(agent) do
    Agent.state(agent)
  end

  @doc "Health check an agent."
  @spec health_check(pid() | String.t()) :: {:ok, atom()} | {:error, term()}
  def health_check(agent) do
    Agent.health_check(agent)
  end

  @doc "List all running agents."
  @spec list_agents(keyword()) :: list({String.t(), atom()})
  def list_agents(opts \\ []) do
    state_filter = Keyword.get(opts, :state)

    DynamicSupervisor.which_children(Valoric.DynamicSupervisor)
    |> Enum.flat_map(fn {_, pid, :worker, [Agent]} when is_pid(pid) ->
      case Agent.state(pid) do
        {:error, _} ->
          []

        state ->
          if state_filter && state != state_filter, do: [], else: [{pid, state}]
      end
    end)
  end

  @doc "Record spend for an agent. Called by the provider gateway."
  @spec record_spend(pid() | String.t(), float(), non_neg_integer()) :: :ok
  def record_spend(agent, dollars, tokens) do
    Agent.record_spend(agent, dollars, tokens)
  end

  @doc "Pause an agent."
  @spec pause(pid() | String.t()) :: :ok | {:error, term()}
  def pause(agent), do: Agent.pause(agent)

  @doc "Resume a paused agent."
  @spec resume(pid() | String.t()) :: :ok | {:error, term()}
  def resume(agent), do: Agent.resume(agent)

  @doc "Get current spend for an agent."
  @spec spend(pid() | String.t()) :: map()
  def spend(agent), do: Agent.spend(agent)

  @doc "Process a prompt through an agent's provider chain."
  @spec process_prompt(pid() | String.t(), String.t(), keyword()) ::
          {:ok, Valoric.Provider.Response.t()} | {:error, atom()}
  def process_prompt(agent, prompt, opts \\ []) do
    Agent.process_prompt(agent, prompt, opts)
  end

  @doc "Get an agent's conversation context."
  @spec context(pid() | String.t()) :: list(map())
  def context(agent), do: Agent.context(agent)
end
