# To-do Sub-categories Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let an item sit in an optional sub-category of its category, in the data file, the text commands and the interactive view.

**Architecture:** Sub-categories are records stored inside their category, so a third level cannot be represented. Items keep `category_id` and gain `subcategory_id`. Grouping stays in `TodoList.groups_for`, which both the text output and the interactive view already use.

**Tech Stack:** Blood 0.0.26, with the `tui`, `terminal` and `cli` packages already in use. No new dependencies.

**Spec:** `docs/superpowers/specs/2026-12-29-todo-subcategories-design.md`

## Global Constraints

- Never run `git commit`, `git push` or `git init`. The user reviews and commits, so tasks have no commit step.
- No code comments. No single-letter or unclear names.
- `FORMAT_VERSION` stays at 1, and files from before sub-categories load.
- User-facing text says "sub-category". Code and the option name use `subcategory`.
- Run `export PATH="$HOME/.blood/bin:$PATH"` first if `blood` is not found.
- Baseline before Task 1: `blood test` reports `passed=69 failed=0`.
- Manual checks set `XDG_DATA_HOME` to a scratch directory, never the user's real data.

## Review Focus

1. Typing the title of an existing category under `+ New category` should offer that category's sub-categories (Task 4).
2. Esc from the sub-category step after typing a new category should return to that typed title, not a blank field (Task 4).
3. Equal sub-category titles in two categories should stay separate when one is removed (Task 1).
4. On the smallest list (3 rows), a selected item below a line, a category title and a sub-category title should still be visible (Task 3).
5. `--category " " --subcategory Website` should fail and save nothing, while a blank `--subcategory` alone should be accepted (Task 2).

---

### Task 1: Data model and storage

**Files:**
- Modify: `todo/model.blood`, `todo/store.blood`
- Modify callers so everything compiles: `todo/commands.blood`, `todo/screen.blood`
- Test: `todo/model_tests.blood`, `todo/store_tests.blood`, `todo/screen_tests.blood`

**Interfaces (produces):**

```blood
pub struct Subcategory { pub id: str, pub title: str }
pub enum SubcategoryChoice { Unspecified, Existing { id: str }, Titled { title: str } }
pub struct ItemSubgroup { pub title: str, pub items: Vec<TodoItem> }

Category.subcategories: Vec<Subcategory> = []
TodoItem.subcategory_id: Option<str>
ItemGroup.subgroups: Vec<ItemSubgroup>
TodoError.UnknownSubcategory
TodoError.SubcategoryWithoutCategory

pub fn find_titled(categories: Vec<Category>, title: str) -> Option<Category>
pub fn TodoList.subcategory_of(list: TodoList, item: TodoItem) -> Option<Subcategory>
pub fn TodoList.add(mut list: TodoList, text: str, category: CategoryChoice, subcategory: SubcategoryChoice, today: str) -> TodoItem

TodoChange.Add { text: str, category: CategoryChoice, subcategory: SubcategoryChoice }
ChangedItem.subcategory: Option<Subcategory>
```

`Subcategory` derives `Eq, Show, std.Json` like `Category`. `ItemGroup.items` holds only the category's own items.

- [ ] **Step 1: Adapt existing tests.** Pass `.Unspecified` to each `list.add` call, and `subcategory: .Unspecified` in each `TodoChange.Add`.

- [ ] **Step 2: Write the failing model tests**

```blood
priv fn add_nested(mut list: TodoList, text: str, title: str, subtitle: str) -> TodoItem needs { std.sys.Random } fails { TodoError } {
    list.add(text, .Titled { title: title.clone() }, .Titled { title: subtitle.clone() }, MONDAY)?
}

test "a new sub-category gets a uuid inside its category" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let item = add_nested(mut list, "Footer", "Work", "  Website\x1b[31m ")?
        let subcategory = list.categories[0].subcategories[0].clone()
        assert subcategory.title == "Website"
        assert std.Uuid.parse(subcategory.id)?.version() == 4
        assert (item.category_id ?? "") == list.categories[0].id
        assert (item.subcategory_id ?? "") == subcategory.id
    }
}

test "sub-category titles match without regard to case within one category only" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let first = add_nested(mut list, "One", "Work", "Büro")?
        let second = add_nested(mut list, "Two", "Work", "BÜRO")?
        let elsewhere = add_nested(mut list, "Three", "Home", "Büro")?
        assert first.subcategory_id == second.subcategory_id
        assert first.subcategory_id != elsewhere.subcategory_id
        assert list.categories[0].subcategories.len() == 1 && list.categories[1].subcategories.len() == 1
    }
}

test "a blank sub-category title means none" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        assert add_nested(mut list, "One", "Work", " \n ")?.subcategory_id.is_none()
        assert add_nested(mut list, "Two", " ", " ")?.category_id.is_none()
        assert list.categories.len() == 1 && list.categories[0].subcategories.is_empty()
    }
}

test "a sub-category needs a category" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        assert match (try add_nested(mut list, "One", " ", "Website")) { .Err(error) => error == TodoError.SubcategoryWithoutCategory, .Ok(_) => false }
        assert list.items.is_empty() && list.categories.is_empty()
    }
}

test "an existing sub-category must belong to the chosen category" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let work = add_nested(mut list, "One", "Work", "Website")?
        let home = add_titled(mut list, "Two", "Home")?
        let website = work.subcategory_id ?? ""
        let reused = list.add("Three", .Existing { id: work.category_id ?? "" }, .Existing { id: website.clone() }, MONDAY)?
        assert reused.subcategory_id == work.subcategory_id
        assert match (try list.add("Four", .Existing { id: home.category_id ?? "" }, .Existing { id: website }, MONDAY)) { .Err(error) => error == TodoError.UnknownSubcategory, .Ok(_) => false }
        assert list.items.len() == 3
    }
}

test "a group lists its own items before its sub-categories" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let _ = add_nested(mut list, "Footer", "Work", "Website")?
        let _ = add_nested(mut list, "Payroll", "Work", "Finance")?
        let _ = add_titled(mut list, "Report", "Work")?
        let groups = list.groups_for(MONDAY)
        assert groups.len() == 1 && groups[0].items.len() == 1 && groups[0].items[0].text == "Report"
        assert groups[0].subgroups.len() == 2
        assert groups[0].subgroups[0].title == "Website" && groups[0].subgroups[0].items[0].text == "Footer"
        assert groups[0].subgroups[1].title == "Finance"
    }
}

test "a group appears when all its items are in sub-categories" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let _ = add_nested(mut list, "Footer", "Work", "Website")?
        let groups = list.groups_for(MONDAY)
        assert groups.len() == 1 && groups[0].items.is_empty() && groups[0].subgroups.len() == 1
    }
}

test "an item with a missing sub-category record is shown under its category" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let _ = add_nested(mut list, "Footer", "Work", "Website")?
        list.categories[0].subcategories = []
        let groups = list.groups_for(MONDAY)
        assert groups.len() == 1 && groups[0].items.len() == 1 && groups[0].subgroups.is_empty()
    }
}

test "pruning removes only the unused sub-category" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let work = add_nested(mut list, "One", "Work", "Website")?
        let _ = add_titled(mut list, "Two", "Work")?
        let home = add_nested(mut list, "Three", "Home", "Website")?
        let _ = list.set_done(home.id, true, MONDAY)?
        let _ = list.remove(work.id)?
        list.prune_categories()
        assert list.categories.len() == 2
        assert list.categories[0].subcategories.is_empty() && list.categories[1].subcategories.len() == 1
    }
}

test "categories are found by cleaned title without regard to case" {
    provide { std.sys.Random.Live } {
        let list = TodoList.new()
        let item = add_titled(mut list, "One", "Work")?
        let found = find_titled(list.categories, " WORK ")
        assert match found { .Some(category) => category.id == (item.category_id ?? ""), .None => false }
        assert find_titled(list.categories, "Home").is_none()
    }
}
```

- [ ] **Step 3: Write the failing store test**

```blood
test "a file without sub-categories loads and accepts one" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        let older = "{\"version\":1,\"next_id\":2,\"categories\":[{\"id\":\"work-id\",\"title\":\"Work\"}],\"items\":[{\"id\":1,\"text\":\"Old\",\"created_on\":\"1970-01-01\",\"completed_on\":null,\"category_id\":\"work-id\"}]}"
        std.sys.Fs.make_dir_all("/data/deskmate")?
        std.sys.write_text(DATA_PATH, older)?
        assert load_list(DATA_PATH)?.categories[0].subcategories.is_empty()
        let added = change_list(DATA_PATH, .Add { text: "New", category: .Existing { id: "work-id" }, subcategory: .Titled { title: "Website" } })?
        assert added.subcategory.is_some()
        let reloaded = load_list(DATA_PATH)?
        assert reloaded.version == 1 && reloaded.categories[0].subcategories.len() == 1
        assert change_list(DATA_PATH, .Remove { id: added.item.id })?.subcategory.is_some()
        assert load_list(DATA_PATH)?.categories[0].subcategories.is_empty()
    }
}
```

- [ ] **Step 4: Run `blood test`.** Expected: refused or failing on the missing names.

- [ ] **Step 5: Implement the interface above.**
  - Resolve the category first, then the sub-category within it. With no category, `.Unspecified` or a blank title gives none, and any other choice fails with `.SubcategoryWithoutCategory`.
  - An `.Existing` id not in the chosen category fails with `.UnknownSubcategory`.
  - `resolve_category` uses `find_titled` in place of its own title loop.
  - `prune_categories` also drops sub-categories that no item in that category uses.
  - `change_list` reads the sub-category before pruning, as it does the category.
  - Messages: `"that sub-category no longer exists"` and `"a sub-category needs a category"`.
  - `commands.blood` and `screen.blood` pass `.Unspecified` for now.

- [ ] **Step 6: Run `blood test`.** Expected: `failed=0 refused=0`.

---

### Task 2: Text commands and JSON

**Files:**
- Modify: `todo/output.blood`, `todo/commands.blood`
- Test: `todo/commands_tests.blood`

**Interfaces:**
- Consumes: `ItemGroup.subgroups`, `ChangedItem.subcategory`, `TodoList.subcategory_of`, `SubcategoryChoice`.
- Produces: `TodoAction.Add { text, category, subcategory: Option<str>, json }`, with the field directly after `category`.

- [ ] **Step 1: Adapt existing tests.** Add `subcategory: .None` to each `TodoAction.Add`. In exact JSON expectations, `"category":null` becomes `"category":null,"subcategory":null`. In "json items carry the category id and title", `expected` ends with `\"title\":\"Work\"},\"subcategory\":null}`.

- [ ] **Step 2: Write the failing tests**

```blood
test "the view shows sub-categories under their category" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live, std.sys.Env.Test, std.sys.Stdio.Capture } {
        std.sys.Env.Test.set("HOME", "/home/ana")
        let added = run_captured(.Add { text: ["Footer"], category: .Some("Work"), subcategory: .Some("Website"), json: false })?
        assert added.output == "1 [ ] Footer (category Work, sub-category Website)\n"
        let _ = run_captured(.Add { text: ["Report"], category: .Some("Work"), subcategory: .None, json: false })?
        let _ = run_captured(.Add { text: ["Paint"], category: .Some("Home"), subcategory: .None, json: false })?
        assert run_captured(.View { json: false })?.output == "1970-01-01 Thursday\nWork\n2 [ ] Report\n  Website\n1 [ ] Footer\n---\nHome\n3 [ ] Paint\n"
    }
}

test "json items carry the sub-category id and title" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live, std.sys.Env.Test, std.sys.Stdio.Capture } {
        std.sys.Env.Test.set("HOME", "/home/ana")
        let added = run_captured(.Add { text: ["Footer"], category: .Some("Work"), subcategory: .Some("Website"), json: true })?.output
        let category = load_list(data_path()?)?.categories[0].clone()
        let expected = "\"category\":{\"id\":\"${category.id}\",\"title\":\"Work\"},\"subcategory\":{\"id\":\"${category.subcategories[0].id}\",\"title\":\"Website\"}}"
        assert added.contains(expected)
        assert run_captured(.View { json: true })?.output.contains(expected)
    }
}

test "a sub-category without a category is an error and saves nothing" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live, std.sys.Env.Test, std.sys.Stdio.Capture } {
        std.sys.Env.Test.set("HOME", "/home/ana")
        let missing = run_captured(.Add { text: ["Footer"], category: .None, subcategory: .Some("Website"), json: false })?
        assert missing.status == 1 && missing.output == "" && missing.error_output.contains("a sub-category needs a category")
        let blank = run_captured(.Add { text: ["Footer"], category: .Some(" "), subcategory: .Some("Website"), json: false })?
        assert blank.status == 1 && blank.error_output.contains("a sub-category needs a category")
        assert load_list(data_path()?)?.items.is_empty()
        assert run_captured(.Add { text: ["Footer"], category: .None, subcategory: .Some(" "), json: false })?.status == 0
    }
}

test "the sub-category option parses" {
    assert cli.parse<TodoAction>(["add", "Footer", "--category", "Work", "--subcategory", "Website"])? == TodoAction.Add { text: ["Footer"], category: .Some("Work"), subcategory: .Some("Website"), json: false }
}
```

- [ ] **Step 3: Run `blood test`.** Expected: refused or failing on the new field.

- [ ] **Step 4: Implement.**
  - Option help: `"Sub-category title within the category, created if it is new"`, value name `TITLE`. It maps to `.Titled { title: subcategory.clone() ?? "" }`.
  - Add `priv struct CategoryReport { id: str, title: str }` to `output.blood` and use it for the `category` value, so stored sub-categories do not leak into it. `ItemReport.subcategory: Option<Subcategory>` comes last.
  - `day_text` prints a sub-category title with two leading spaces and its items without indentation.

- [ ] **Step 5: Run `blood test`.** Expected: `failed=0 refused=0`.

---

### Task 3: Showing sub-categories in the interactive view

**Files:**
- Modify: `todo/screen.blood`
- Test: `todo/screen_tests.blood`

**Interfaces:**
- Consumes: `ItemGroup.subgroups`, `TodoChange.Add.subcategory`.
- Produces: `ScreenRow.Subheading { title: str }`; test helper `add_to_subcategory(text: str, title: str, subtitle: str)`.

- [ ] **Step 1: Write the failing tests**

```blood
priv fn add_to_subcategory(text: str, title: str, subtitle: str) needs { std.sys.Fs, std.sys.Clock, std.sys.Random } fails { TodoError } {
    let _ = change_list(SCREEN_PATH, .Add { text: text.clone(), category: .Titled { title: title.clone() }, subcategory: .Titled { title: subtitle.clone() } })?
}

test "sub-categories are indented under their category without extra lines" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        add_to_subcategory("Footer", "Work", "Website")?
        add_to_category("Report", "Work")?
        add_to_category("Paint", "Home")?
        let state = screen_with([])?
        for columns in [40, 120] {
            let app = tui.TestApp.new<ScreenMessage>(columns, 14)
            app.draw { mut view => draw_screen(mut state, mut view) }
            assert app.row(2).starts_with("   Work")
            assert app.row(3).contains("☐ Report")
            assert app.row(4).starts_with("     Website")
            assert app.row(5).contains("☐ Footer")
            assert app.row(6).contains("───")
            assert app.row(7).starts_with("   Home")
        }
    }
}

test "arrow keys skip sub-category titles and the smallest list keeps the selection visible" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        add_to_category("Paint", "Home")?
        add_to_subcategory("Footer", "Work", "Website")?
        let state = screen_with([])?
        assert state.selected_id == 1
        let _ = press(mut state, terminal.KEY_DOWN)
        assert state.selected_id == 2
        let bottom = rendered(mut state, 40, 7)
        assert bottom.contains("› ☐ Footer") && bottom.contains("Website")
        let _ = press(mut state, terminal.KEY_UP)
        assert rendered(mut state, 40, 7).contains("› ☐ Paint")
    }
}
```

- [ ] **Step 2: Run `blood test`.** Expected: both fail because no sub-category title is drawn.

- [ ] **Step 3: Implement.** `arrange_groups` adds each group's own items, then a `.Subheading` and items per subgroup. Sub-category titles are drawn with four leading spaces and in bold, and category titles keep two.

- [ ] **Step 4: Run `blood test`.** Expected: `failed=0 refused=0`.

---

### Task 4: Choosing a sub-category while adding

**Files:**
- Modify: `todo/screen.blood`
- Test: `todo/screen_tests.blood`

**Interfaces:**
- Consumes: `find_titled`, `SubcategoryChoice`, `add_to_subcategory`.
- Produces: `ScreenMode.ChoosingSubcategory`, `ScreenMode.NamingSubcategory`; `ScreenState` fields `chosen_category: CategoryChoice`, `was_category_named: bool`, `subcategory_cursor: CategoryCursor`, `subcategory_input: tui.TextInputState`.

- [ ] **Step 1: Adapt existing tests.** These now need one more `press(mut state, terminal.KEY_ENTER)` to skip the blank sub-category field before the item is saved: "pasted text reaches the input", "the first category is typed and shown as a bold title", "an existing category can be selected", "a new category can be added beside existing ones", "the highlighted category stays put when others change the list". "adding saves on enter…" and "no category is preselected…" must pass unchanged, because no category still saves immediately.

- [ ] **Step 2: Write the failing tests**

```blood
test "a sub-category can be typed for a new category" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        let state = screen_with([])?
        start_item(mut state, "Footer")
        type_text(mut state, "Work")
        let _ = press(mut state, terminal.KEY_ENTER)
        assert load_list(SCREEN_PATH)?.categories.is_empty()
        assert rendered(mut state, 40, 12).contains("Sub-category (optional): ")
        type_text(mut state, "Website")
        let _ = press(mut state, terminal.KEY_ENTER)
        let list = load_list(SCREEN_PATH)?
        assert list.categories[0].title == "Work" && list.categories[0].subcategories[0].title == "Website"
        assert (list.items[0].subcategory_id ?? "") == list.categories[0].subcategories[0].id
        assert state.mode is .Browsing && state.selected_id == 1
    }
}

test "existing sub-categories are offered with none preselected" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        add_to_subcategory("Footer", "Work", "Website")?
        let state = screen_with([])?
        start_item(mut state, "Report")
        let _ = press(mut state, terminal.KEY_DOWN)
        let _ = press(mut state, terminal.KEY_ENTER)
        let options = rendered(mut state, 40, 12)
        assert options.contains("› No sub-category") && options.contains("  Website") && options.contains("+ New sub-category")
        assert options.contains("Sub-category for: Report")
        let _ = press(mut state, terminal.KEY_ENTER)
        let list = load_list(SCREEN_PATH)?
        assert list.items[1].category_id == list.items[0].category_id && list.items[1].subcategory_id.is_none()
    }
}

test "an existing or a new sub-category can be selected" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        add_to_subcategory("Footer", "Work", "Website")?
        let state = screen_with([])?
        start_item(mut state, "Header")
        for code in [terminal.KEY_DOWN, terminal.KEY_ENTER, terminal.KEY_DOWN, terminal.KEY_ENTER] { let _ = press(mut state, code) }
        start_item(mut state, "Payroll")
        for code in [terminal.KEY_DOWN, terminal.KEY_ENTER, terminal.KEY_DOWN, terminal.KEY_DOWN, terminal.KEY_ENTER, terminal.KEY_ENTER] { let _ = press(mut state, code) }
        assert state.mode is .ChoosingSubcategory
        let _ = press(mut state, terminal.KEY_ENTER)
        type_text(mut state, "Finance")
        let _ = press(mut state, terminal.KEY_ENTER)
        let list = load_list(SCREEN_PATH)?
        assert list.items[1].subcategory_id == list.items[0].subcategory_id
        assert list.categories[0].subcategories.len() == 2
        assert (list.items[2].subcategory_id ?? "") == list.categories[0].subcategories[1].id
    }
}

test "typing an existing category title offers its sub-categories" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        add_to_subcategory("Footer", "Work", "Website")?
        let state = screen_with([])?
        start_item(mut state, "Header")
        for code in [terminal.KEY_DOWN, terminal.KEY_DOWN, terminal.KEY_ENTER] { let _ = press(mut state, code) }
        type_text(mut state, "work")
        let _ = press(mut state, terminal.KEY_ENTER)
        assert state.mode is .ChoosingSubcategory
        assert rendered(mut state, 40, 12).contains("Website")
    }
}

test "escape from the sub-category step returns to where the category was picked" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        let state = screen_with([])?
        start_item(mut state, "Footer")
        type_text(mut state, "Work")
        let _ = press(mut state, terminal.KEY_ENTER)
        let _ = press(mut state, terminal.KEY_ESCAPE)
        assert state.mode is .NamingCategory && state.category_input.text() == "Work"
        add_to_subcategory("Header", "Home", "Garden")?
        let second = screen_with([])?
        start_item(mut second, "Paint")
        for code in [terminal.KEY_DOWN, terminal.KEY_ENTER, terminal.KEY_DOWN, terminal.KEY_DOWN, terminal.KEY_ENTER] { let _ = press(mut second, code) }
        assert second.mode is .NamingSubcategory
        let _ = press(mut second, terminal.KEY_ESCAPE)
        assert second.mode is .ChoosingSubcategory
        let _ = press(mut second, terminal.KEY_ESCAPE)
        assert second.mode is .ChoosingCategory
        assert load_list(SCREEN_PATH)?.items.len() == 1
    }
}

test "pasted text reaches the sub-category input" {
    provide { std.sys.MemFs, std.sys.Clock.Test, std.sys.Random.Live } {
        let state = screen_with([])?
        start_item(mut state, "Footer")
        type_text(mut state, "Work")
        let _ = press(mut state, terminal.KEY_ENTER)
        let _ = handle_event(mut state, .Paste { span: std.bytes.Span { off: 1, len: 7 } }, b"-Website-")
        let _ = press(mut state, terminal.KEY_ENTER)
        assert load_list(SCREEN_PATH)?.categories[0].subcategories[0].title == "Website"
    }
}
```

- [ ] **Step 3: Run `blood test`.** Expected: refused on the new modes.

- [ ] **Step 4: Implement.**
  - Choosing or naming a category stores `chosen_category` and starts the sub-category step. A named title that `find_titled` matches is stored as `.Existing`. No category, or a blank title when no categories exist, saves immediately.
  - The step opens `ChoosingSubcategory` when the chosen category in `state.categories` has sub-categories, and otherwise `NamingSubcategory` with a cleared input.
  - A blank submit in `NamingSubcategory` returns to `ChoosingSubcategory` when there are options, and otherwise saves with `.Unspecified`.
  - Esc from the first sub-category screen goes to `NamingCategory` when `was_category_named`, without clearing its input, and otherwise to `ChoosingCategory`.
  - `cursor_index`, `cursor_at` and the option drawing take the list of options as parameters so both steps share them.
  - Labels: `Sub-category for: `, `No sub-category`, `+ New sub-category`, `Sub-category (optional): ` without options, `New sub-category: ` with them. Hints match the category steps, except that `NamingCategory` now reads `enter next   esc back`.

- [ ] **Step 5: Run `blood test`.** Expected: `failed=0 refused=0`.

---

### Task 5: Requirements and checks in a real terminal

**Files:**
- Modify: `REQUIREMENTS.md`

- [ ] **Step 1: Add this section after Categories, unticked.** In "Later", change the renaming line to `Renaming categories and sub-categories, and moving items between them`.

```markdown
## Sub-categories

- [ ] S1. An item in a category can have a sub-category. It is always optional, and there is no third level.
- [ ] S2. After a category is picked, adding offers no sub-category, each existing one, or a new one. When none exist, it offers an optional title, where blank means none. Esc goes back one step.
- [ ] S3. A category's own items come first, then each sub-category under an indented title. Lines separate categories only.
- [ ] S4. Each sub-category has a UUID and belongs to one category. Titles match without regard to case within that category.
- [ ] S5. A sub-category is removed when its last item is deleted.
- [ ] S6. `todo add --category <title> --subcategory <title>` sets both, and `--subcategory` without a category is an error. `--json` includes the sub-category ID and title.
- [ ] S7. Data files from before sub-categories still load, and the format version stays at 1.
```

- [ ] **Step 2: Run `blood check`, `blood lint`, `blood test` and `./build.sh`.** Expected: no errors or new lint findings, `failed=0`, and a fresh `build/deskmate`.

- [ ] **Step 3: Check `build/deskmate` in a real pseudo-terminal at 40 and 120 columns.** This is a native terminal program, so it replaces the browser and Playwright steps in `CLAUDE.md`. Add an item with a new category and sub-category, add another by choosing both, step back with Esc, delete the last item of a sub-category, and quit. Confirm the layout, the saved file and a usable terminal afterwards.

- [ ] **Step 4: Check the commands against the same scratch data.** Run S6's add, the error case (exit code 1, stderr only), `todo view` and `todo view --json`.

- [ ] **Step 5: Tick each S requirement that passed and report the results with the changed files.**
