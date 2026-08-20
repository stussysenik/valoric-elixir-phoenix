defmodule Valoric.Agent.Tool do
  @moduledoc """
  A tool definition — something an agent can invoke.

  Tools are identified by name, have a description for the LLM, and an invocation
  strategy (sandboxed process, in-process function, or external HTTP call).
  """

  @enforce_keys [:name]
  defstruct [
    :name,
    description: "",
    parameters: %{},
    timeout_ms: 30_000,
    invocation: :sandboxed,
    endpoint: nil
  ]

  @type t :: %__MODULE__{
          name: String.t(),
          description: String.t(),
          parameters: map(),
          timeout_ms: non_neg_integer(),
          invocation: :sandboxed | :in_process | :http,
          endpoint: String.t() | nil
        }

  @doc "Create a new tool definition."
  @spec new(keyword()) :: t()
  def new(fields) do
    struct!(__MODULE__, fields)
  end
end
