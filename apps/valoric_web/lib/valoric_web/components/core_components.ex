defmodule ValoricWeb.CoreComponents do
  @moduledoc """
  Core UI components for the Valoric dashboard.
  """

  use Phoenix.Component

  def layout(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>Valoric B2B — Agentic Infrastructure</title>
        <link phx-track-static rel="stylesheet" href={~p"/assets/app.css"} />
      </head>
      <body class="valoric-body">
        <%= @inner_content %>
      </body>
    </html>
    """
  end
end
