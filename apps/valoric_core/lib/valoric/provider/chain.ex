defmodule Valoric.Provider.Chain do
  @moduledoc """
  A provider failover chain — ordered list of {provider, model} pairs.

  The first entry is the preferred provider. If it rate-limits or errors,
  the next entry is tried, and so on. Format differences between providers
  are normalized by adapters.

  ## Examples

      iex> chain = Valoric.Provider.Chain.new([{:anthropic, "claude-sonnet-4-20250514"}, {:openai, "gpt-4o"}])
      iex> length(chain) == 2

  """

  @type provider :: :anthropic | :openai | :gemini | :cerebras | :bedrock | :azure | :local
  @type model_id :: String.t()
  @type entry :: {provider(), model_id()}
  @type t :: list(entry())

  @doc "Create a provider chain from a list of {provider, model} tuples."
  @spec new(list(entry())) :: t()
  def new(entries) when is_list(entries) do
    entries
    |> Enum.reject(fn
      {_, nil} -> true
      _ -> false
    end)
  end

  @doc "Get the primary (first) provider in the chain."
  @spec primary(t()) :: entry() | nil
  def primary([]), do: nil
  def primary([primary | _]), do: primary

  @doc "Get the fallback chain (everything after the first)."
  @spec fallbacks(t()) :: t()
  def fallbacks([]), do: []
  def fallbacks([_ | rest]), do: rest

  @doc "Check if the chain is non-empty."
  @spec valid?(t()) :: boolean()
  def valid?(chain) when is_list(chain), do: length(chain) > 0
  def valid?(_), do: false
end
