defmodule Nerdminerrace.Repo.Migrations.AddHashToKeptShares do
  use Ecto.Migration

  def change do
    alter table(:kept_shares) do
      add :hash, :text
    end
  end
end
