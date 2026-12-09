# Landing page

The landing page is the entry to a series. It uses the shared top bar from the [general requirements](general-non-functional-requirements.md), and the current-race theme: the background image fills the screen behind the pull-down, and the current-race tracks play when sound is on.

## Series control

A single glass button sits in the center of the page. It has two lines:

```text
series: Pocket Miner Serie A
loaded
```

- Line one names the class: `series: ` followed by the series name and class letter. For the first class that line is `series: Pocket Miner Serie A`.
- Line two is the status `loaded` once that class is ready to open.

Activating the button enters that class. The current race page is the destination.

When more than one class has miners, the center shows one glass button for each class: `series: Pocket Miner Serie A`, `series: Pocket Miner Serie B`, and so on, each with `loaded` on the second line. A series with no miners has no button. The classes are defined in [series and class management](series-and-classes.md).

## Version

The application version is shown at the bottom center of the page, for example `0.1.1`.

The text is the running application version (`major.minor.patch`), the same value the release is built with. It is not a hardcoded label.
