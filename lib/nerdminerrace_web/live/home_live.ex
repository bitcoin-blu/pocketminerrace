defmodule NerdminerraceWeb.HomeLive do
  use NerdminerraceWeb, :live_view
  import NerdminerraceWeb.RaceComponents
  alias Nerdminerrace.Race

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Nerdminerrace.PubSub, Race.topic())
    Race.ensure_defaults()
    classes = class_boards()

    {:ok,
     assign(socket,
       page_title: "Bitcoin-Blu Miner Race",
       race: Race.view(),
       classes: classes,
       menu: series_menu(classes)
     )}
  end

  @impl true
  def handle_info({:boards, views}, socket) do
    {:noreply,
     assign(socket,
       race: Race.pick(views, nil) || socket.assigns.race,
       classes: views,
       menu: series_menu(views)
     )}
  end

  def handle_info({:race, race}, socket), do: {:noreply, assign(socket, :race, race)}
  def handle_info(_message, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <.shell race={@race} screen="landing">
      <div id="landing" class="landing">
        <a id="admin-link" class="admin-entry" href={~p"/admin"}>Admin</a>
        <section id="race-purse" class="race-purse glass">
          <img
            id="bblu-mark"
            class="race-purse-coin"
            src={~p"/images/bitcoin-blu.png"}
            alt="BBLU"
            width="88"
            height="88"
          />
          <p id="race-purse-line" class="race-purse-line">
            <span>Every block a race.</span>
            <span>Every race 10.1 BBLU.</span>
          </p>
          <nav class="race-purse-links" aria-label="Bitcoin Blu">
            <a
              id="bblu-site"
              href="https://www.bitcoin-blu.org"
              target="_blank"
              rel="noopener noreferrer"
            >
              bitcoin-blu.org
            </a>
            <a
              id="bblu-explorer"
              href="https://blockexplorer.bitcoin-blu.org"
              target="_blank"
              rel="noopener noreferrer"
            >
              blockexplorer.bitcoin-blu.org
            </a>
          </nav>
          <p id="race-purse-note" class="race-purse-note">
            Every mined block pays 10.1 BBLU to the race. Blocks found in under 1 minute don't count.
          </p>
        </section>
        <section id="miner-connect" class="miner-connect glass">
          <h2>Connect your pocket Miner!</h2>
          <p class="connect-split">
            Solo pool. The miner is paid 63% after coinbase maturity. 37% goes to the wallet that spends on the pocket miner race.
          </p>
          <dl>
            <div>
              <dt>URL</dt>
              <dd id="stratum-7902">
                <code>stratum+tcp://pocketminerrace.bitcoin-blu.org:7902</code>
                <span>NerdMiner, USB Lottery Miner, NMMiner</span>
              </dd>
              <dd id="stratum-7002">
                <code>stratum+tcp://pocketminerrace.bitcoin-blu.org:7002</code>
                <span>Other miners</span>
              </dd>
            </div>
            <div>
              <dt>Username</dt>
              <dd>Your BBLU address</dd>
              <dd id="example-address">
                <code>bb1qv30kwjq9km56ye44hh3lcnr0nvemz3thhjcmnv</code>
                <span>Example BBLU address</span>
              </dd>
            </div>
            <div>
              <dt>Password</dt>
              <dd id="miner-password"><code>x</code></dd>
            </div>
          </dl>
        </section>
        <details id="series-menu" class="series-drop glass" open>
          <summary>Series and classes</summary>
          <div class="series-drop-list">
            <div :for={row <- @menu} id={"series-group-#{row.serie.id}"} class="series-group">
              <p
                id={"series-default-#{row.serie.id}"}
                class="series-drop-default"
                aria-disabled="true"
              >
                {row.serie.name}
              </p>
              <.link
                :for={{class, index} <- Enum.with_index(row.classes)}
                id={link_id(row, class, index)}
                navigate={class_path(class)}
              >
                {class_label(class)}
              </.link>
              <p :if={row.classes == []} class="series-drop-empty">No class is racing yet.</p>
            </div>
          </div>
        </details>
        <section id="race-info" class="race-info glass">
          <h2>Information</h2>
          <div id="pool-rules">
            <h3>Pool settings and rules</h3>
            <p>
              Solo pool. The miner who finds the block is the only miner paid from that block. Connect at <code>stratum+tcp://pocketminerrace.bitcoin-blu.org</code>. Port 7902 is for NerdMiner, USB Lottery Miner, and NMMiner. Port 7002 is for other miners. The username is your BBLU address. The password is x.
            </p>
            <p>
              After coinbase maturity the finder is paid 63% of the block reward. 37% goes to the wallet that pays the race.
            </p>
          </div>
          <div id="game-idea">
            <h3>Game idea</h3>
            <p>
              Each miner is a car. Shares on the block being mined set the speed: the last ten leading-zero-bit values add up to meters per second. Every second that speed is added to the distance. The greatest distance leads.
            </p>
            <p>
              One block is one race. A block that takes at least one minute ends it. A block mined in less than one minute raises a yellow flag for 10 seconds. The cars close up, they do not pass, and the same race continues.
            </p>
          </div>
          <div id="winner-payouts">
            <h3>Winner payouts</h3>
            <p>
              Places 1 to 10 are paid in BBLU to the miner's address. Class A of every series pays these amounts. Places after 10th are not paid.
            </p>
            <ol id="class-a-payouts" class="payout-scale">
              <li :for={{place, amount} <- class_a_payouts()}>
                <span>{place}</span>
                <span>{amount}</span>
              </li>
            </ol>
            <p>
              Class B pays one tenth. Each further class pays one tenth of the class before it. Pocket Miner Serie, Mini Miner Serie, and AXE Serie use that same scale. If the race wallet cannot cover the purse, the finish is held: nothing is sent and no points are scored.
            </p>
          </div>
          <div id="game-rules">
            <h3>Game rules</h3>
            <p>
              Points race. Places 1 to 10 score 25, 18, 15, 12, 10, 8, 6, 4, 2, and 1 in every class and every series. A later place scores 0. The points do not follow the BBLU paid.
            </p>
            <p>
              A series is a hashrate band, and any software name can enter. Pocket Miner Serie is 0 to 500 kH/s. Mini Miner Serie is 500 kH/s to 1 GH/s. AXE Serie is 1 GH/s to 20 TH/s. A miner joins the first series that contains the hashrate, so a rate on a shared boundary stays in the earlier series. A miner outside every range does not race.
            </p>
            <p>
              A class is a division of a series, A then B then C. A class holds at most 22 miners, and at least 6 unless the whole series has fewer than 6. The previous season's points seat the classes, highest first, so class A is the top of the series. Points earned in the open season do not move a miner. Each class is its own race.
            </p>
            <p>
              A season is 2016 blocks, one difficulty period. Season points are the race points added together. When the season ends, that total seats the next season.
            </p>
          </div>
        </section>
        <p id="landing-version" class="landing-version">{version()}</p>
      </div>
    </.shell>
    """
  end

  defp version do
    :nerdminerrace
    |> Application.spec(:vsn)
    |> to_string()
  end

  defp class_a_payouts do
    [
      {"1st", "2.5 BBLU"},
      {"2nd", "1.8 BBLU"},
      {"3rd", "1.5 BBLU"},
      {"4th", "1.2 BBLU"},
      {"5th", "1 BBLU"},
      {"6th", "0.8 BBLU"},
      {"7th", "0.6 BBLU"},
      {"8th", "0.4 BBLU"},
      {"9th", "0.2 BBLU"},
      {"10th", "0.1 BBLU"}
    ]
  end

  defp class_boards do
    Race.class_boards(%{
      simulation: Race.simulation_enabled?(),
      count: Race.simulated_miner_count()
    })
  end

  defp series_menu(classes) do
    classes = classes || []

    {rows, _seen} =
      Enum.map_reduce(Race.list_series(), false, fn serie, seen ->
        own = Enum.filter(classes, &(&1.series_id == serie.id))
        {%{serie: serie, classes: own, first?: not seen and own != []}, seen or own != []}
      end)

    rows
  end

  defp class_label(%{label: label}) when is_binary(label), do: label
  defp class_label(%{series: series}) when is_binary(series), do: series
  defp class_label(_class), do: ""

  defp link_id(%{first?: true}, _class, 0), do: "series-link"

  defp link_id(row, class, _index) do
    "series-class-#{row.serie.id}-#{class.class_index}"
  end

  defp class_path(%{series_id: id, class_index: index})
       when is_binary(id) and is_integer(index) do
    ~p"/race?#{[series: id, class: index]}"
  end

  defp class_path(_board), do: ~p"/race"
end
