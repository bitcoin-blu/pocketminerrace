defmodule Nerdminerrace.Race.Purse do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:place, :integer, autogenerate: false}
  schema "race_purses" do
    field :amount, :float

    timestamps(type: :utc_datetime)
  end

  def changeset(purse, attrs) do
    purse
    |> cast(attrs, [:place, :amount])
    |> validate_required([:place, :amount])
    |> validate_number(:amount, greater_than_or_equal_to: 0)
  end
end
