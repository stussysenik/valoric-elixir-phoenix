defmodule Valoric.Agent.Workflow do
  @moduledoc """
  A workflow — the ordered steps an agent executes.

  Workflows are event-sourced: each step completion is an event.
  On restart, the workflow replays from the last checkpoint.

  ## Structure

  - `steps` — ordered list of step definitions.
  - `current_step` — the currently executing step index (0-based).
  - `checkpoints` — map of step index → event data for replay.
  """

  use TypedStruct

  typedstruct do
    field(:steps, list(Valoric.Agent.Workflow.Step.t()), default: [])
    field(:current_step, non_neg_integer(), default: 0)
    field(:checkpoints, map(), default: %{})
  end

  @type t :: %__MODULE__{}

  @doc "Create a new workflow from a list of steps."
  @spec new(list(map() | Valoric.Agent.Workflow.Step.t())) :: t()
  def new(steps) when is_list(steps) do
    normalized =
      Enum.map(steps, fn
        %Valoric.Agent.Workflow.Step{} = step -> step
        opts when is_list(opts) -> Valoric.Agent.Workflow.Step.new(opts)
        map when is_map(map) -> Valoric.Agent.Workflow.Step.new(Map.to_list(map))
      end)

    %__MODULE__{steps: normalized}
  end

  @doc "Check if the workflow is complete."
  @spec complete?(t()) :: boolean()
  def complete?(%__MODULE__{steps: steps, current_step: idx}) do
    idx >= length(steps)
  end

  @doc "Get the current step, or nil if complete."
  @spec current(t()) :: Valoric.Agent.Workflow.Step.t() | nil
  def current(%__MODULE__{steps: steps, current_step: idx}) do
    Enum.at(steps, idx)
  end

  @doc "Advance to the next step, recording a checkpoint."
  @spec advance(t(), checkpoint_data :: map()) :: t()
  def advance(%__MODULE__{steps: steps, current_step: idx, checkpoints: cps} = wf, data) do
    new_cps = Map.put(cps, idx, data)

    %__MODULE__{wf | current_step: idx + 1, checkpoints: new_cps}
  end

  @doc "Resume from a checkpoint (rebuild state after restart)."
  @spec resume_from_checkpoints(list(Valoric.Agent.Workflow.Step.t()), map()) :: t()
  def resume_from_checkpoints(steps, checkpoints) do
    next_step = map_size(checkpoints)

    %__MODULE__{
      steps: steps,
      current_step: next_step,
      checkpoints: checkpoints
    }
  end
end
