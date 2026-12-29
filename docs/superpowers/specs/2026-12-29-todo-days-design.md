# To-do days

Approved in conversation on 2026-12-29.

## Goal

Plan ahead and look back without leaving the to-do screen. Left and Right move between days, today is clearly labelled, past days are a read-only record, and unticked items carry forward.

## Not included

Choosing a day in the text commands, jumping straight to a date, moving an item to another day, and keeping a record of deleted items. Deleting an item also removes it from past days.

## Approaches

What ticking an item on a future day does:

- **Count it as done today (chosen).** The record stays truthful. The item leaves the future day and shows as ticked under today.
- **Block it.** Only adding and deleting would work on future days, so an item planned for Friday could not be ticked early.

How a planned day is stored:

- **An optional `planned_for` date on the item (chosen).** `created_on` stays the day the item was added. Existing files load unchanged.
- **A future `created_on`.** No new field, but the recorded date would be wrong.

## Data

- An item gains an optional `planned_for` date, set only when it is added on a future day. The format version stays at 1.
- An item starts on `planned_for`, or on `created_on` when that is missing. If it is completed before it starts, it starts on the day it was completed.
- A day shows every item that has started by then and was not completed before it.
- An item completed after the day shown appears unticked on that day.

## Moving

- Left and Right move one day while browsing. In text inputs they still move the cursor.
- Back stops at the earliest day any item starts, or today if that is earlier. Forward has no limit.
- The screen opens on today. While it shows today it follows midnight. Otherwise it stays on its day.

## Display

- The top line shows the day on screen, then `Today` on today, `Read-only` on a past day, and nothing on a future day. The year is added when it is not the current one.
- The clocks always show the current time. When the top line is too narrow, the `Local` label gives way before the day does.
- "since" shows the day an item started when that is not the day on screen.

## Editing

- Today works as before.
- On a future day, adding plans the item for that day, ticking completes it today, and deleting works as usual.
- On a past day, adding, ticking and deleting do nothing, and their key hints are hidden. Up and Down still scroll.
- If midnight turns the day on screen into a past day during an add or a delete confirmation, nothing is saved or deleted, and the view says that past days are read-only.

## Commands

- `todo view` and `todo add` work on today. Planned items stay hidden until their day.
- `done`, `undone` and `remove` take any item ID, including planned ones.
- JSON items gain `planned_for`, either `null` or a date.
