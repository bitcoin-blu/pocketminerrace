# General non-functional requirements

These rules apply to every race page: landing, current race, miner config, current race statistic, winners list, and current miners. The existing pool pages stay as they are, including their routes and chrome. They do not use this race chrome.

## Glass

Race panels, the icon bar, and glass buttons are smoked navy glass. The fill is translucent navy, dark enough that the night scene does not turn the panel milky, and open enough that the background still shows through. Text on the glass is light. The blur is `blur(18px) saturate(1.35)`. A thin bright edge outlines the shape: a 1px light border and a hairline highlight along the top.

The pool pages stay outside this chrome and keep their own panels.

## Glass button style

Primary actions are glass buttons. A glass button is a translucent control in the same smoked navy glass as the panels: a dark fill, light text, a thin bright edge, a soft drop shadow, and the same background blur.

- The label stays readable on the page background.
- Hover and press states are visible: a slight lift or brightening on hover, and a pressed state on click.
- Focus is visible from the keyboard.
- Disabled buttons keep the glass shape and read as inactive.

When a control is a button (the landing series control, colour choices, password actions, pixel-editor actions), it uses the glass button style. The top menu is the icon pull-down below, not a row of text links.

## Series name

Every page shows the name of the current series in the same place. The icon menu is at the top. The series name is one line directly underneath it, aligned to the left edge. That place does not change between a wide screen, a narrow screen, or another page. The size is reduced so the line fits the width of the screen.

The name shown is the class the visitor is in. It is the series name and the class letter, such as **Pocket Miner Serie A**. How a miner is placed in a series and a class is defined in [series and class management](series-and-classes.md).

## Menu icons, top center

Every page shows the same five icons in one glass pull-down, top center, in this order from left to right. The pull-down uses the smoked navy glass of the other panels, hangs from the top edge, and is only as wide as the icons. It does not stretch across the page. The left and right edges are not vertical: the pull-down is wider at the top and narrower at the bottom. The glass sits close to the glyphs: a small margin remains between each icon and the border, on the top, the bottom, and the outer sides. The landing page is not an icon. It is the page a visitor sees before entering a series, and it still shows this pull-down.

| Order | Name | Icon | Opens |
|---|---|---|---|
| 1 | Miners & teams | <img src="icons/01-miners-teams.png" alt="Helmet" width="48"> | [Current miners](current-miners.md), the series grid |
| 2 | Current race | <img src="icons/02-current-race.png" alt="Chequered flag" width="48"> | [Current race](current-race.md), the block being mined |
| 3 | Current race statistic | <img src="icons/03-current-race-statistic.png" alt="Circuit" width="48"> | [Current race statistic](current-race-statistic.md), the progress chart |
| 4 | Winners | <img src="icons/04-winners.png" alt="Laurel and star" width="48"> | [Winners list](winners-list.md) |
| 5 | Miner configuration | <img src="icons/05-miner-configuration.png" alt="Wrench and screwdriver" width="48"> | [Miner config](miner-config.md), car and team setup |

The files live in `docs/feature-specifications/icons/`. Each one is a black glyph on a transparent background, on a shared 256×256 canvas, so the five sit at the same size in the bar. On the smoked glass the glyphs are shown light.

| File | Glyph |
|---|---|
| `icons/01-miners-teams.png` | Helmet |
| `icons/02-current-race.png` | Chequered flag |
| `icons/03-current-race-statistic.png` | Circuit |
| `icons/04-winners.png` | Laurel and star |
| `icons/05-miner-configuration.png` | Wrench and screwdriver |

Each icon has an accessible name equal to the Name column. The icon for the page the visitor is on reads as the current item. The other four stay available.

## Layout

On every screen the icon menu is the first row, centered. The series name is the second row, on one line, under the menu, in the same place on every page.

## Themes

There are two theme settings. Each one is a background image and a sound. There is no third theme.

| Theme | Screens | Background | Sound |
|---|---|---|---|
| Current race | Landing, current race, current race statistic, winners, and current miners | `priv/static/images/landing.jpg` | `pure_raceway_bpm160.mp3`, then `racing_game_title_bpm140.mp3`, then `darkness_road_bpm165.ogg`, fading and looping |
| Miner config | Miner config only | `priv/static/images/landing.jpg` | `vintage_menu.mp3`, looping |

The background image fills the screen, including the area behind the icon pull-down. The pull-down stays glass, so the image shows through it. The image does not sit in a panel below the menu.

The sound follows the theme of the screen. Changing page inside the same theme does not restart it. The track keeps playing from where it is. The track starts again only when the theme changes, or when the browser sound setting is turned on. The setting is described in [miner config](miner-config.md).

## Screens

Every page looks finished on a notebook screen, on a phone held horizontally, and on a phone held vertically. The same series name, pull-down, and page content are present in all three. Nothing is clipped, and the pull-down keeps its shape: wider at the top, narrower at the bottom, only as wide as the icons.

On a notebook the pull-down stays centered at the top and the series name stays on one line underneath it. Panels stay only as large as their content.

On a phone held horizontally the pull-down stays at the top and the series name stays on one line underneath it, in the same place as on a notebook. The height is short, so the page scrolls vertically rather than squeezing the content off the screen. The current race statistic is the exception: the chart fills the screen and that page does not scroll.

On a phone held vertically the pull-down and the series name keep that same place. A page that is two columns on a notebook, such as the current race and miner config, stacks those columns. The timing tower, the summary, the chart, and the pixel editor stay readable. The series name does not cover the icons.
