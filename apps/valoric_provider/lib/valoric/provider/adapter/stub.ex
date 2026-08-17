defmodule Valoric.Provider.Adapter.Stub do
  @moduledoc """
  Stub adapter — returns canned responses for testing and demos.
  No network calls, no API keys, no cost.
  """

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response

  @impl true
  def to_provider(%Request{} = request, _model) do
    %{
      messages: request.messages,
      system: request.system_prompt,
      max_tokens: request.max_tokens
    }
  end

  @impl true
  def send_request(%Request{} = request, model) do
    response = %Response{
      request_id: request.id,
      provider: :stub,
      model: model,
      content: "Stub response: received #{length(request.messages)} messages",
      tokens_used: 50,
      cost_usd: 0.0,
      finish_reason: :stop,
      latency_ms: 1
    }

    {:ok, response}
  end

  @impl true
  def send_stream(%Request{} = request, _callback) do
    send_request(request, "stub-model")
  end

  @impl true
  def healthy?, do: true

  @impl true
  def cost_per_1k(_model), do: 0.0

  @impl true
  def from_provider(raw_response) do
    {:ok, struct!(Response, Map.to_list(raw_response))}
  end
end
