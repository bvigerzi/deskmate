# Time Zone Selection Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Highlight, add and delete time zones inside the to-do view, with a search that narrows as you type.

**Architecture:** `timezone/search.blood` turns the system tables into searchable options and ranks them, with no knowledge of the screen. The screen gains a focus (items, Local or one clock, tracked by zone) and two modes. Changes go through the existing `change_places`, so naming and locking match the commands.

**Tech Stack:** Blood 0.0.26 with the packages already in use.

**Spec:** `docs/superpowers/specs/2026-12-29-timezone-selection-design.md`

## Global Constraints

- Never run `git commit`, `git push` or `git init`. The user reviews and commits.
- No code comments. No single-letter or unclear names.
- `timezones.json` and the `timezone` commands do not change.
- Run `export PATH="$HOME/.blood/bin:$PATH"` first. Baseline: `blood test` reports `passed=112 failed=0`.
- Manual checks set `XDG_DATA_HOME` to a scratch directory, never the user's real data.

## Review Focus

1. Typing `am` offers Amsterdam before every `America/...` zone (Task 1).
2. Typing `south korea` or `uk` finds `Korea (South)` and `Britain (UK)` (Task 1).
3. Another command deletes the highlighted clock during the delete confirmation: nothing else is deleted (Task 2).
4. `timezones.json` is unreadable when adding: the problem is shown and the file is untouched (Task 2).
5. A window too short for any clock still shows the highlighted one (Task 2).

---

### Task 1: Search

**Files:** create `timezone/search.blood` and `timezone/search_tests.blood`; `timezone/places.blood` exposes `load_countries`.

**Interfaces (produces):**

- `PlaceOption { zone: str, city: str, country: str, country_code: str, offset: str }`
- `load_options(now: std.time.Timestamp) -> Vec<PlaceOption> needs { std.sys.Fs } fails { TimezoneError }`, alphabetical by city, including UTC, leaving out zones without data
- `search_options(options: Vec<PlaceOption>, query: str) -> Vec<PlaceOption>`

Rank order: a whole name or country code, the start of a name, the start of a later word, anywhere in a name, then the zone name. Ties keep alphabetical order.

- [x] Write failing tests for the spec rules under Adding and for Review Focus 1 and 2
- [x] Implement, then run `blood test`: all pass

### Task 2: The view

**Files:** `todo/screen.blood`, `todo/screen_tests.blood`

**Interfaces (produces):**

- `ScreenFocus { Items, Local, Clock { zone: str } }` and `ScreenState.focus`
- `ScreenMode.SearchingPlaces` and `ScreenMode.ConfirmingClockDelete`

- [x] Write failing tests for the spec rules under Highlighting, Adding, Deleting and Other keys, and for Review Focus 3 to 5
- [x] Implement, then run `blood test`: all pass

### Task 3: Finish

- [x] Update `REQUIREMENTS.md`
- [x] Run `blood check`, `blood lint` and `./build.sh`
- [x] Drive the built program in tmux at 40 and 120 columns with a scratch `XDG_DATA_HOME`: search, add, highlight, delete, Local, quit
