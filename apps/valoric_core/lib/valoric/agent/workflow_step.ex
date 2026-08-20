defmodule Valoric.Agent.Workflow.Step do
  @moduledoc """
  A single step in an agent workflow.

  Steps have a name, a type (:llm | :tool | :condition | :parallel),
  and type-specific configuration.
  """

  @enforce_keys [:name, :type]
  defstruct [
    :name,
    :type,
    prompt: nil,
    tool_name: nil,
    condition: nil,
    output_schema: nil,
    branches: []
  ]

  @type t :: %__MODULE__{
          name: String.t(),
          type: :llm | :tool | :condition | :parallel,
          prompt: String.t() | nil,
          tool_name: String.t() | nil,
          condition: (map() -> boolean()) | nil,
          output_schema: map() | nil,
          branches: list(t())
        }

  @doc "Create a new workflow step."
  @spec new(keyword()) :: t()
  def new(fields) do
    struct!(__MODULE__, fields)
  end

  @doc "An LLM step — prompt the model for reasoning or output."
  @spec llm(String.t(), keyword()) :: t()
  def llm(prompt, opts \\ []) do
    new(
      name: Keyword.get(opts, :name, "llm-step"),
      type: :llm,
      prompt: prompt,
      output_schema: Keyword.get(opts, :output_schema)
    )
  end

  @doc "A tool step — invoke a tool by name with arguments."
  @spec tool(String.t(), keyword()) :: t()
  def tool(tool_name, opts \\ []) do
    new(
      name: Keyword.get(opts, :name, "tool-#{tool_name}"),
      type: :tool,
      tool_name: tool_name
    )
  end

  @doc "A conditional step — choose branch based on prior output."
  @spec condition((map() -> boolean()), keyword()) :: t()
  def condition(fun, opts) when is_function(fun, 1) do
    new(
      name: Keyword.get(opts, :name, "condition"),
      type: :condition,
      condition: fun,
      branches: Keyword.get(opts, :branches, [])
    )
  end
end
