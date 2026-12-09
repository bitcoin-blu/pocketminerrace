defmodule Nerdminerrace.Repo do
  use Ecto.Repo,
    otp_app: :nerdminerrace,
    adapter: Ecto.Adapters.Postgres
end
