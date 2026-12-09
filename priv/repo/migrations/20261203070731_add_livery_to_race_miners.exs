defmodule Nerdminerrace.Repo.Migrations.AddLiveryToRaceMiners do
  use Ecto.Migration

  def change do
    alter table(:race_miners) do
      add :livery, :string
      remove :body_color, :string
      remove :accent_color, :string
    end
  end
end
