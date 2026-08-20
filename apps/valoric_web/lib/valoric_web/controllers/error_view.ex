defmodule ValoricWeb.ErrorView do
  @moduledoc """
  Error views for Valoric B2B.
  """

  use ValoricWeb, :html

  def render("500.html", _assigns) do
    "Internal Server Error"
  end

  def render("404.html", _assigns) do
    "Not Found"
  end

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end
end
