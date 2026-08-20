defmodule ValoricWeb.Endpoint do
  @moduledoc """
  Phoenix endpoint — HTTP + WebSocket.
  """

  use Phoenix.Endpoint, otp_app: :valoric_web

  # Serve at the root path
  @session_options [
    store: :cookie,
    signing_salt: "valoric_b2b_dev",
    same_site: "Lax",
    key: "_valoric_b2b_key"
  ]

  # WebSocket for LiveView
  socket "/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: @session_options]],
    longpoll: [connect_info: [session: @session_options]]

  # Server static files
  plug Plug.Static,
    at: "/",
    from: :valoric_web,
    gzip: false,
    only: ~w(assets fonts images favicon.ico robots.txt)

  # Code reloading (dev only)
  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader
    plug Phoenix.CodeReloader
  end

  # Request logging
  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  # Parsers
  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Jason

  # Method override
  plug Plug.MethodOverride
  plug Plug.Head

  # Session
  plug Plug.Session, @session_options

  # Router
  plug ValoricWeb.Router
end
