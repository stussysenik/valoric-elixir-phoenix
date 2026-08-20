defmodule Valoric.Provider.Adapter.Anthropic do
  @moduledoc """
  Anthropic Claude adapter — normalizes Anthropic's API format to Valoric's canonical form.

  Supports Claude 3.5 Sonnet, Claude 4 Opus, and other Anthropic models.
  """

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response

  @doc "Convert a canonical request to Anthropic's format."
  @spec to_provider(Request.t(), String.t()) :: map()
  def to_provider(%Request{} = request, model) do
    %{
      model: model,
      max_tokens: request.max_tokens,
      system: request.system_prompt,
      messages: request.messages,
      tools: request.tools
    }
  end

  @doc "Send a request to Anthropic's API."
  @spec send_request(Request.t(), String.t()) :: {:ok, Response.t()} | {:error, atom()}
  def send_request(%Request{} = request, model) do
    # In production, this would use Req to POST to api.anthropic.com
    # For now, return a stub indicating the adapter is wired
    response = %Response{
      request_id: request.id,
      provider: :anthropic,
      model: model,
      content: "Anthropic adapter wired. Set ANTHROPIC_API_KEY to enable live calls.",
      tokens_used: 0,
      cost_usd: 0.0,
      finish_reason: :stop,
      latency_ms: 0
    }

    {:ok, response}
  end

  @doc "Send a streaming request to Anthropic."
  @spec send_stream(Request.t(), (map() -> :ok)) :: {:ok, Response.t()} | {:error, atom()}
  def send_stream(%Request{} = request, _callback) do
    send_request(request, "claude-sonnet-4-20250514")
  end

  @doc "Check if Anthropic is healthy."
  @spec healthy?() :: boolean()
  def healthy? do
    System.get_env("ANTHROPIC_API_KEY") != nil
  end

  @doc "Get cost per 1K tokens for an Anthropic model."
  @spec cost_per_1k(String.t()) :: float()
  def cost_per_1k("claude-opus-4-" <> _), do: 0.015
  def cost_per_1k("claude-sonnet-4-" <> _), do: 0.003
  def cost_per_1k("claude-haiku-" <> _), do: 0.00025
  def cost_per_1k(_), do: 0.003

  @doc "Convert an Anthropic response to canonical form."
  @spec from_provider(map()) :: {:ok, Response.t()} | {:error, atom()}
  def from_provider(raw_response) do
    response = %Response{
      request_id: Map.get(raw_response, :request_id, ""),
      provider: :anthropic,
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
end
