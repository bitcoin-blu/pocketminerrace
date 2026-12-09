defmodule Nerdminerrace.Repo.Migrations.AwardPlacePoints do
  use Ecto.Migration

  def up do
    execute """
    UPDATE race_results
    SET points = CASE place
      WHEN 1 THEN 25.0
      WHEN 2 THEN 18.0
      WHEN 3 THEN 15.0
      WHEN 4 THEN 12.0
      WHEN 5 THEN 10.0
      WHEN 6 THEN 8.0
      WHEN 7 THEN 6.0
      WHEN 8 THEN 4.0
      WHEN 9 THEN 2.0
      WHEN 10 THEN 1.0
      ELSE 0.0
    END
    """
  end

  def down do
    execute "UPDATE race_results SET points = amount * 10"
  end
end
