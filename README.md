# SurvivorGame

A 2D pixel-art Survivors-like action roguelike built with **Godot 4.7.2 (Forward Plus)** and **GDScript**, rendered at a native `640×360` viewport (`1280×720` default window) with crisp nearest-neighbor pixel art.

---

## Features

### Playable Characters & Run Setup
- **3 Playable Characters**:
  - **Knight** — Starts with **Sword** (balanced stats, unlocked by default).
  - **Berserker** — Starts with **Axe** (+20% base damage, higher HP).
  - **Storm Mage** — Starts with **Chain Lightning** (faster movement speed).
- **3 Arenas**: **Meadow**, **Courtyard** (castle courtyard & monument), and **Crypt** (cavernous crypt & altar), each with obstacle layouts, validated spawn bounds, and per-arena best-time tracking.
- **Difficulty Tiers & Endless Mode**: Choose **Normal** or **Hard** (+30% enemy HP & speed, +25% Meta XP), and optionally continue into **Endless Mode** after defeating the final boss with escalating HP scaling and periodic Elite Surges.

### Weapons, Builds & Evolutions
- **7 Base Weapons** (capped at **3 distinct weapons per run** to encourage focused builds):
  - **Sword**, **Axe**, **Anvil**, **Fireball**, **Frost Aura**, **Chain Lightning**, and **Orbital Shield**.
- **3 Weapon Evolutions** (unaffected by the 3-weapon cap; replace their base weapon in-place and carry over its tracked level as `★<level>`):
  - **Phantom Blade** *(Sword + Sword Speed Lv. 3)*
  - **Inferno Meteor** *(Fireball + Attack Area Lv. 3)*
  - **Tempest Storm** *(Chain Lightning + Haste Lv. 3)*
- **7 Global Passives**: Move Speed, Pickup Range, Max Health, Armor, Critical Chance, Attack Area, and Cooldown Reduction (Haste).
- **Level-Up Agency**: Reroll offered upgrades or Skip for a small heal.

### Combat, Enemies & Pickups
- **Active Movement**: Directional **Dash** with invulnerability frames, afterimage trail, and HUD cooldown indicator.
- **Status Effects & Knockback**: Burn DoT, Slow, Freeze, and resistance-aware knockback.
- **Enemies & Bosses**: 7 enemy archetypes (Basic, Wizard, Ranged, Bat, Charger, Tank, Splitter), scripted wave events (Bat Swarm, Elite Charger Pack, Encirclement Ring, Elite Vanguard), the **Necromancer Lord** mini-boss (at 2:30), and the multi-phase **Cyclops** final boss (at 5:00), with an active enemy cap and off-screen recycling to protect framerate.
- **World Pickups & Crates**: Destructible crates drop Experience Vial clusters, Health Potions, Magnets (staggered vacuum with ascending chime), Frost Nova Bombs, and Treasure Chests.

### Meta Progression, HUD & Game Feel
- **8 Persistent Meta Upgrades** saved to `user://game.save` (v2 schema) with escalating rank costs and a **Refund All** option:
  - Experience Gain, Health Regeneration, Base Damage, Vitality (Max HP), Swift Boots, Magnet Aura, Fate Reroll, and Second Wind (Revival).
- **HUD & Run Summary**: Live top-left weapon/passive build bar, level & kill counter, boss health bar, wave banners, and an end-of-run summary with per-weapon **Damage & DPS** breakdown.
- **Game Feel & Options**: Pixel-snapped trauma camera shake, impact hitstop, level-up burst VFX, and persistent settings (`user://settings.cfg`) for SFX/Music volumes, Window Mode, **Screen Shake**, and **Damage Numbers**.

---

## Controls

| Action | Input |
| --- | --- |
| Move | `W` `A` `S` `D` or Arrow Keys |
| Dash | `Space` or `Shift` |
| Pause | `Esc` or `P` |
| UI Selection | Mouse (`Left Click`) |

---

## Getting Started

### Requirements
- **Godot 4.7.2** (Standard / GDScript)

### Running the Game
1. Clone this repository.
2. Open `project.godot` in **Godot 4.7.2** and press **F5** (or run `Godot_v4.7.2-stable_win64_console.exe --path .`).

---

## Verification & Unit Tests

This project uses **[GUT](https://github.com/bitwes/Gut)** (included in `addons/gut/`) with 20 test suites covering combat, abilities, evolutions, enemies, bosses, pickups, meta progression, HUD/stats, camera trauma, and balance.

### Headless Project Check
```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit
```

### Run Full GUT Test Suite
```powershell
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -ginclude_subdirs -gexit
```

---

## Project Structure

```text
├── addons/gut/             # GUT unit testing framework
├── assets/                 # Pixel-art sprites, tilesets, UI icons, and audio
├── resources/
│   ├── characters/         # Playable CharacterDefinition (.tres)
│   ├── meta_upgrades/      # Persistent MetaUpgrade definitions (.tres)
│   ├── theme/              # UI theme & fonts
│   ├── upgrades/           # Ability, AbilityUpgrade, and AbilityEvolution (.tres)
│   └── waves/              # Scripted WaveEvent definitions (.tres)
├── scenes/
│   ├── UI/                 # Menus, HUD, upgrade/chest/end screens, floating text
│   ├── ability/            # Weapon & evolution scenes + controllers
│   ├── autoload/           # GameEvents, MetaProgression, MusicPlayer, RunConfig, ScreenTransition
│   ├── component/          # Health, HurtBox, Hitbox, Velocity, StatusEffect, HitFlash, Death, VialDrop
│   ├── game_object/        # Player, enemies, bosses, pickups, crates, camera
│   ├── main/               # Main gameplay arena & obstacle layouts
│   └── manager/            # ArenaTime, Enemy, Experience, Upgrade, RunStats, CrateSpawner
├── scripts/                # Shared utilities (WeightedTable)
└── test/unit/              # GUT unit tests
```
