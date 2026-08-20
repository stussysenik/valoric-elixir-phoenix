defmodule Valoric.Provider.GatewayTest do
  use ExUnit.Case, async: true

  alias Valoric.Provider.Gateway
  alias Valoric.Provider.Producer
  alias Valoric.Provider.Request

  describe "gateway pipeline" do
    test "stub provider returns a response" do
      req =
        Request.new(
          tenant_id: "test-tenant",
          agent_id: "test-agent",
          messages: [%{role: "user", content: "hello"}],
          system_prompt: "you are helpful"
        )

      # The stub adapter is always healthy and returns a canned response
      assert {:ok, _} = Valoric.Provider.Adapter.Stub.send_request(req, "stub-model")
    end

    test "request struct creates with ULID" do
      req = Request.new(tenant_id: "t1", agent_id: "a1")
      assert byte_size(req.id) == 26
      assert req.tenant_id == "t1"
    end
  end

  describe "stub adapter" do
    test "returns healthy" do
      assert Valoric.Provider.Adapter.Stub.healthy?() == true
    end

    test "cost is zero" do
      assert Valoric.Provider.Adapter.Stub.cost_per_1k("any") == 0.0
    end
  end

  describe "cerebras adapter" do
    test "returns false for healthy without API key" do
      # Ensure no key is set
      System.delete_env("CEREBRAS_API_KEY")
      assert Valoric.Provider.Adapter.Cerebras.healthy?() == false
    end

    test "returns true for healthy with API key" do
      System.put_env("CEREBRAS_API_KEY", "test_key")
      assert Valoric.Provider.Adapter.Cerebras.healthy?() == true
      System.delete_env("CEREBRAS_API_KEY")
    end

    test "cost is competitive" do
      assert Valoric.Provider.Adapter.Cerebras.cost_per_1k("llama3.1-8b") == 0.0001
      assert Valoric.Provider.Adapter.Cerebras.cost_per_1k("llama3.1-70b") == 0.0006
    end

    test "returns error without API key" do
      System.delete_env("CEREBRAS_API_KEY")

      req =
        Request.new(tenant_id: "t1", agent_id: "a1", messages: [%{role: "user", content: "hi"}])

      assert {:error, :missing_api_key} =
               Valoric.Provider.Adapter.Cerebras.send_request(req, "llama3.1-8b")
    end

    test "to_provider normalizes request" do
      req =
        Request.new(
          tenant_id: "t1",
          agent_id: "a1",
          system_prompt: "You are helpful",
          messages: [%{role: "user", content: "hello"}]
        )

      provider_req = Valoric.Provider.Adapter.Cerebras.to_provider(req, "llama3.1-8b")
      assert provider_req.model == "llama3.1-8b"
      assert [%{role: "system", content: "You are helpful"} | _] = provider_req.messages
    end
  end
end
