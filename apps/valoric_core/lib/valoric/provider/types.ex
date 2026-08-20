defmodule Valoric.Provider.Request do
  @moduledoc """
  Canonical LLM request — provider-agnostic format.

  Every provider adapter converts to/from this struct.
  """

  @enforce_keys [:id, :tenant_id, :agent_id]
  defstruct [
    :id,
    :tenant_id,
    :agent_id,
    messages: [],
    system_prompt: nil,
    max_tokens: 4096,
    temperature: 0.7,
    stream: false,
    tools: [],
    metadata: %{}
  ]

  @type t :: %__MODULE__{
          id: String.t(),
          tenant_id: String.t(),
          agent_id: String.t(),
          messages: list(map()),
          system_prompt: String.t() | nil,
          max_tokens: non_neg_integer(),
          temperature: float(),
          stream: boolean(),
          tools: list(map()),
          metadata: map()
        }

  @doc "Create a new canonical request."
  @spec new(keyword()) :: t()
  def new(fields) do
    id = Keyword.get(fields, :id, Valoric.ULID.generate())
    struct!(__MODULE__, [{:id, id} | fields])
  end
end

defmodule Valoric.Provider.Response do
  @moduledoc """
  Canonical LLM response — provider-agnostic format.

  Every provider adapter converts its native response to this struct.
  """

  @enforce_keys [:request_id, :provider, :model]
  defstruct [
    :request_id,
    :provider,
    :model,
    content: "",
    tool_calls: [],
    tokens_used: 0,
    cost_usd: 0.0,
    finish_reason: :stop,
    latency_ms: 0
  ]

  @type t :: %__MODULE__{
          request_id: String.t(),
          provider: atom(),
          model: String.t(),
          content: String.t(),
          tool_calls: list(map()),
          tokens_used: non_neg_integer(),
          cost_usd: float(),
          finish_reason: atom(),
          latency_ms: non_neg_integer()
        }

  @doc "Create a canonical response."
  @spec new(keyword()) :: t()
  def new(fields) do
    struct!(__MODULE__, fields)
  end
end

defmodule Valoric.Provider.Behaviour do
  @moduledoc """
  The provider behaviour — the contract every LLM provider adapter implements.

  A provider module implements this behaviour to plug into the Valoric gateway.
  """

  @type request :: Valoric.Provider.Request.t()
  @type response :: Valoric.Provider.Response.t()
  @type error :: {:error, atom()}

  @doc "Send a request to the provider and get a response."
  @callback send_request(request()) :: {:ok, response()} | error()

  @doc "Send a streaming request — responses arrive as a stream of chunks."
  @callback send_stream(request(), (map() -> :ok)) :: {:ok, response()} | error()

  @doc "Check if the provider is healthy and within rate limits."
  @callback healthy?() :: boolean()

  @doc "Get the current estimated cost per 1K tokens for a model."
  @callback cost_per_1k(String.t()) :: float()
end
