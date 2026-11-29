---
name: add-ability
description: >-
  Use this skill when adding a new weapon, ability, or ability upgrade to SurvivorGame.
  Covers creating the Ability/AbilityUpgrade resources, controller and effect scenes,
  hitbox/timer wiring, and registering the ability in UpgradeManager.
---

# Add Ability Workflow

Follow this checklist whenever adding a new player ability or upgrade to SurvivorGame.

## 1. Create the Ability Effect Scene & Script

Place under `scenes/ability/<name>_ability/`:
- `<name>_ability.tscn` (`Node2D` root)
- `<name>_ability.gd` exposing `@onready var hitbox_component: HitboxComponent = $HitBoxComponent`
- Include an instanced `res://scenes/component/hit_box_component.tscn` (`HitBoxComponent`) with appropriate collision layer/mask matching existing abilities (check `scenes/ability/sword_ability/sword_ability.tscn` or `axe_ability.tscn` for exact bits).
- Spawned abilities must clean themselves up (`queue_free()`) via `AnimationPlayer` method track or `Tween.tween_callback(queue_free)`.

## 2. Create the Ability Controller Scene & Script

Place under `scenes/ability/<name>_ability_controller/`:
- `<name>_ability_controller.tscn` (`Node` root with a child `Timer` set to `autostart = true`)
- `<name>_ability_controller.gd`:
  - `@export var <name>_ability_scene: PackedScene`
  - Connect `$Timer.timeout` and `GameEvents.ability_upgrade_added` in `_ready()`.
  - Look up player via `get_tree().get_first_node_in_group("player") as Node2D` (guard against `null`).
  - Spawn ability instances under `get_tree().get_first_node_in_group("foreground_layer")` (guard against `null`).
  - Set `hitbox_component.damage` **after** `add_child(...)` so `@onready` refs are initialized.
  - Handle upgrade IDs in `on_ability_upgrade_added(upgrade: AbilityUpgrade, current_upgrades: Dictionary)`.

## 3. Create Upgrade Resources

Place under `resources/upgrades/`:
- Unlock resource `<name>.tres` using `script_class="Ability"` (`res://resources/upgrades/ability.gd`):
  - Set unique `id`, `max_quantity = 1`, `name`, `description`, and `ability_controller_scene`.
- Follow-up upgrade resources (e.g., `<name>_damage.tres`, `<name>_rate.tres`) using `script_class="AbilityUpgrade"` (`res://resources/upgrades/ability_upgrade.gd`):
  - Use `max_quantity = 0` for unlimited upgrades, or a positive integer cap (ensure rate reductions cannot make `Timer.wait_time <= 0`).

## 4. Register in `UpgradeManager`

Update `scenes/manager/upgrade_manager.gd`:
- `preload(...)` the new `.tres` resources.
- Add the unlock `Ability` resource to `upgrade_pool` in `_ready()`.
- Add any dependent follow-up upgrades inside `update_upgrade_pool(chosen_upgrade)` once the base ability is unlocked.
- Note: `scenes/game_object/player/player.gd` automatically instantiates `ability.ability_controller_scene` under `$Abilities` whenever an `Ability` resource is added.

## 5. Verify

1. Run a headless Godot boot check and GUT tests (see `godot-verify` skill).
2. Add or update unit tests in `test/` if the ability introduces non-trivial scaling or pool rules.
3. Open Godot Editor once if new `.gd` files were created so `.uid` sidecar files are generated cleanly.
