# SurvivorGame (Godot 4.7.2)

2D pixel-art Survivors-like action roguelike built with **Godot 4.7.2 (Forward Plus)** in **GDScript**.

## Engine & Tooling

- **Engine**: Godot `4.7.2` (`Godot_v4.7.2-stable_win64_console.exe` on `PATH` in `G:\DevProjects\Godot_v4.7.2-stable_win64.exe`).
- **Viewport**: `640x360` viewport stretch mode (`1280x720` window override), nearest-neighbor texture filter (`default_texture_filter=0`).
- **Headless check**:
  ```powershell
  Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit
  ```
- **Unit tests (GUT)**:
  ```powershell
  Godot_v4.7.2-stable_win64_console.exe --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -ginclude_subdirs -gexit
  ```

## Godot 4.7 Conventions

- **Never use deprecated `TileMap` nodes**; always use `TileMapLayer` with `res://resources/tileset.tres`.
- **Keep `.uid` sidecar files in Git** next to every `.gd` and `.gdshader` file. Do not delete or gitignore `*.uid`.
- Prefer typed GDScript annotations on new code (parameters, return types, and typed arrays like `Array[AbilityUpgrade]`).
- When moving `CharacterBody2D` nodes in new code, prefer `_physics_process(delta)`.
- Guard against integer division when computing ratios/percentages (cast numerator with `float(...)`).

## Project Architecture

### Autoloads (`project.godot`)
- `GameEvents` (`res://scenes/autoload/game_events.tscn`): Global event bus (`experience_vial_collected`, `ability_upgrade_added`, `player_damaged`).
- `MetaProgression` (`res://scenes/autoload/meta_progression.tscn`): Persistent save (`user://game.save`), currency (`meta_upgrade_currency`), and meta upgrades (`meta_upgrades`).
- `MusicPlayer` (`res://scenes/autoload/music_player.tscn`): Looping background music with cooldown timer.
- `ScreenTransition` (`res://scenes/autoload/screen_transition.tscn`): Shader wipe transitions (`transition()`, `transition_to_scene(path)`, `transition_halfway` signal).

### Physics Layers (2D)
1. `Terrain` (bit 1) — arena walls/tileset collision; raycasts use mask `1`
2. `Player` (bit 2)
3. `Enemy` (bit 4)
4. `EnemyCollision` (bit 8) — enemy contact damage bodies detected by player `CollisionArea2D`
5. `PlayerPickup` (bit 16) — player `PickupArea2D` detected by `ExperienceVial`

### Scene Groups
- `player` — Player node (`CharacterBody2D`)
- `enemy` — Active enemy nodes
- `entities_layer` — Y-sorted `Node2D` in `main.tscn` for enemies, pickups, and death particles
- `foreground_layer` — `Node2D` in `main.tscn` for abilities and floating damage text
- `upgrade_card` / `meta_upgrade_card` — UI card groups

### Audio Buses (`default_bus_layout.tres`)
- `Master`, `sfx`, `music`

### Directory Layout
- `scenes/main/` — Gameplay arena root (`main.tscn`)
- `scenes/manager/` — `ArenaTimeManager`, `EnemyManager`, `ExperienceManager`, `UpgradeManager`
- `scenes/game_object/` — `player`, `basic_enemy`, `wizard_enemy`, `bat_enemy`, `experience_vial`, `game_camera`
- `scenes/ability/` — Ability scenes + paired `*_ability_controller` scenes
- `scenes/component/` — Reusable components (`HealthComponent`, `HurtBoxComponent`, `HitboxComponent`, `VelocityComponent`, `DeathComponent`, `HitFlashComponent`, `VialDropComponent`, randomized audio players)
- `scenes/UI/` — Menus, HUD, upgrade cards, vignette, floating text
- `resources/upgrades/` — `Ability` and `AbilityUpgrade` `.tres` definitions
- `resources/meta_upgrades/` — `MetaUpgrade` `.tres` definitions
- `scripts/` — Shared utility classes (`WeightedTable`)
- `test/` — GUT unit tests
