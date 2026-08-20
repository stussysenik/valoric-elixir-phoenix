defmodule Valoric.Provider.Adapter.Cerebras do
  @moduledoc """
  Cerebras adapter — normalizes Cerebras' OpenAI-compatible API to Valoric's canonical form.

  Cerebras offers ultra-fast inference on their Wafer-Scale Engine hardware.
  API is OpenAI-compatible (same request/response format), so we reuse the
  OpenAI adapter's normalization with Cerebras' endpoint and pricing.

  API Docs: https://inference-docs.cerebras.ai/
  """

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response

  require Logger

  @cerebras_endpoint "https://api.cerebras.ai/v1/chat/completions"

  @doc "Convert a canonical request to Cerebras' OpenAI-compatible format."
  @spec to_provider(Request.t(), String.t()) :: map()
  def to_provider(%Request{} = request, model) do
    messages =
      case request.system_prompt do
        nil -> request.messages
        sys -> [%{role: "system", content: sys} | request.messages]
      end

    %{
      model: model,
      max_tokens: request.max_tokens,
      temperature: request.temperature,
      messages: messages,
      tools: request.tools
    }
  end

  @doc "Send a request to Cerebras' API."
  @spec send_request(Request.t(), String.t()) :: {:ok, Response.t()} | {:error, atom()}
  def send_request(%Request{} = request, model) do
    api_key = System.get_env("CEREBRAS_API_KEY")

    if is_nil(api_key) do
      {:error, :missing_api_key}
    else
      body = Jason.encode!(to_provider(request, model))

      headers = [
        {"Content-Type", "application/json"},
        {"Authorization", "Bearer #{api_key}"}
      ]

      start_time = System.monotonic_time(:millisecond)

      case Req.post(@cerebras_endpoint, body: body, headers: headers, receive_timeout: 30_000) do
        {:ok, %Req.Response{status: 200, body: response_body}} ->
          latency = System.monotonic_time(:millisecond) - start_time
          parse_response(request, model, response_body, latency)

        {:ok, %Req.Response{status: status, body: response_body}} ->
          Logger.warning("Cerebras API error: #{status} - #{response_body}")
          {:error, :api_error}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  @doc "Send a streaming request to Cerebras."
  @spec send_stream(Request.t(), (map() -> :ok)) :: {:ok, Response.t()} | {:error, atom()}
  def send_stream(%Request{} = request, _callback) do
    send_request(request, "llama3.1-8b")
  end

  @doc "Check if Cerebras is healthy."
  @spec healthy?() :: boolean()
  def healthy? do
    System.get_env("CEREBRAS_API_KEY") != nil
  end

  @doc "Get cost per 1K tokens for a Cerebras model."
  @spec cost_per_1k(String.t()) :: float()
  # Cerebras pricing: https://inference-docs.cerebras.ai/introduction
  # Very competitive — often 10x cheaper than OpenAI
  def cost_per_1k("llama3.1-8b" <> _), do: 0.0001
  def cost_per_1k("llama3.1-70b" <> _), do: 0.0006
  def cost_per_1k("llama3.3-70b" <> _), do: 0.0006
  def cost_per_1k(_), do: 0.0001

  @doc "Convert a Cerebras response to canonical form."
  @spec from_provider(map()) :: {:ok, Response.t()} | {:error, atom()}
  def from_provider(raw_response) do
    response = %Response{
      request_id: Map.get(raw_response, :request_id, ""),
      provider: :cerebras,
      model: Map.get(raw_response, :model, "unknown"),
      content: Map.get(raw_response, :content, ""),
      tool_calls: Map.get(raw_response, :tool_calls, []),
      tokens_used: Map.get(raw_response, :tokens_used, 0),
      cost_usd: Map.get(raw_response, :cost_usd, 0.0),
      finish_reason: Map.get(raw_response, :finish_reason, :stop),
      latency_ms: Map.get(raw_response, :latency_ms, 0)
    }

    {:ok, response}
  end

  # ── Private ─────────────────────────────────────────────────────

  defp parse_response(request, model, response_body, latency) do
    case Jason.decode(response_body) do
      {:ok, %{"choices" => choices} = decoded} ->
        content =
          case choices do
            [%{"message" => %{"content" => c}} | _] -> c
            _ -> ""
          end

        usage = decoded["usage"] || %{}
        prompt_tokens = Map.get(usage, "prompt_tokens", 0)
        completion_tokens = Map.get(usage, "completion_tokens", 0)
        total_tokens = Map.get(usage, "total_tokens", prompt_tokens + completion_tokens)

        response = %Response{
          request_id: request.id,
          provider: :cerebras,
          model: model,
          content: content,
          tokens_used: total_tokens,
          cost_usd: estimate_cost(model, total_tokens),
          finish_reason: :stop,
          latency_ms: latency
        }

        {:ok, response}

      {:ok, %{"error" => error}} ->
        {:error, {:api_error, error}}

      {:error, _} ->
        {:error, :invalid_json}
    end
  end

  defp estimate_cost(model, tokens) do
    rate = cost_per_1k(model)
    tokens * rate / 1000
  end
end
