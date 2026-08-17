defmodule ValoricProvider.Gateway do
  @moduledoc """
  The LLM provider gateway — a Broadway pipeline that routes requests
  across providers with automatic failover, cost tracking, and
  back-pressure.

  ## Pipeline

  ```
  Producer (request queue)
    → Router (pick provider from chain)
    → Adapter (normalize format)
    → HTTP (send to provider)
    → ResponseHandler (normalize response, track cost)
  ```

  ## Failover

  If a provider returns an error (rate limit, timeout, 5xx), the gateway
  automatically tries the next provider in the chain. The cost of failed
  attempts is not billed — you only pay for successful responses.

  ## Cost Tracking

  Every successful response records:
  - `provider` — which provider actually handled the request
  - `model` — which model was used
  - `tokens_used` — total tokens consumed
  - `cost_usd` — estimated cost in USD
  - `latency_ms` — response time
  - `tenant_id` and `agent_id` — for billing attribution

  This data is written to the SQLite events table for later aggregation.
  """

  use Broadway

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response
  alias Valoric.Provider.Adapter

  require Logger

  @default_timeout 30_000

  @impl true
  def init(opts) do
    Logger.info("Valoric Provider Gateway starting...")

    {:ok,
     %{
       config: opts,
       producer: [module: {Valoric.Provider.Producer, []}, concurrency: 4],
       processors: [
         default: [concurrency: 8, max_demand: 10]
       ],
       batchers: []
     }}
  end

  @impl true
  def handle_message(_processor_id, message, state) do
    %Broadway.Message{data: request} = message

    case route_request(request) do
      {:ok, response} ->
        :telemetry.execute([:valoric, :provider, :success], %{
          tokens: response.tokens_used,
          cost: response.cost_usd,
          latency: response.latency_ms
        }, %{
          provider: response.provider,
          model: response.model,
          tenant_id: request.tenant_id,
          agent_id: request.agent_id
        })

        Broadway.Message.new(message, request, :ok, response: response)

      {:error, reason} ->
        Logger.warning("Request #{request.id} failed: #{inspect(reason)}")

        :telemetry.execute([:valoric, :provider, :failed], %{}, %{
          reason: inspect(reason),
          tenant_id: request.tenant_id,
          agent_id: request.agent_id
        })

        Broadway.Message.failed(message, reason)
    end
  end

  # ── Private: Provider Routing ───────────────────────────────────

  defp route_request(%Request{} = request) do
    chain = request.metadata[:provider_chain] || [{:stub, "default"}]

    Enum.reduce_while(chain, {:error, :all_providers_failed}, fn {provider, model}, acc ->
      case send_to_provider(provider, model, request) do
        {:ok, response} ->
          {:halt, {:ok, response}}

        {:error, reason} ->
          Logger.warning("#{provider} failed: #{inspect(reason)}, trying next...")
          {:cont, acc}
      end
    end)
  end

  defp send_to_provider(:stub, _model, request) do
    # Stub provider — returns a canned response. For testing and demos.
    response = %Response{
      request_id: request.id,
      provider: :stub,
      model: "stub-model",
      content: "This is a stub response from the Valoric provider gateway.",
      tokens_used: 50,
      cost_usd: 0.0,
      finish_reason: :stop,
      latency_ms: 1
    }

    {:ok, response}
  end

  defp send_to_provider(provider, model, request) do
    # Real provider dispatch — adapters handle format normalization
    adapter = Adapter.for(provider)

    if adapter.healthy?() do
      start_time = System.monotonic_time(:millisecond)

      case adapter.send_request(request, model) do
        {:ok, raw_response} ->
          latency = System.monotonic_time(:millisecond) - start_time
          {:ok, Response.new(Map.merge(raw_response, %{latency_ms: latency}))}

        {:error, reason} ->
          {:error, reason}
      end
    else
      {:error, :provider_unhealthy}
    end
  end
end
