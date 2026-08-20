defmodule Valoric.Provider.Adapter do
  @moduledoc """
  Provider adapter — normalizes provider-specific request/response formats
  into Valoric's canonical form.

  Each provider is a row in the `lookup/1` dispatch, not a special case.
  Adding a provider means adding one function clause and one adapter module.
  """

  alias Valoric.Provider.Request
  alias Valoric.Provider.Response

  @doc "Get the adapter module for a given provider."
  @spec lookup(atom()) :: module()
  def lookup(:stub), do: Valoric.Provider.Adapter.Stub
  def lookup(:anthropic), do: Valoric.Provider.Adapter.Anthropic
  def lookup(:openai), do: Valoric.Provider.Adapter.OpenAI
  def lookup(:gemini), do: Valoric.Provider.Adapter.Gemini
  def lookup(:cerebras), do: Valoric.Provider.Adapter.Cerebras
  def lookup(_), do: Valoric.Provider.Adapter.Stub

  @doc "Convert a canonical request to a provider-specific format."
  @spec to_provider(atom(), Request.t(), String.t()) :: map()
  def to_provider(provider, request, model) do
    adapter = lookup(provider)
    adapter.to_provider(request, model)
  end

  @doc "Convert a provider response to canonical form."
  @spec from_provider(atom(), map()) :: {:ok, Response.t()} | {:error, atom()}
  def from_provider(provider, raw_response) do
    adapter = lookup(provider)
    adapter.from_provider(raw_response)
  end
end
