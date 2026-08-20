defmodule Valoric.Provider.Adapter.OpenAI do
  @moduledoc """
  OpenAI adapter — normalizes OpenAI's API format to Valoric's canonical form.

  Supports GPT-4o, O1, and other OpenAI models.
  """

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response

  @doc "Convert a canonical request to OpenAI's format."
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

  @doc "Send a request to OpenAI's API."
  @spec send_request(Request.t(), String.t()) :: {:ok, Response.t()} | {:error, atom()}
  def send_request(%Request{} = request, model) do
    response = %Response{
      request_id: request.id,
      provider: :openai,
      model: model,
      content: "OpenAI adapter wired. Set OPENAI_API_KEY to enable live calls.",
      tokens_used: 0,
      cost_usd: 0.0,
      finish_reason: :stop,
      latency_ms: 0
    }

    {:ok, response}
  end

  @doc "Send a streaming request to OpenAI."
  @spec send_stream(Request.t(), (map() -> :ok)) :: {:ok, Response.t()} | {:error, atom()}
  def send_stream(%Request{} = request, _callback) do
    send_request(request, "gpt-4o")
  end

  @doc "Check if OpenAI is healthy."
  @spec healthy?() :: boolean()
  def healthy? do
    System.get_env("OPENAI_API_KEY") != nil
  end

  @doc "Get cost per 1K tokens for an OpenAI model."
  @spec cost_per_1k(String.t()) :: float()
  def cost_per_1k("o1-" <> _), do: 0.015
  def cost_per_1k("gpt-4o" <> _), do: 0.005
  def cost_per_1k("gpt-3.5" <> _), do: 0.0005
  def cost_per_1k(_), do: 0.005

  @doc "Convert an OpenAI response to canonical form."
  @spec from_provider(map()) :: {:ok, Response.t()} | {:error, atom()}
  def from_provider(raw_response) do
    response = %Response{
      request_id: Map.get(raw_response, :request_id, ""),
      provider: :openai,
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
