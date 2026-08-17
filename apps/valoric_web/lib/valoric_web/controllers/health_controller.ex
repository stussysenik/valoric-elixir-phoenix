defmodule ValoricWeb.HealthController do
  @moduledoc "Health check endpoint."

  use ValoricWeb, :controller

  def index(conn, _params) do
    json(conn, %{
      status: "ok",
      service: "valoric-b2b",
      version: "0.1.0",
      beam: System.otp_release(),
      uptime: System.system_time(:second)
    })
  end
end
