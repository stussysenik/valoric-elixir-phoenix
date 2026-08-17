defmodule Valoric.Provider.GatewayTest do
  use ExUnit.Case, async: true

  alias Valoric.Provider.Gateway
  alias Valoric.Provider.Producer
  alias Valoric.Provider.Request

  describe "gateway pipeline" do
    test "stub provider returns a response" do
      {:ok, req} =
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
      {:ok, req} = Request.new(tenant_id: "t1", agent_id: "a1")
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
end
