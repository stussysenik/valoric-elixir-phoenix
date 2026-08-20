defmodule Valoric.Tools.Sandbox do
  @moduledoc """
  Sandboxed tool execution — each tool call runs in an isolated
  supervised process with configurable timeout.

  If a tool crashes or exceeds its timeout, only the tool process dies.
  The agent continues running. This is the BEAM's process isolation
  doing what Kubernetes pods do for containers, but in microseconds
  instead of seconds.

  ## Usage

      Valoric.Tools.Sandbox.run_tool(fn -> my_tool_fn(arg1, arg2) end, timeout_ms: 30_000)

  """

  require Logger

  @default_timeout 30_000

  @doc """
  Run a tool function in a supervised process with timeout.

  ## Options

  - `:timeout_ms` — max time in milliseconds (default: 30_000)

  ## Returns

  - `{:ok, result}` — tool completed successfully
  - `{:error, :timeout}` — tool exceeded timeout
  - `{:error, :tool_crashed}` — tool raised an exception
  """
  @spec run_tool((-> any()), keyword()) :: {:ok, any()} | {:error, atom()}
  def run_tool(tool_fn, opts \\ []) when is_function(tool_fn, 0) do
    timeout = Keyword.get(opts, :timeout_ms, @default_timeout)

    task =
      Task.Supervisor.async_nolink(Valoric.Tools.Supervisor, fn ->
        try do
          tool_fn.()
        rescue
          error -> {:error, {:raised, error}}
        end
      end)

    case Task.yield(task, timeout) || Task.shutdown(task, :brutal_kill) do
      {:ok, {:error, {:raised, error}}} ->
        Logger.warning("Tool crashed: #{inspect(error)}")
        {:error, :tool_crashed}

      {:ok, result} ->
        {:ok, result}

      {:exit, reason} ->
        Logger.warning("Tool exited: #{inspect(reason)}")
        {:error, :tool_crashed}

      nil ->
        Logger.warning("Tool timed out after #{timeout}ms")
        {:error, :timeout}
    end
  end
end
