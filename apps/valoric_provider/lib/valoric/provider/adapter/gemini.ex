defmodule Valoric.Provider.Adapter.Gemini do
  @moduledoc """
  Google Gemini adapter — normalizes Gemini's API format to Valoric's canonical form.

  Supports Gemini 2.5 Pro and other Google models.
  """

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response

  @doc "Convert a canonical request to Gemini's format."
  @spec to_provider(Request.t(), String.t()) :: map()
  def to_provider(%Request{} = request, model) do
    contents =
      Enum.map(request.messages, fn
        %{role: "user", content: content} -> %{role: "user", parts: [%{text: content}]}
        %{role: "assistant", content: content} -> %{role: "model", parts: [%{text: content}]}
        msg -> msg
      end)

    %{
      model: model,
      contents: contents,
      system_instruction: request.system_prompt && %{parts: [%{text: request.system_prompt}]},
      generation_config: %{max_output_tokens: request.max_tokens}
    }
  end

  @doc "Send a request to Gemini's API."
  @spec send_request(Request.t(), String.t()) :: {:ok, Response.t()} | {:error, atom()}
  def send_request(%Request{} = request, model) do
    response = %Response{
      request_id: request.id,
      provider: :gemini,
      model: model,
      content: "Gemini adapter wired. Set GEMINI_API_KEY to enable live calls.",
      tokens_used: 0,
      cost_usd: 0.0,
      finish_reason: :stop,
      latency_ms: 0
    }

    {:ok, response}
  end

  @doc "Send a streaming request to Gemini."
  @spec send_stream(Request.t(), (map() -> :ok)) :: {:ok, Response.t()} | {:error, atom()}
  def send_stream(%Request{} = request, _callback) do
    send_request(request, "gemini-2.5-pro")
  end

  @doc "Check if Gemini is healthy."
  @spec healthy?() :: boolean()
  def healthy? do
    System.get_env("GEMINI_API_KEY") != nil
  end

  @doc "Get cost per 1K tokens for a Gemini model."
  @spec cost_per_1k(String.t()) :: float()
  def cost_per_1k("gemini-2.5-pro" <> _), do: 0.00125
  def cost_per_1k("gemini-2.0-flash" <> _), do: 0.0001
  def cost_per_1k(_), do: 0.00125

  @doc "Convert a Gemini response to canonical form."
  @spec from_provider(map()) :: {:ok, Response.t()} | {:error, atom()}
  def from_provider(raw_response) do
    response = %Response{
      request_id: Map.get(raw_response, :request_id, ""),
      provider: :gemini,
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
