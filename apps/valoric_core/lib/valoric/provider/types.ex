defmodule Valoric.Provider.Request do
  @moduledoc """
  Canonical LLM request — provider-agnostic format.

  Every provider adapter converts to/from this struct.
  """

  use TypedStruct

  typedstruct do
    field(:id, String.t(), enforce: true)
    field(:tenant_id, String.t(), enforce: true)
    field(:agent_id, String.t(), enforce: true)
    field(:messages, list(map()), default: [])
    field(:system_prompt, String.t(), default: nil)
    field(:max_tokens, non_neg_integer(), default: 4096)
    field(:temperature, float(), default: 0.7)
    field(:stream, boolean(), default: false)
    field(:tools, list(map()), default: [])
    field(:metadata, map(), default: %{})
  end

  @type t :: %__MODULE__{}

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

  use TypedStruct

  typedstruct do
    field(:request_id, String.t(), enforce: true)
    field(:provider, atom(), enforce: true)
    field(:model, String.t(), enforce: true)
    field(:content, String.t(), default: "")
    field(:tool_calls, list(map()), default: [])
    field(:tokens_used, non_neg_integer(), default: 0)
    field(:cost_usd, float(), default: 0.0)
    field(:finish_reason, atom(), default: :stop)
    field(:latency_ms, non_neg_integer(), default: 0)
  end

  @type t :: %__MODULE__{}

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
  @callback send_stream(request(), (chunk -> :ok)) :: {:ok, response()} | error()

  @doc "Check if the provider is healthy and within rate limits."
  @callback healthy?() :: boolean()

  @doc "Get the current estimated cost per 1K tokens for a model."
  @callback cost_per_1k(String.t()) :: float()
end
