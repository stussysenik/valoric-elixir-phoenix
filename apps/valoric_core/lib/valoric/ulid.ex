defmodule Valoric.ULID do
  @moduledoc """
  ULID generation wrapper.

  ULIDs are 26-character, lexicographically sortable, unique identifiers.
  They encode a timestamp in the first 10 characters, making them naturally
  ordered by creation time without a sequence counter.

  We use the `ulid` library for generation but wrap it here so that
  the encoding is consistent and the dependency is isolated.
  """

  @crockford_alphabet "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

  @char_indexes @crockford_alphabet
                |> String.graphemes()
                |> Enum.with_index()
                |> Map.new()

  @doc "Generate a new ULID string."
  @spec generate() :: String.t()
  def generate do
    Ulid.generate()
  end

  @doc "Generate a ULID from a specific timestamp (for replay/testing)."
  @spec generate(DateTime.t()) :: String.t()
  def generate(%DateTime{} = datetime) do
    ms = DateTime.to_unix(datetime, :millisecond)
    Ulid.generate(ms)
  end

  @doc "Extract the timestamp from a ULID."
  @spec timestamp(String.t()) :: {:ok, DateTime.t()} | {:error, :invalid}
  def timestamp(ulid) when is_binary(ulid) and byte_size(ulid) == 26 do
    # First 10 chars encode a 48-bit timestamp in Crockford base32
    <<time_part::binary-size(10), _rest::binary>> = ulid

    ms =
      time_part
      |> String.upcase()
      |> String.graphemes()
      |> Enum.reduce(0, fn char, acc ->
        idx = Map.get(@char_indexes, char, 0)
        acc * 32 + idx
      end)

    {:ok, DateTime.from_unix!(ms, :millisecond)}
  rescue
    _ -> {:error, :invalid}
  end

  def timestamp(_), do: {:error, :invalid}
end
