defmodule Valoric.Agent.DefTest do
  use ExUnit.Case, async: true

  alias Valoric.Agent.Def
  alias Valoric.Agent.Budget

  describe "new/1" do
    test "creates an agent with generated ULID" do
      {:ok, agent} = Def.new(tenant_id: "tenant_01", name: "support-triage")
      assert byte_size(agent.id) == 26
      assert agent.tenant_id == "tenant_01"
      assert agent.name == "support-triage"
      assert agent.memory == :rolling_window
      assert agent.tools == []
    end

    test "applies defaults for optional fields" do
      {:ok, agent} = Def.new(tenant_id: "t1", name: "test")
      assert %Budget{} = agent.budget
      assert agent.budget.dollars == 1.0
      assert agent.budget.per == :day
    end

    test "accepts custom fields" do
      {:ok, agent} =
        Def.new(
          tenant_id: "t1",
          name: "test",
          memory: :summarizing,
          provider_chain: [{:anthropic, "claude-sonnet-4-20250514"}],
          tools: [%Valoric.Agent.Tool{name: "search", description: "search knowledge"}]
        )

      assert agent.memory == :summarizing
      assert [{:anthropic, "claude-sonnet-4-20250514"}] = agent.provider_chain
      assert [%Valoric.Agent.Tool{name: "search"}] = agent.tools
    end
  end

  describe "validate/1" do
    test "returns ok for valid agent" do
      {:ok, agent} = Def.new(tenant_id: "t1", name: "test")
      assert Def.validate(agent) == :ok
    end

    test "returns error for nil tenant_id" do
      agent = %Def{id: "x", tenant_id: nil, name: "test", budget: Budget.daily(1.0, 100)}
      assert Def.validate(agent) == {:error, :missing_tenant_id}
    end

    test "returns error for empty name" do
      agent = %Def{id: "x", tenant_id: "t1", name: "", budget: Budget.daily(1.0, 100)}
      assert Def.validate(agent) == {:error, :empty_name}
    end
  end
end

defmodule Valoric.Agent.BudgetTest do
  use ExUnit.Case, async: true

  alias Valoric.Agent.Budget

  describe "new constructors" do
    test "daily/2 creates a daily budget" do
      b = Budget.daily(5.0, 500_000)
      assert b.dollars == 5.0
      assert b.tokens == 500_000
      assert b.per == :day
    end

    test "hourly/2 creates an hourly budget" do
      b = Budget.hourly(1.0, 50_000)
      assert b.per == :hour
    end

    test "once/2 creates a single-run budget" do
      b = Budget.once(0.5, 10_000)
      assert b.per == :run
    end
  end

  describe "exceeded?/2" do
    test "returns false when under budget" do
      b = Budget.daily(5.0, 100_000)
      assert Budget.exceeded?(b, %{dollars: 2.0, tokens: 50_000}) == false
    end

    test "returns true when dollars exceeded" do
      b = Budget.daily(5.0, 100_000)
      assert Budget.exceeded?(b, %{dollars: 5.0, tokens: 50_000}) == true
    end

    test "returns true when tokens exceeded" do
      b = Budget.daily(5.0, 100_000)
      assert Budget.exceeded?(b, %{dollars: 1.0, tokens: 100_000}) == true
    end
  end
end

defmodule Valoric.Provider.ChainTest do
  use ExUnit.Case, async: true

  alias Valoric.Provider.Chain

  describe "new/1" do
    test "creates a chain from entries" do
      c = Chain.new([{:anthropic, "claude-sonnet-4"}, {:openai, "gpt-4o"}])
      assert length(c) == 2
    end
  end

  describe "primary/1" do
    test "returns first entry" do
      c = Chain.new([{:anthropic, "x"}, {:openai, "y"}])
      assert Chain.primary(c) == {:anthropic, "x"}
    end
  end

  describe "fallbacks/1" do
    test "returns entries after first" do
      c = Chain.new([{:anthropic, "x"}, {:openai, "y"}, {:gemini, "z"}])
      assert Chain.fallbacks(c) == [{:openai, "y"}, {:gemini, "z"}]
    end
  end
end

defmodule Valoric.ULIDTest do
  use ExUnit.Case, async: true

  alias Valoric.ULID

  describe "generate/0" do
    test "produces a 26-character string" do
      id = ULID.generate()
      assert byte_size(id) == 26
      assert String.valid?(id)
    end

    test "produces unique IDs" do
      ids = Enum.map(1..100, fn _ -> ULID.generate() end)
      assert length(Enum.uniq(ids)) == 100
    end
  end

  describe "timestamp/1" do
    test "extracts timestamp from valid ULID" do
      id = ULID.generate()
      assert {:ok, %DateTime{}} = ULID.timestamp(id)
    end
  end
end
