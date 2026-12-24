# Stage Select Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** A stage select screen between the title and the stages, with Magic Cliffs as its only entry.

**Architecture:** `Main` holds a list of `StageInfo` resources and the ids cleared this session. `StageSelect` shows one `StageCard` per stage and only emits signals; `Main` swaps screens.

**Tech Stack:** Godot 4.7, typed GDScript, the headless runner in `tests/`.

**Spec:** `docs/superpowers/specs/2026-12-24-sunset-harbor-design.md`

## Global Constraints

- Left and right choose, jump starts, pause goes back to the title.
- Every stage is open; finishing one returns to stage select marked CLEAR until the game closes.
- Per-player input only, no `ui_*` actions. The pause menu gains no options.

## Review Focus

- Jump still held from choosing a stage: she must not jump on arrival (choose on release).
- Clearing the same stage twice: still one CLEAR mark.
- Coming back from a stage: the cursor is on that stage.
- Restarting: the stage that was running, not the first in the list.
- Quitting a stage without finishing it: not marked CLEAR.

### Task 1: The screen

**Files:** create `scripts/levels/stage_info.gd`, `scripts/ui/stage_card.gd`, `scripts/ui/stage_select.gd`, `scenes/ui/stage_select.tscn`; modify `scripts/systems/player_input.gd`; test `tests/test_stage_select.gd`.

**Produces:**
- `StageInfo extends Resource`: `id: StringName`, `title: String`, `picture: Texture2D`, `scene: PackedScene`
- `StageSelect extends Node2D`: `signal stage_chosen(stage: StageInfo)`, `signal back_requested`, `var stages: Array[StageInfo]`, `var cleared: Array[StringName]`, `var selected: int` (wraps)
- `PlayerInput.is_left_just_pressed() -> bool`, `is_right_just_pressed() -> bool`

- [x] Write tests: moving wraps, jump chooses on release, pause emits `back_requested`, CLEAR shows only on cleared stages. Run; expect failure.
- [x] Implement until they pass.

### Task 2: The game loop

**Files:** create `assets/stages/magic_cliffs.tres` and `assets/stages/magic_cliffs.png` (a 1:1 crop of the running game); modify `scripts/main.gd`, `scenes/main.tscn`, `tests/test_menus.gd`, `tests/test_music.gd`, `README.md`.

**Produces:** `Main.stages: Array[StageInfo]`, `Main.stage: StageInfo`, `Main.cleared: Array[StringName]`, `Main.show_stage_select()`, `Main.start_stage(info: StageInfo)`.

- [x] Update the menu tests to go through stage select, and add one per Review Focus line. Run; expect failure.
- [x] Implement until they pass, then run every suite, from source and the exported pack.
- [x] Render the screen and look at it. Commit.
