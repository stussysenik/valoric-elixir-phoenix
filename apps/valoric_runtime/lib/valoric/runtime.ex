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
      start: {Agent, :start_link, [[def: def, name: {:via, Registry, {Valoric.AgentRegistry, def.id}}]]},
      restart: :transmanent,
      type: :worker
    }

    case DynamicSupervisor.start_child(Valoric.DynamicSupervisor, child_spec) do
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

  @doc "Stop an agent gracefully."
  @spec stop_agent(pid() | String.t()) :: :ok | {:error, :not_found}
  def stop_agent(agent) when is_pid(agent) do
    DynamicSupervisor.terminate_child(Valoric.DynamicSupervisor, agent)
  end

  def stop_agent(agent_id) when is_binary(agent_id) do
    case Registry.lookup(Valoric.AgentRegistry, agent_id) do
      [{pid}] -> stop_agent(pid)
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
  @spec list_agents() :: list({String.t(), pid(), atom()})
  def list_agents do
    DynamicSupervisor.which_children(Valoric.DynamicSupervisor)
    |> Enum.flat_map(fn {_, pid, :worker, [Agent]} when is_pid(pid) ->
      case Agent.state(pid) do
        {:error, _} -> []
        state -> [{pid, state}]
      end
    end)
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
end
