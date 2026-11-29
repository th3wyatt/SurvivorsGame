---
name: godot-verify
description: >-
  Use this skill to validate GDScript syntax, scene/resource loading, and run GUT unit tests
  headlessly using Godot 4.7.2 after making changes to SurvivorGame.
---

# Godot 4.7.2 Verification Workflow

Run these headless checks after modifying scripts, scenes, or resources.

## 1. Headless Project Boot Check

Verifies `project.godot`, autoloads, main scene, and GDScript parsing load cleanly without script errors:

```powershell
& "G:\DevProjects\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit
```

If `Godot_v4.7.2-stable_win64_console.exe` is already in the active shell's `PATH`, you can invoke it directly without the full path.

## 2. Run GUT Unit Tests

Runs all `test_*.gd` suites under `res://test/`:

```powershell
& "G:\DevProjects\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -ginclude_subdirs -gexit
```

- Exit code `0` means all tests passed.
- Non-zero exit code indicates test failures or script parse errors.
- Note: When running inside a sandboxed shell, ignore `ERROR: Failed to open log file for writing: user://logs/godot.log` (sandbox blocks `%APPDATA%` log writes). Any `SCRIPT ERROR`, `Parse Error`, or GUT failure lines are real issues to fix.

## 3. Check for Deprecated Nodes or Missing UIDs

- Ensure no deprecated `type="TileMap"` nodes were reintroduced:
  ```powershell
  Select-String -Path (Get-ChildItem -Recurse -Include *.tscn) -Pattern 'type="TileMap"'
  ```
- When adding new `.gd` or `.gdshader` files, remind the user to open the project in Godot Editor (or run `--headless --import`) so `.uid` files stay synced in Git.
