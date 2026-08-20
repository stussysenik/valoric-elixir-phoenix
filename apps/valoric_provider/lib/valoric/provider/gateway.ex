defmodule Valoric.Provider.Gateway do
  @moduledoc """
  The LLM provider gateway — a Broadway pipeline that routes requests
  across providers with automatic failover, cost tracking, and
  back-pressure.

  ## Pipeline

  ```
  Producer (request queue)
    → Processors (route → adapter → HTTP → response)
  ```

  ## Failover

  If a provider returns an error (rate limit, timeout, 5xx), the gateway
  automatically tries the next provider in the chain. The cost of failed
  attempts is not billed — you only pay for successful responses.
  """

  use Broadway

  alias Valoric.Provider.Request
  alias Valoric.Provider.Adapter

  require Logger

  @doc "Start the Gateway pipeline."
  def start_link(_opts) do
    Broadway.start_link(__MODULE__,
      name: __MODULE__,
      producer: [
        module: {Valoric.Provider.Producer, []},
        concurrency: 4
      ],
      processors: [
        default: [concurrency: 8, max_demand: 10]
      ],
      batchers: []
    )
  end

  def init(opts) do
    Logger.info("Valoric Provider Gateway starting...")
    {:ok, opts}
  end

  @impl true
  def handle_message(_processor_id, message, _state) do
    %Broadway.Message{data: request} = message

    case route_request(request) do
      {:ok, response} ->
        :telemetry.execute(
          [:valoric, :provider, :success],
          %{
            tokens: response.tokens_used,
            cost: response.cost_usd,
            latency: response.latency_ms
          },
          %{
            provider: response.provider,
            model: response.model,
            tenant_id: request.tenant_id,
            agent_id: request.agent_id
          }
        )

        %{message | data: request, status: :ok, response: response}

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

    Enum.reduce_while(chain, {:error, :all_providers_failed}, fn {provider, model}, _acc ->
      case send_to_provider(provider, model, request) do
        {:ok, response} ->
          {:halt, {:ok, response}}

        {:error, reason} ->
          Logger.warning("#{provider} failed: #{inspect(reason)}, trying next...")
          {:cont, {:error, reason}}
      end
    end)
  end

  @spec send_to_provider(atom(), String.t(), Request.t()) ::
          {:ok, Response.t()} | {:error, atom()}
  defp send_to_provider(provider, model, request) do
    adapter = Adapter.lookup(provider)
    start_time = System.monotonic_time(:millisecond)

    result =
      if adapter.healthy?() do
        adapter.send_request(request, model)
      else
        {:error, :provider_unhealthy}
      end

    latency = System.monotonic_time(:millisecond) - start_time
    add_latency(result, latency)
  end

  defp add_latency({:ok, response}, latency), do: {:ok, %{response | latency_ms: latency}}
  defp add_latency({:error, reason}, _latency), do: {:error, reason}
end
