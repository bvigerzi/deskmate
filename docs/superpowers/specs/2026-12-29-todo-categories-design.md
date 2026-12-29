# To-do categories

Approved in conversation on 2026-12-29, with the change that categories are records with a UUID so they can be edited later.

## Goal

Keep different strands of work apart at a glance. A new item can carry an optional category, and the list is grouped by category.

## Not included

Renaming a category, moving an item to another category, and editing items. The data model must make them possible without another format change.

## Approaches

- **Title stored on each item.** Smallest change, but a rename must rewrite every item and nothing identifies a category.
- **Category records with a UUID, linked from items (chosen).** A rename changes one record and every link survives it.

## Data

- `categories` holds `{ id, title }`, where `id` is a UUID v4. An item has an optional `category_id`.
- The format version stays at 1 because nothing has been released. Files from before categories load with none.
- Titles are cleaned like item text and matched without regard to case. A blank title means no category.
- A category is removed when its last item is deleted. Completed items keep it.
- An item whose category record is missing is shown without a category.

## Adding in the interactive view

1. Type the text and press Enter. Blank text cancels.
2. With existing categories: choose `No category` (preselected), an existing one, or `+ New category`. Without any: an optional title field, where blank means none.
3. Esc goes back one step.

## Display

- Items without a category come first, with no title. Categories follow in creation order.
- Titles are bold and groups are separated by horizontal lines. Only items can be selected.
- `todo view` uses the same grouping with `---` lines and no escape codes.
- `todo add --category <title>` reuses or creates a category. JSON items gain `category`, either `null` or `{ id, title }`.
