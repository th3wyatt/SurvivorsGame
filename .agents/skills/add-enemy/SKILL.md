---
name: add-enemy
description: >-
  Use this skill when adding a new enemy type or boss to SurvivorGame.
  Covers assembling the CharacterBody2D component stack, collision layers,
  groups, animations, and registering spawn weights in EnemyManager.
---

# Add Enemy Workflow

Follow this checklist whenever adding a new enemy to SurvivorGame.

## 1. Create the Enemy Scene & Script

Place under `scenes/game_object/<name>_enemy/`:
- `<name>_enemy.tscn` (`CharacterBody2D` root in group `["enemy"]`, `motion_mode = 1`).
- `<name>_enemy.gd` extending `CharacterBody2D`.

Reference existing enemies (`scenes/game_object/basic_enemy/basic_enemy.tscn`, `bat_enemy/bat_enemy.tscn`, `wizard_enemy/wizard_enemy.tscn`) for exact collision layers and node wiring.

### Required Component Stack
- `HealthComponent` (`res://scenes/component/health_component.tscn`) — configure `max_health`.
- `VelocityComponent` (`res://scenes/component/velocity_component.tscn`) — configure `max_speed` and `acceleration`.
- `VialDropComponent` (`res://scenes/component/vial_drop_component.tscn`) — wire `health_component` and `vial_scene`, set `drop_percent`.
- `HitFlashComponent` (`res://scenes/component/hit_flash_component.tscn`) — wire `health_component`, `sprite`, and a **local-to-scene** `ShaderMaterial` using `hit_flash_component.gdshader`.
- `DeathComponent` (`res://scenes/component/death_component.tscn`) — wire `health_component` and `sprite`.
- `HurtBoxComponent` (`res://scenes/component/hurt_box_component.tscn`) — wire `health_component` and add a `CollisionShape2D` so player abilities hit it.
- `HitAudioPlayerComponent` (`res://scenes/component/random_stream_player_2d_component.tscn`) — connect `$HurtBoxComponent.hit` to `play_random()`.
- `Visuals` (`Node2D`) containing `Sprite2D` (flipped horizontally via `visuals.scale = Vector2(sign, 1)`).
- Root `CollisionShape2D` configured with collision layer including `Enemy` (layer 3) and `EnemyCollision` (layer 4) so the player takes contact damage and enemies collide properly.

## 2. Register in `EnemyManager`

Update `scenes/manager/enemy_manager.gd` and `scenes/manager/enemy_manager.tscn`:
- Add `@export var <name>_enemy_scene: PackedScene` and assign the scene in `enemy_manager.tscn`.
- Register it in `enemy_table.add_item(<name>_enemy_scene, weight)` either in `_ready()` or at a specific `arena_difficulty` threshold inside `on_arena_difficulty_increased(arena_difficulty: int)` (difficulty increments every 5 seconds).

## 3. Verify

1. Run the `godot-verify` headless boot + GUT test check.
2. Open the scene in Godot Editor to confirm `.uid` generation, sprite pivot/offset, and hit-flash material uniqueness (`resource_local_to_scene = true`).
