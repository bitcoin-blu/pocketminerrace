defmodule NerdminerraceWeb.Site do
  use NerdminerraceWeb, :html

  attr :page_title, :string, default: nil
  attr :nav_path, :string, default: nil
  slot :inner_block, required: true

  def shell(assigns) do
    assigns = assign(assigns, :font, assigns[:font] || Nerdminerrace.Race.font())

    ~H"""
    <div class="stage" style={"--theme-image: url('#{~p"/images/admin.jpg"}')"}>
      <div id="app-font" phx-hook="AppFont" data-font={@font} hidden></div>
      <div class="ledger">
        <div id="screen-fold">
          <header class="mast glass">
            <a class="mark" href={~p"/"}>
              <span class="mark-coin">BBLU</span>
              <span>
                <strong>Bitcoin-Blu</strong>
                <em>Mining pool</em>
              </span>
            </a>
            <p class="version" id="app-version">{app_version()}</p>
            <nav>
              <a
                id="nav-pools"
                href={~p"/admin"}
                class={[nav_current_class(@nav_path, ~p"/admin")]}
                aria-current={nav_current(@nav_path, ~p"/admin")}
              >
                Pools
              </a>
              <a
                id="nav-series"
                href={~p"/admin/series"}
                class={[nav_current_class(@nav_path, ~p"/admin/series")]}
                aria-current={nav_current(@nav_path, ~p"/admin/series")}
              >
                Series
              </a>
              <a
                id="nav-known-miners"
                href={~p"/admin/miners"}
                class={[nav_current_class(@nav_path, ~p"/admin/miners")]}
                aria-current={nav_current(@nav_path, ~p"/admin/miners")}
              >
                Miners
              </a>
              <a
                id="nav-game-config"
                href={~p"/admin/game-config"}
                class={[nav_current_class(@nav_path, ~p"/admin/game-config")]}
                aria-current={nav_current(@nav_path, ~p"/admin/game-config")}
              >
                Game config
              </a>
              <a
                id="nav-payouts"
                href={~p"/admin/payouts"}
                class={[nav_current_class(@nav_path, ~p"/admin/payouts")]}
                aria-current={nav_current(@nav_path, ~p"/admin/payouts")}
              >
                Payouts
              </a>
              <a
                id="nav-getting-started"
                href={~p"/getting-started"}
                class={[nav_current_class(@nav_path, ~p"/getting-started")]}
                aria-current={nav_current(@nav_path, ~p"/getting-started")}
              >
                Getting started
              </a>
              <a id="dashboard-link" class="dash" href={~p"/dev/dashboard"}>Dashboard</a>
            </nav>
          </header>
          <main>
            {render_slot(@inner_block)}
          </main>
        </div>
        <.footer />
      </div>
    </div>
    """
  end

  def footer(assigns) do
    ~H"""
    <div
      id="site-footer-control"
      class="site-footer-control"
      phx-hook=".FooterToggle"
      phx-update="ignore"
    >
      <footer id="site-footer" class="site-footer" hidden>
        <div class="site-footer-inner">
          <p class="invite">
            Engage with miners, developers, and users to support a durable and independent network.
          </p>
          <nav class="footer-links" aria-label="Community">
            <a href="https://discord.gg/B4sT9MdgYb" target="_blank" rel="noopener noreferrer">
              <img src={~p"/images/footer/discord.png"} alt="Discord" width="32" height="32" />
            </a>
            <a
              href="https://bitcointalk.org/index.php?topic=5559729.0"
              target="_blank"
              rel="noopener noreferrer"
            >
              <img src={~p"/images/footer/bitcoin.png"} alt="Bitcoin Forum" width="32" height="32" />
            </a>
            <a href="https://t.me/bitcoinbluBBLU" target="_blank" rel="noopener noreferrer">
              <img src={~p"/images/footer/telegram.png"} alt="Telegram" width="32" height="32" />
            </a>
            <a
              href="https://github.com/bitcoin-blu/bitcoin-blu"
              target="_blank"
              rel="noopener noreferrer"
            >
              <img src={~p"/images/footer/github.png"} alt="GitHub" width="32" height="32" />
            </a>
            <a href="https://x.com/bitcoin_blu" target="_blank" rel="noopener noreferrer">
              <img src={~p"/images/footer/twitter.png"} alt="X" width="32" height="32" />
            </a>
          </nav>
          <h3>Disclaimer</h3>
          <p>
            Bitcoin-Blu (BBLU) is an independent, community-driven cryptocurrency project created for learning and exploration. The software is operational, but using it involves risks, and participation is entirely at your own responsibility. BBLU has no connection to, and is not approved by, Bitcoin (BTC), the Bitcoin Foundation, or any related organisations. The information provided through this website and the project is not financial, legal, or investment advice. The creators, contributors, and associated parties of BBLU accept no liability for losses, damages, or legal issues that may result from mining, trading, or using the currency. Users are encouraged to perform their own due diligence and ensure compliance with the laws and regulations that apply in their location.
          </p>
          <p id="third-party-licenses" class="license-note">
            This site uses third-party typefaces. Audex, copyright 2024 GGBotNet, and Motion Control, copyright 2015 JapanYoshi, are included with the app under the SIL Open Font License, Version 1.1, and Audex and Motion Control are reserved font names. Figtree by Erik Kennedy and IBM Plex Mono by IBM are used under the same license. The license is published at <a
              href="https://scripts.sil.org/OFL"
              target="_blank"
              rel="noopener noreferrer"
            >scripts.sil.org/OFL</a>.
          </p>
          <p class="copyright">© 2026 Bitcoin-Blu (BBLU). All Rights Reserved.</p>
        </div>
      </footer>
      <button type="button" id="show-footer">
        <span>Show footer</span>
        <span class="footer-chevron" aria-hidden="true"></span>
      </button>
      <script :type={Phoenix.LiveView.ColocatedHook} name=".FooterToggle">
        export default {
          mounted() {
            const button = this.el.querySelector("#show-footer")
            const footer = this.el.querySelector("#site-footer")
            button.addEventListener("click", () => {
              footer.hidden = false
              button.hidden = true
            })
          }
        }
      </script>
    </div>
    """
  end

  defp nav_current_class(path, path), do: "is-current"
  defp nav_current_class(_path, _href), do: nil

  defp nav_current(path, path), do: "page"
  defp nav_current(_path, _href), do: nil

  defp app_version do
    :nerdminerrace
    |> Application.spec(:vsn)
    |> to_string()
  end

  attr :stale, :boolean, required: true
  attr :fetched_at, :any, required: true

  def stale_banner(assigns) do
    ~H"""
    <p :if={@stale} class="banner glass">
      The pool API is not answering.
      <span :if={@fetched_at}>Last good reading {Nerdminerrace.Format.time(@fetched_at)}.</span>
    </p>
    """
  end
end
