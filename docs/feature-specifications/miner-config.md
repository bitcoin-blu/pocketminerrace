# Miner config

Miner config is split into two columns. It uses the shared pull-down from the [general requirements](general-non-functional-requirements.md), and the miner-config theme. That theme's background image fills the screen behind the pull-down. Its sound is separate from the current-race theme.

## Open

The miner-config icon does not open the editor directly. It asks for a source address and, when that miner already has a password, the password. A button opens the config. A miner with no password opens with the source address alone.

## Team config, left

The left column edits the team. Several miners can share one team.

- The team logo is a 20 × 20 pixel image, the same image the timing tower shows.
- The editor sets the colour of each pixel. A pixel can be left empty.
- There is no file upload. The logo is only what is drawn in the grid.
- The current logo is visible while it is edited, and saving keeps that pixel image as the team logo.
- The team name is editable. It starts as BBLU.
- The config where the team is created first is the only one that can edit the team name and the team image.
- That config can add another source address to the team. The added miner shares the team name and the team image, and cannot edit them.

Until a team image is saved, the image is a 20 × 20 pixel drawing of the BBLU logo, and the team name is BBLU. The editor starts from that drawing and that name.

## Miner config, right

The right column edits the miner. The miner name is editable. It starts as the last 5 characters of the source address.

### Car

The car is a top-down pixel bitmap. Twenty-two are cut from [the livery sheet](images/car-liveries.jpg). Twenty-two more use those same shapes in further colour combinations. The miner picks one of those bitmaps. The page shows the chosen car, and the image updates when another bitmap is selected. Until a car is saved, the image is a soft grayscale car.

<img src="images/car-liveries.jpg" alt="Twenty-two liveries of the same pixel car" width="360">

### Sound and effects

The config screen shows a setting to play background music. The setting belongs to this browser, not to a miner. It can be changed whether or not a password is set. When it is off, no track plays.

When it is on, the tracks in `priv/static/sounds/` play. The track follows the theme. On this screen the miner-config theme loops `vintage_menu.mp3`. On the current-race theme the tracks play in this order, fading from one into the next and then looping:

1. `pure_raceway_bpm160.mp3`
2. `racing_game_title_bpm140.mp3`
3. `darkness_road_bpm165.ogg`

### Password

The password is extra protection. The name, team, and car are editable after the source address opens the config, whether or not a password is set. When a password is already stored, the open step asks for it.

- Set stores a password. The next open asks for it.
- Reset clears the password. The next open needs only the source address.

The password is not shown back in full after it is saved.
