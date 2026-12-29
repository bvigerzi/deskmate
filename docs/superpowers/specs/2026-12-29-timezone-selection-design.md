# Managing time zones in the to-do view

Approved in conversation on 2026-12-29.

## Goal

Add and delete time zones without leaving the to-do view. Each time zone can be highlighted. Adding is a search that narrows as you type, and Local can never be deleted.

## Not included

Reordering or renaming time zones, changing how the `timezone` commands behave, and finding cities the system time zone list does not name.

## Approaches

How the highlight reaches the time zones:

- **Up from the first item continues into them (chosen).** No new key, and it matches the layout on screen. From deep in a long list it takes more presses.
- **Tab switches between the two areas.** Quicker from a long list, but one more key to learn and show.

How a new time zone is named:

- **A search that lists matches as you type (chosen by the user).** Only real places can be picked, so there are no wrong names to correct.
- **Typing a full name and pressing Enter.** Simpler, but a wrong name or a country with several times ends in an error.

What the search looks through:

- **The system time zone list (chosen).** 418 places in 249 countries, already used by the commands, and nothing to maintain. It has only one or a few cities per time zone: Melbourne and New York are there, Seattle and Mumbai are not.
- **A bundled city list.** Would find most cities, but adds data to ship and keep up to date.

## Highlighting

- The view opens on the to-do items, even when there are none.
- Up from the first item, or from an empty list, goes to the last time zone, then up to Local. Down goes back the same way.
- Only one thing is highlighted at a time: an item or a time zone.
- When not every time zone fits, the added ones scroll to keep the highlighted one visible. The list keeps its last three rows where the window allows, as now. If there is no room for any added time zone, one row is given to the highlighted one.
- If the highlighted time zone is deleted by another command, the highlight moves to its neighbour, or to Local when none are left.

## Adding

- `a` on any time zone, including Local, opens `Add time zone:` with the matches in the list area.
- Matching ignores case, accents, apostrophes and hyphens, and looks at city, country, country code and zone name. `UTC` is included.
- A whole name or country code comes first, then names that start with the typed text, then names with a later word that starts with it, then names that contain it anywhere, then matches only in the zone name. Ties are alphabetical by city.
- Every match shows its city, its country and its current offset. Before anything is typed, every place is listed alphabetically.
- Up and Down choose a match and Enter adds it. Typing moves the choice back to the first match. Esc cancels.
- A place that is already shown, or whose country is already shown as one time, is marked `added`. Enter on it highlights the existing one and adds nothing.
- With no matches, the list area says `No match. Try a country or a larger city nearby.` and Enter does nothing.
- If the system time zone files are missing, the list area says they cannot be read and Enter does nothing.
- After adding, the new time zone is highlighted. It gets the same name the `timezone add` command would give it: the country when it has one time, otherwise the city.

## Deleting

- `d` on an added time zone asks `Delete Japan?  y yes   n no`.
- On Local, `d` does nothing and its hint is not shown.

## Other keys

- Space and Enter do nothing on a time zone. Left and Right still change the day.
- On an item, or in an empty list, every key works as it does now.
- Time zones can be added and deleted while a past day is shown, because they do not belong to a day.
- The hints at the bottom follow the highlight, and fit at 40 columns.

## Data

`timezones.json` does not change. Saving uses the same locking as the commands, and an unreadable file is reported and never overwritten.

## Checking

Tests cover each rule above, and the real program is driven in a terminal at 40 and 120 columns. `REQUIREMENTS.md` gains a line for each of highlighting, adding and deleting. T6 changes from hiding time zones that do not fit to scrolling them.
