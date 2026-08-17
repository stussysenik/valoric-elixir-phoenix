defmodule ValoricRuntimeTest do
  use ExUnit.Case, async: true

  alias Valoric.Runtime
  alias Valoric.Agent.Def

  setup do
    # Ensure the runtime application is started
    Application.ensure_all_started(:valoric_runtime)
    :ok
  end

  describe "agent lifecycle" do
    test "start_agent/1 starts a supervised agent process" do
      {:ok, agent_def} = Def.new(tenant_id: "test-tenant", name: "test-agent")
      {:ok, pid} = Runtime.start_agent(def: agent_def)
      assert is_pid(pid)
      assert Runtime.state(pid) == :idle
    end

    test "health_check/1 returns {:ok, state} for running agent" do
      {:ok, agent_def} = Def.new(tenant_id: "test-tenant", name: "health-test")
      {:ok, pid} = Runtime.start_agent(def: agent_def)
      assert {:ok, :idle} = Runtime.health_check(pid)
    end

    test "pause/1 transitions agent to :paused state" do
      {:ok, agent_def} = Def.new(tenant_id: "test-tenant", name: "pause-test")
      {:ok, pid} = Runtime.start_agent(def: agent_def)
      assert :ok = Runtime.pause(pid)
      assert Runtime.state(pid) == :paused
    end

    test "resume/1 transitions agent back to :idle" do
      {:ok, agent_def} = Def.new(tenant_id: "test-tenant", name: "resume-test")
      {:ok, pid} = Runtime.start_agent(def: agent_def)
      :ok = Runtime.pause(pid)
      assert :ok = Runtime.resume(pid)
      assert Runtime.state(pid) == :idle
    end

    test "spend/1 returns zero-initialized spend" do
      {:ok, agent_def} = Def.new(tenant_id: "test-tenant", name: "spend-test")
      {:ok, pid} = Runtime.start_agent(def: agent_def)
      assert Runtime.spend(pid) == %{dollars: 0.0, tokens: 0}
    end

    test "stop_agent/1 terminates the agent" do
      {:ok, agent_def} = Def.new(tenant_id: "test-tenant", name: "stop-test")
      {:ok, pid} = Runtime.start_agent(def: agent_def)
      assert :ok = Runtime.stop_agent(pid)
      # After termination, the process should be dead
      refute Process.alive?(pid)
    end
  end
end
