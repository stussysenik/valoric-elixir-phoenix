defmodule Valoric.Agent.Budget do
  @moduledoc """
  Hard spending ceiling for an agent.

  The agent pauses when it hits the budget — it does NOT overspend.
  The budget resets on the period boundary (:hour, :day, :run).

  ## Examples

      iex> budget = Valoric.Agent.Budget.daily(5.0, 500_000)
      iex> budget.dollars
      5.0
      iex> budget.per
      :day

  """

  use TypedStruct

  typedstruct do
    field(:dollars, float(), enforce: true)
    field(:tokens, non_neg_integer(), enforce: true)
    field(:per, :day | :hour | :run, default: :day)
  end

  @type t :: %__MODULE__{}

  @doc "Create a daily budget with the given dollar and token limits."
  @spec daily(float(), non_neg_integer()) :: t()
  def daily(dollars, tokens) when is_float(dollars) and is_integer(tokens) do
    %__MODULE__{dollars: dollars, tokens: tokens, per: :day}
  end

  @doc "Create an hourly budget."
  @spec hourly(float(), non_neg_integer()) :: t()
  def hourly(dollars, tokens) when is_float(dollars) and is_integer(tokens) do
    %__MODULE__{dollars: dollars, tokens: tokens, per: :hour}
  end

  @doc "Create a single-run budget."
  @spec once(float(), non_neg_integer()) :: t()
  def once(dollars, tokens) when is_float(dollars) and is_integer(tokens) do
    %__MODULE__{dollars: dollars, tokens: tokens, per: :run}
  end

  @doc "Check if the budget is exceeded given current spend."
  @spec exceeded?(t(), current_spend :: map()) :: boolean()
  def exceeded?(%__MODULE__{dollars: cap_d, tokens: cap_t}, %{dollars: spent_d, tokens: spent_t}) do
    spent_d >= cap_d or spent_t >= cap_t
  end

  def exceeded?(_budget, _spend), do: false
end
