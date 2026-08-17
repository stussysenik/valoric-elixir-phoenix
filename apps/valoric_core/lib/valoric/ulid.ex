defmodule Valoric.ULID do
  @moduledoc """
  ULID generation wrapper.

  ULIDs are 26-character, lexicographically sortable, unique identifiers.
  They encode a timestamp in the first 10 characters, making them naturally
  ordered by creation time without a sequence counter.

  We use the `ulid` library for generation but wrap it here so that
  the encoding is consistent and the dependency is isolated.
  """

  @doc "Generate a new ULID string."
  @spec generate() :: String.t()
  def generate do
    ULID.generate()
  end

  @doc "Generate a ULID from a specific timestamp (for replay/testing)."
  @spec generate(DateTime.t()) :: String.t()
  def generate(%DateTime{} = datetime) do
    ULID.generate(datetime)
  end

  @doc "Extract the timestamp from a ULID."
  @spec timestamp(String.t()) :: {:ok, DateTime.t()} | {:error, :invalid}
  timestamp(ulid) when is_binary(ulid) and byte_size(ulid) == 26 do
    try do
      ts = ULID.timestamp(ulid)
      {:ok, ts}
    rescue
      _ -> {:error, :invalid}
    end
  end

  timestamp(_), do: {:error, :invalid}
end
