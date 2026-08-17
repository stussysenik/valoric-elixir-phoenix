defmodule ValoricWeb.Repo do
  @moduledoc """
  Ecto repository using SQLite.

  Single-file database — zero external service required.
  Swap to Postgres by changing config/runtime.exs only.
  """

  use Ecto.Repo,
    otp_app: :valoric_web,
    adapter: Ecto.Adapters.SQLite3
end
