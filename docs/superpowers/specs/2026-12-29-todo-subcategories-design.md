# To-do sub-categories

Approved in conversation on 2026-12-29. Builds on `2026-12-29-todo-categories-design.md`.

## Goal

Split a large strand of work into parts without turning it into several unrelated categories. An item sits in no category, in a category, or in a sub-category of it. Nothing goes deeper.

## Not included

Renaming sub-categories and moving items between them. The data model must make them possible without another format change.

## Approaches

How a sub-category is picked in the interactive view:

- **An extra step after the category (chosen).** Matches the current flow. Costs one more Enter for every categorised item.
- **One indented list of categories and sub-categories.** Fewer steps, but a long list with a "new sub-category" row under every category.

How the two levels are stored:

- **Sub-categories inside their category record (chosen).** A third level cannot be represented, so no depth check is needed.
- **A parent link on each category.** Allows any depth, so every load and change would have to check for deeper levels and cycles.

## Data

- A category gains `subcategories`, a list of `{ id, title }`, where `id` is a UUID v4. A sub-category has no list of its own.
- An item gains an optional `subcategory_id` and keeps its `category_id`.
- The format version stays at 1. Files from before sub-categories load with none.
- Titles are cleaned like category titles and matched without regard to case within one category. The same title under two categories makes two separate sub-categories.
- A blank title means no sub-category.
- A sub-category is removed when its last item is deleted. Completed items keep it.
- An item whose sub-category record is missing from its category is shown directly under the category.

## Adding in the interactive view

1. Type the text, then choose or name a category as before. Choosing no category saves immediately.
2. When the category has sub-categories: choose `No sub-category` (preselected), an existing one, or `+ New sub-category`. When it has none, including a category just named: an optional title field, where blank means none.
3. Esc goes back one step and keeps what was entered.
4. Nothing is saved until the last step, so cancelling leaves no empty category behind.
5. If the chosen category or sub-category disappears before the item is saved, the view returns to the category step, says why, and keeps the item text and any typed category title.

## Display

- A category's own items come first, then its sub-categories in creation order, each under an indented title.
- Horizontal lines separate categories only. Only items can be selected.
- A category title is shown even when all its visible items are in sub-categories.
- `todo view` uses the same grouping with no escape codes.

## Commands

- `todo add --category <title> --subcategory <title>` reuses or creates both.
- A non-blank `--subcategory` without a category is an error on stderr with a non-zero exit code, and nothing is saved.
- JSON items gain `subcategory`, either `null` or `{ id, title }`. The existing `category` value keeps its `{ id, title }` shape.
