defmodule Nerdminerrace.Race.Series do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "race_series" do
    field :name, :string
    field :software_pattern, :string
    field :hashrate_min, :float
    field :hashrate_max, :float
    field :position, :integer

    timestamps(type: :utc_datetime)
  end

  def changeset(series, attrs) do
    series
    |> cast(attrs, [:name, :software_pattern, :hashrate_min, :hashrate_max, :position])
    |> update_change(:name, &trim/1)
    |> update_change(:software_pattern, &trim/1)
    |> validate_required([:name, :software_pattern, :hashrate_min, :hashrate_max, :position])
    |> validate_length(:name, min: 1, max: 80)
    |> validate_number(:hashrate_min, greater_than_or_equal_to: 0)
    |> validate_number(:hashrate_max, greater_than_or_equal_to: 0)
    |> validate_number(:position, greater_than_or_equal_to: 0)
    |> validate_software_pattern()
    |> validate_hashrate_order()
    |> unique_constraint(:name)
    |> unique_constraint(:position)
  end

  @doc """
  A miner matches when the software matches the pattern and the hashrate
  sits inside the saved range, including both ends. The saved pattern `.*`
  accepts every software name. The first series in position order wins a
  hashrate that sits on a shared boundary.
  """
  def matches?(%__MODULE__{} = series, software, hashrate)
      when is_binary(software) and software != "" and is_number(hashrate) do
    hashrate = hashrate * 1.0

    hashrate >= series.hashrate_min and hashrate <= series.hashrate_max and
      software_matches?(series.software_pattern, software)
  end

  def matches?(_series, _software, _hashrate), do: false

  defp trim(value) when is_binary(value), do: String.trim(value)
  defp trim(value), do: value

  defp software_matches?(pattern, software) do
    case Regex.compile(pattern) do
      {:ok, regex} -> Regex.match?(regex, software)
      _ -> false
    end
  end

  defp validate_software_pattern(changeset) do
    validate_change(changeset, :software_pattern, fn :software_pattern, pattern ->
      cond do
        not is_binary(pattern) or pattern == "" ->
          [software_pattern: "can't be blank"]

        true ->
          case Regex.compile(pattern) do
            {:ok, _} -> []
            {:error, _} -> [software_pattern: "is not a valid regular expression"]
          end
      end
    end)
  end

  defp validate_hashrate_order(changeset) do
    min = get_field(changeset, :hashrate_min)
    max = get_field(changeset, :hashrate_max)

    if is_number(min) and is_number(max) and min > max do
      add_error(changeset, :hashrate_max, "must be at least the minimum")
    else
      changeset
    end
  end
end
