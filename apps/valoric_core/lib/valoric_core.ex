defmodule ValoricCore do
  @moduledoc """
  Valoric B2B — core domain.

  This module is the public API surface of the core application.
  It delegates to the specific domain modules.
  """

  # Re-export the main types for convenience
  defdelegate new_agent(fields), to: Valoric.Agent.Def, as: :new
  defdelegate daily_budget(dollars, tokens), to: Valoric.Agent.Budget, as: :daily
  defdelegate hourly_budget(dollars, tokens), to: Valoric.Agent.Budget, as: :hourly
  defdelegate generate_ulid(), to: Valoric.ULID, as: :generate
  defdelegate new_provider_chain(entries), to: Valoric.Provider.Chain, as: :new
end
