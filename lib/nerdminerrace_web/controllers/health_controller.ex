defmodule NerdminerraceWeb.HealthController do
  use NerdminerraceWeb, :controller

  def show(conn, _params) do
    text(conn, "ok")
  end
end
