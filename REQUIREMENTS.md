# deskmate requirements

A native work tracker with an interactive terminal view for people and plain text commands for AI tools. Written in Blood, pinned to 0.0.26.

## Commands

- [x] C1. `deskmate` alone opens the default view, which is `todo`. `deskmate todo` opens it by name.
- [x] C2. `deskmate` and `deskmate todo` print the same text as `todo view` when stdin or stdout is not a terminal.
- [x] C3. `todo view` prints today's list as plain text with no escape codes.
- [x] C4. `todo add <text>` adds an item and prints it with its ID.
- [x] C5. `todo done <id>` and `todo undone <id>` set the state and are safe to repeat.
- [x] C6. `todo remove <id>` deletes an item.
- [x] C7. `--json` on every `todo` subcommand prints structured output.
- [x] C8. Errors go to stderr with a non-zero exit code.

## Interactive view

- [x] V1. The top line shows the short day and date on the left, like `Tue, 29 Dec`, and the current time on the right, labelled like `Local (UTC+11)` with the current offset. The label shortens to `UTC+11`, or is hidden, when there is no room.
- [x] V2. Open items show an empty checkbox. Completed items show a filled checkbox and struck-through text.
- [x] V3. Up and Down move the selection, and long lists scroll to keep it visible.
- [x] V4. Space or Enter toggles the selected item.
- [x] V5. `a` opens an input. Enter continues to the category step, and Esc cancels.
- [x] V6. `d` deletes the selected item after a confirmation.
- [x] V7. `q` or Ctrl-C quits and leaves the terminal usable.
- [x] V8. The clock advances and changes made by other commands appear while the view is open.
- [x] V9. The layout works at 40 and 120 columns.

## Data

- [x] D1. Unfinished items carry over to the next day and show the date they were added.
- [x] D2. Completed items show as completed only on the day they were completed, as unticked on earlier days, and stay in the file afterwards.
- [x] D3. IDs are stable and never reused.
- [x] D4. Simultaneous changes never lose an item or repeat an ID.
- [x] D5. An unreadable data file is reported and never overwritten.
- [x] D6. Empty text is rejected. Newlines and terminal escape codes are removed from item text.
- [x] D7. Data is stored in `$XDG_DATA_HOME/deskmate/todo.json`, or under `~/.local/share` when that is unset.
- [x] D8. Saving keeps the permissions of an existing data file.
- [x] D9. If the local date moves back, items added or completed on a later date count as added or completed today.

## Categories

- [x] G1. A new item can have a category. It is always optional.
- [x] G2. When categories exist, adding offers no category, each existing one, or a new one. When none exist, it offers only a new one.
- [x] G3. Items are grouped under bold category titles, with horizontal lines between groups. Items without a category come first.
- [x] G4. Each category has a UUID, and items link to it by that UUID.
- [x] G5. Titles match without regard to case. A category is removed when its last item is deleted.
- [x] G6. `todo add --category <title>` sets the category, `todo view` groups items, and `--json` includes the category ID and title.
- [x] G7. Data files from before categories still load. The format version stays at 1 until a release needs it to change.

## Sub-categories

- [x] S1. An item in a category can have a sub-category. It is always optional, and there is no third level.
- [x] S2. After a category is picked, adding offers no sub-category, each existing one, or a new one. When none exist, it offers an optional title, where blank means none. Esc goes back one step.
- [x] S3. A category's own items come first, then each sub-category under an indented title. Lines separate categories only.
- [x] S4. Each sub-category has a UUID and belongs to one category. Titles match without regard to case within that category.
- [x] S5. A sub-category is removed when its last item is deleted.
- [x] S6. `todo add --category <title> --subcategory <title>` sets both, and `--subcategory` without a category is an error. `--json` includes the sub-category ID and title.
- [x] S7. Data files from before sub-categories still load, and the format version stays at 1.
- [x] S8. If the chosen category disappears before the item is saved, the view returns to the category step, says why, and keeps the item text.

## Days

- [x] Y1. Left and Right move between days. Back stops at the earliest day with an item, and forward has no limit.
- [x] Y2. Only today is labelled `Today`. Past days are labelled `Read-only`, and future days have no label.
- [x] Y3. Past days cannot be changed, and the hints for changing them are hidden.
- [x] Y4. Items can be added and deleted on future days. An added item stays hidden until its day.
- [x] Y5. Unticked items show on every later day until they are ticked.
- [x] Y6. Ticking an item on a future day completes it today.
- [x] Y7. The view follows midnight while it shows today, and otherwise stays on its day.
- [x] Y8. `todo view` and `todo add` work on today. `--json` includes `planned_for`.
- [x] Y9. Data files from before planned days still load, and the format version stays at 1.

## Time zones

- [x] T1. `deskmate timezone add <place>` adds a clock for a country, city or zone name. A country with several times lists the cities to choose from.
- [x] T2. `deskmate timezone delete <place>` removes a clock by its name, city or zone.
- [x] T3. `deskmate timezone` and `timezone list` print the clocks. `--json` works on `list`, `add` and `delete`.
- [x] T4. The interactive view shows each clock under the local time, labelled like `Japan (UTC+9)`, with the weekday when its date differs.
- [x] T5. Offsets and times come from the system time zone rules at the current moment, so daylight saving changes appear while the view is open.
- [x] T6. Clocks leave the last three list rows free. Those that do not fit scroll into view when highlighted, and the highlighted one is always shown.
- [x] T7. Clocks are stored in `timezones.json` beside `todo.json`. An unreadable file is reported and never overwritten.
- [x] T8. In the interactive view, Up from the first item, or from an empty list, moves through the clocks to Local, and Down returns.
- [x] T9. `a` on a clock or Local opens a search that narrows as you type, by city, country, country code or zone name. Up and Down choose, Enter adds and Esc cancels. Places that would show an existing clock are marked `added`. Accents, apostrophes and hyphens do not matter.
- [x] T10. `d` on a clock deletes it after a confirmation. Local cannot be deleted, and its delete hint is hidden.
- [x] T11. Clocks can be added and deleted while any day is shown.

## Build

- [x] B1. `./build.sh` builds the binary to `build/deskmate`. `build/` is ignored by git.

## Later

- Moving between views while deskmate is open, once there is more than one
- A configurable default view or a welcome screen
- Renaming categories and sub-categories, and moving items between them
- Native notifications on macOS and Linux
- Item editing, reordering and reminders
