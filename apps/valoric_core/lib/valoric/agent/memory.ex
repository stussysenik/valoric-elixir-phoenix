defmodule Valoric.Agent.Memory do
  @moduledoc """
  Memory strategies for agents.

  - `:rolling_window` — keep the last N tokens of context.
  - `:summarizing` — periodically summarize older context to save tokens.
  - `:external` — context managed by an external store (vector DB).
  """

  @type t :: :rolling_window | :summarizing | :external

  @doc "Default memory strategy."
  @spec default() :: t()
  def default, do: :rolling_window

  @doc "Check if a memory strategy is valid."
  @spec valid?(t() | any()) :: boolean()
  def valid?(:rolling_window), do: true
  def valid?(:summarizing), do: true
  def valid?(:external), do: true
  def valid?(_), do: false
end
