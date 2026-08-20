defmodule Valoric.Workflows.Event do
  @moduledoc """
  A workflow event — a single step completion in a durable workflow.

  Events are the source of truth for workflow state. The workflow
  state at any point is the fold of all events up to that point.
  """

  defstruct [
    :id,
    :workflow_id,
    :step_index,
    :step_name,
    :input,
    :output,
    :inserted_at
  ]

  @type t :: %__MODULE__{
          id: String.t(),
          workflow_id: String.t(),
          step_index: non_neg_integer(),
          step_name: String.t(),
          input: String.t(),
          output: String.t(),
          inserted_at: DateTime.t()
        }
end
