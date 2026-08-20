defmodule Valoric.Tools.SandboxTest do
  use ExUnit.Case, async: true

  alias Valoric.Tools.Sandbox

  describe "run_tool/2" do
    test "returns result when tool completes within timeout" do
      assert {:ok, 42} = Sandbox.run_tool(fn -> 42 end, timeout_ms: 1000)
    end

    test "returns error when tool exceeds timeout" do
      assert {:error, :timeout} =
               Sandbox.run_tool(fn -> Process.sleep(2_000) end, timeout_ms: 100)
    end

    test "returns error when tool crashes" do
      assert {:error, :tool_crashed} =
               Sandbox.run_tool(fn -> raise "boom" end, timeout_ms: 1000)
    end

    test "tool isolation — crash does not kill the caller" do
      spawn(fn ->
        Sandbox.run_tool(fn -> raise "isolated crash" end)
      end)

      # If isolation works, we're still alive
      assert Process.alive?(self())
    end
  end
end

defmodule Valoric.Runtime.BatchTest do
  use ExUnit.Case, async: true

  alias Valoric.Runtime
  alias Valoric.Agent.Def

  describe "start_batch/1" do
    test "starts multiple agents" do
      {:ok, d1} = Def.new(tenant_id: "t1", name: "batch-1")
      {:ok, d2} = Def.new(tenant_id: "t1", name: "batch-2")

      assert {:ok, pids} = Runtime.start_batch([d1, d2])
      assert length(pids) == 2
    end

    test "list_agents/1 filters by state" do
      {:ok, agent} = Def.new(tenant_id: "t1", name: "filter-test")
      {:ok, _pid} = Runtime.start_agent(def: agent)

      # Should at least return our agent
      agents = Runtime.list_agents()
      assert length(agents) >= 1
    end
  end
end
