defmodule Valoric.Agent.Tool do
  @moduledoc """
  A tool definition — something an agent can invoke.

  Tools are identified by name, have a description for the LLM, and an invocation
  strategy (sandboxed process, in-process function, or external HTTP call).
  """

  use TypedStruct

  typedstruct do
    field(:name, String.t(), enforce: true)
    field(:description, String.t(), default: "")
    field(:parameters, map(), default: %{})
    field(:timeout_ms, non_neg_integer(), default: 30_000)
    field(:invocation, :sandboxed | :in_process | :http, default: :sandboxed)
    field(:endpoint, String.t(), default: nil)
  end

  @type t :: %__MODULE__{}

  @doc "Create a new tool definition."
  @spec new(keyword()) :: t()
  def new(fields) do
    struct!(__MODULE__, fields)
  end
end
