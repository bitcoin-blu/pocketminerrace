defmodule Nerdminerrace.Repo.Migrations.AddDistanceToRaceResults do
  use Ecto.Migration

  def change do
    alter table(:race_results) do
      add :distance, :float
    end
  end
end
