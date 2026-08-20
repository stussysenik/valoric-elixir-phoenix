defmodule Valoric.Agents.Agent do
  @moduledoc """
  The agent GenServer — the heart of the product.

  Each agent runs as a supervised GenServer process. The agent:
  - Maintains its definition (name, provider chain, budget, tools, workflow)
  - Tracks its state (idle, running, waiting_for_tool, paused, completed)
  - Accumulates cost (dollars and tokens spent)
  - Reports telemetry events on every state transition

  ## State

  The agent state carries:
  - `def` — the immutable Valoric.Agent.Def struct
  - `state` — current lifecycle state (:idle | :running | :waiting_tool | :paused | :completed | :failed)
  - `spend` — %{dollars: float(), tokens: non_neg_integer()}
  - `context` — rolling list of messages (for memory)
  - `current_step` — the workflow step currently executing
  - `metadata` — arbitrary map for provider-specific state

  ## Supervision

  Agents are started under the tenant supervisor, which is started under
  Valoric.DynamicSupervisor. If an agent crashes, the tenant supervisor
  restarts it according to its restart strategy. If the tenant itself
  crashes, the dynamic supervisor restarts the tenant subtree.

  ## Why GenServer and not Agent:

  GenServer gives us handle_info for async events (channel messages,
  provider timeouts, tool call results) without polling. The Agent module
  wraps a simple mutable state; we need the full protocol.
  """

  use GenServer, restart: :transient

  require Logger

  alias Valoric.Agent
  alias Valoric.Provider.Request
  alias Valoric.Provider.Response
  alias Valoric.Provider.Adapter

  defstruct [
    :def,
    :state,
    :spend,
    :context,
    :current_step,
    :metadata
  ]

  @type t :: %__MODULE__{
          def: Agent.Def.t(),
          state: agent_state(),
          spend: map(),
          context: list(),
          current_step: non_neg_integer(),
          metadata: map()
        }

  @type agent_state :: :idle | :running | :waiting_tool | :paused | :completed | :failed

  # ── Client API ──────────────────────────────────────────────────

  @doc "Start an agent process linked to the tenant supervisor."
  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts) do
    agent_def = Keyword.fetch!(opts, :def)
    GenServer.start_link(__MODULE__, agent_def, opts)
  end

  @doc "Get the current state of an agent."
  @spec state(pid() | String.t()) :: agent_state()
  def state(agent) do
    GenServer.call(agent, :get_state)
  end

  @doc "Health check — returns :ok if the agent is alive and healthy."
  @spec health_check(pid() | String.t()) :: {:ok, agent_state()} | {:error, :not_alive}
  def health_check(agent) do
    case GenServer.call(agent, :health_check) do
      {:ok, state} -> {:ok, state}
      :error -> {:error, :not_alive}
    end
  end

  @doc "Pause an agent (stop processing but keep state)."
  @spec pause(pid() | String.t()) :: :ok
  def pause(agent) do
    GenServer.call(agent, :pause)
  end

  @doc "Resume a paused agent."
  @spec resume(pid() | String.t()) :: :ok
  def resume(agent) do
    GenServer.call(agent, :resume)
  end

  @doc "Get the current spend for an agent."
  @spec spend(pid() | String.t()) :: map()
  def spend(agent) do
    GenServer.call(agent, :get_spend)
  end

  @doc "Record spend for an agent (called by provider gateway)."
  @spec record_spend(pid() | String.t(), float(), non_neg_integer()) :: :ok
  def record_spend(agent, dollars, tokens) do
    GenServer.call(agent, {:record_spend, dollars, tokens})
  end

  @doc "Process a prompt through the provider chain. Returns the LLM response."
  @spec process_prompt(pid() | String.t(), String.t(), keyword()) ::
          {:ok, Valoric.Provider.Response.t()} | {:error, atom()}
  def process_prompt(agent, prompt, opts \\ []) do
    GenServer.call(agent, {:process_prompt, prompt, opts}, 30_000)
  end

  @doc "Get the agent's conversation context."
  @spec context(pid() | String.t()) :: list(map())
  def context(agent) do
    GenServer.call(agent, :get_context)
  end

  # ── Server Callbacks ────────────────────────────────────────────

  @impl true
  def init(agent_def) do
    Logger.info("Agent #{agent_def.name} (#{agent_def.id}) starting under #{agent_def.tenant_id}")

    :telemetry.execute([:valoric, :agent, :started], %{}, %{
      agent_id: agent_def.id,
      tenant_id: agent_def.tenant_id
    })

    state = %__MODULE__{
      def: agent_def,
      state: :idle,
      spend: %{dollars: 0.0, tokens: 0},
      context: [],
      current_step: 0,
      metadata: %{}
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_state, _from, state) do
    {:reply, state.state, state}
  end

  @impl true
  def handle_call(:health_check, _from, state) do
    {:reply, {:ok, state.state}, state}
  end

  @impl true
  def handle_call(:pause, _from, %{state: current} = state)
      when current in [:idle, :running, :waiting_tool] do
    new_state = %{state | state: :paused}
    :telemetry.execute([:valoric, :agent, :paused], %{}, %{agent_id: state.def.id})
    {:reply, :ok, new_state}
  end

  def handle_call(:pause, _from, state) do
    {:reply, {:error, :not_pausable}, state}
  end

  @impl true
  def handle_call(:resume, _from, %{state: :paused} = state) do
    new_state = %{state | state: :idle}
    :telemetry.execute([:valoric, :agent, :resumed], %{}, %{agent_id: state.def.id})
    {:reply, :ok, new_state}
  end

  def handle_call(:resume, _from, state) do
    {:reply, {:error, :not_paused}, state}
  end

  @impl true
  def handle_call(:get_spend, _from, state) do
    {:reply, state.spend, state}
  end

  @impl true
  def handle_call(:get_context, _from, state) do
    {:reply, state.context, state}
  end

  @impl true
  def handle_call({:record_spend, dollars, tokens}, _from, state) do
    new_spend = %{
      dollars: state.spend.dollars + dollars,
      tokens: state.spend.tokens + tokens
    }

    new_state = %{state | spend: new_spend}

    # Check budget after recording spend
    new_state =
      if Agent.Budget.exceeded?(state.def.budget, new_spend) do
        Logger.warning("Agent #{state.def.id} hit budget ceiling — pausing")
        :telemetry.execute([:valoric, :agent, :budget_hit], %{}, %{agent_id: state.def.id})
        %{new_state | state: :paused}
      else
        new_state
      end

    {:reply, :ok, new_state}
  end

  @impl true
  def handle_call({:process_prompt, prompt, opts}, _from, state) do
    # Build the request from the agent's definition + incoming prompt
    {provider, model} = List.first(state.def.provider_chain) || {:stub, "default"}

    # Append user message to context
    new_context = state.context ++ [%{role: "user", content: prompt}]

    request = Request.new(
      tenant_id: state.def.tenant_id,
      agent_id: state.def.id,
      messages: new_context,
      system_prompt: Keyword.get(opts, :system_prompt),
      max_tokens: Keyword.get(opts, :max_tokens, 4096),
      temperature: Keyword.get(opts, :temperature, 0.7)
    )

    # Send through the adapter
    adapter = Adapter.lookup(provider)

    case adapter.send_request(request, model) do
      {:ok, %Response{} = response} ->
        # Update context + spend
        updated_context = new_context ++ [%{role: "assistant", content: response.content}]

        new_spend = %{
          dollars: state.spend.dollars + response.cost_usd,
          tokens: state.spend.tokens + response.tokens_used
        }

        :telemetry.execute([:valoric, :agent, :prompt_processed], %{
          tokens: response.tokens_used,
          cost: response.cost_usd,
          latency: response.latency_ms
        }, %{
          agent_id: state.def.id,
          tenant_id: state.def.tenant_id,
          provider: provider
        })

        new_state = %{state | context: updated_context, spend: new_spend, state: :idle}
        {:reply, {:ok, response}, new_state}

      {:error, reason} ->
        Logger.warning("Agent #{state.def.id} prompt failed: #{inspect(reason)} (#{provider})")
        {:reply, {:error, reason}, %{state | state: :idle}}
    end
  end

  @impl true
  def handle_info(:check_budget, %{def: %{budget: budget}, spend: spend} = state) do
    if Agent.Budget.exceeded?(budget, spend) do
      Logger.warning("Agent #{state.def.id} hit budget ceiling — pausing")
      :telemetry.execute([:valoric, :agent, :budget_hit], %{}, %{agent_id: state.def.id})
      {:noreply, %{state | state: :paused}}
    else
      {:noreply, state}
    end
  end

  @impl true
  def terminate(reason, state) do
    Logger.info("Agent #{state.def.id} terminating: #{inspect(reason)}")

    :telemetry.execute(
      [:valoric, :agent, :terminated],
      %{
        reason: inspect(reason)
      },
      %{
        agent_id: state.def.id,
        tenant_id: state.def.tenant_id
      }
    )

    :ok
  end
end
