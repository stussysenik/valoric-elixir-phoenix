defmodule Valoric.Provider.Adapter do
  @moduledoc """
  Provider adapter — normalizes provider-specific request/response formats
  into Valoric's canonical form.

  Each provider is a row in the `for/1` dispatch, not a special case.
  Adding a provider means adding one function clause and one adapter module.
  """

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response

  @doc "Get the adapter module for a given provider."
  @spec for(atom()) :: module()
  def for(:stub), do: Valoric.Provider.Adapter.Stub
  def for(:anthropic), do: Valoric.Provider.Adapter.Anthropic
  def for(:openai), do: Valoric.Provider.Adapter.OpenAI
  def for(:gemini), do: Valoric.Provider.Adapter.Gemini
  def for(_), do: Valoric.Provider.Adapter.Stub

  @doc "Convert a canonical request to a provider-specific format."
  @spec to_provider(atom(), Request.t(), String.t()) :: map()
  def to_provider(provider, request, model) do
    adapter = for(provider)
    adapter.to_provider(request, model)
  end

  @doc "Convert a provider response to canonical form."
  @spec from_provider(atom(), map()) :: {:ok, Response.t()} | {:error, atom()}
  def from_provider(provider, raw_response) do
    adapter = for(provider)
    adapter.from_provider(raw_response)
  end
end
