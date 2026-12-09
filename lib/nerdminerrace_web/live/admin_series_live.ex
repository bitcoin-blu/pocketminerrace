defmodule NerdminerraceWeb.AdminSeriesLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.Site
  alias Nerdminerrace.Format
  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.{Classes, Field}

  @impl true
  def mount(_params, _session, socket) do
    Race.ensure_defaults()

    {:ok,
     socket
     |> assign(:page_title, "Series")
     |> assign(:notice, nil)
     |> assign_series()}
  end

  @impl true
  def handle_event("save_series", %{"series_id" => id, "series" => params}, socket) do
    attrs = %{
      "name" => params["name"],
      "software_pattern" => params["software_pattern"],
      "hashrate_min" => params["hashrate_min"],
      "hashrate_max" => params["hashrate_max"]
    }

    case Race.update_series(id, attrs) do
      {:ok, series} ->
        {:noreply,
         socket
         |> assign(:notice, "#{series.name} saved.")
         |> assign_series()}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply,
         socket
         |> put_flash(:error, "The series could not be saved.")
         |> assign_series(%{id: id, form: to_form(changeset, as: :series, id: "series-#{id}")})}

      {:error, :unknown} ->
        {:noreply, put_flash(socket, :error, "That series is not available.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.shell nav_path={@nav_path}>
      <p class="kicker">Admin</p>
      <h1>Series and classes</h1>
      <p :if={@notice} id="series-notice">{@notice}</p>
      <p id="series-rules" class="series-rules">
        A class holds at most {Classes.max_miners()} miners, and at least {Classes.min_miners()} unless the whole series has fewer than {Classes.min_miners()}.
        The highest season points enter class A. Every class scores 25, 18, 15, 12, 10, 8, 6, 4, 2, and 1.
        Class A pays the race wallet amounts. Each following class pays one tenth of the class before it.
        Pocket Miner Serie, Mini Miner Serie, and AXE Serie use that same scale.
      </p>
      <p><a class="text-link" href={~p"/admin"}>Back to admin</a></p>
      <section class="cards">
        <article :for={row <- @series} id={"series-#{row.serie.id}"} class="card glass">
          <header>
            <h2>{row.serie.name}</h2>
            <span>{Format.hashrate(row.serie.hashrate_min)} – {Format.hashrate(row.serie.hashrate_max)}</span>
          </header>
          <.form
            for={row.form}
            id={"series-form-#{row.serie.id}"}
            class="series-form"
            phx-submit="save_series"
          >
            <input type="hidden" name="series_id" value={row.serie.id} />
            <.input
              field={row.form[:name]}
              id={"series-#{row.serie.id}-name"}
              type="text"
              label="Name"
              class="series-input"
            />
            <.input
              field={row.form[:software_pattern]}
              id={"series-#{row.serie.id}-software"}
              type="text"
              label="Allowed software"
              class={["series-input", "series-regex"]}
            />
            <.input
              field={row.form[:hashrate_min]}
              id={"series-#{row.serie.id}-hashrate-min"}
              type="text"
              label="Minimum hashrate (H/s)"
              class="series-input"
            />
            <.input
              field={row.form[:hashrate_max]}
              id={"series-#{row.serie.id}-hashrate-max"}
              type="text"
              label="Maximum hashrate (H/s)"
              class="series-input"
            />
            <button type="submit" class="go">Save series</button>
          </.form>
          <ul class="series-classes">
            <li :for={class <- row.classes} id={"class-#{row.serie.id}-#{class.class_index}"}>
              <strong>Class {class.letter}</strong>
              <span>
                {length(class.addresses)} miners · {payout_label(class.class_index)}
              </span>
              <span class="series-miners">{miner_names(class.addresses)}</span>
            </li>
            <li :if={row.classes == []} id={"class-#{row.serie.id}-empty"}>
              No miners in this series.
            </li>
          </ul>
        </article>
      </section>
    </.shell>
    """
  end

  defp assign_series(socket, error \\ nil) do
    boards =
      Race.class_boards(%{
        simulation: Race.simulation_enabled?(),
        count: Race.simulated_miner_count(),
        height: nil
      })

    series =
      Enum.map(Race.list_series(), fn serie ->
        form =
          if error && error.id == serie.id do
            error.form
          else
            series_form(serie)
          end

        %{
          serie: serie,
          form: form,
          classes: Enum.filter(boards, &(&1.series_id == serie.id))
        }
      end)

    assign(socket, :series, series)
  end

  defp series_form(serie) do
    to_form(
      %{
        "name" => serie.name,
        "software_pattern" => serie.software_pattern,
        "hashrate_min" => format_rate(serie.hashrate_min),
        "hashrate_max" => format_rate(serie.hashrate_max)
      },
      as: :series,
      id: "series-#{serie.id}"
    )
  end

  defp format_rate(value) when is_float(value) and value == trunc(value) * 1.0 do
    Integer.to_string(trunc(value))
  end

  defp format_rate(value) when is_number(value) do
    :erlang.float_to_binary(value * 1.0, decimals: 4)
  end

  defp payout_label(0), do: "full payout"
  defp payout_label(1), do: "one tenth of the payout"

  defp payout_label(index) when is_integer(index) and index > 1 do
    "one #{Integer.pow(10, index)}th of the payout"
  end

  defp miner_names(addresses) do
    addresses
    |> Enum.map(&Field.short_name/1)
    |> Enum.join(", ")
  end
end
