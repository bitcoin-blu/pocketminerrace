defmodule NerdminerraceWeb.PageController do
  use NerdminerraceWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
