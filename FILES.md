# Project File Map

This file explains what each important file is for.

## Big Picture

The current game starts from `project.godot`.

`project.godot` loads these autoloads automatically:

```text
Party
PartyController
MainMenu
```

Current runtime flow:

```text
project.godot
  -> scenes/test1.tscn
  -> Party autoload
  -> PartyController autoload
       -> reads starting ActorData resources
       -> creates each actor's field scene
       -> moves the field party
       -> opens the test battle with B
  -> MainMenu autoload
       -> opens/closes with Esc
       -> reads Party ActorData for status display
  -> scenes/battle/battle_scene.tscn
       -> reads Party ActorData resources
       -> reads BattleTroop enemy resources
       -> runs side-view turn battle
```

## Files You Will Touch Often

### `project.godot`

Main Godot project settings.

Important parts:

- Main scene: `res://scenes/test1.tscn`
- Autoloads:
  - `Party`
  - `PartyController`
  - `MainMenu`
- Input actions:
  - `upward`
  - `downward`
  - `leftward`
  - `rightward`

Do not edit this by hand unless needed. Godot editor usually manages it.

### `systems/party_controller.tscn`

The field party controller scene.

This decides which actors are spawned at game start.

Important property:

```text
starting_actors
```

The first actor in `starting_actors` is the starting leader.

Current starting members:

```text
data/actors/test1/testactor1_data.tres
data/actors/test2/testactor2_data.tres
data/actors/test3/testactor3_data.tres
```

Use this file when you want to change the initial party.

### `scripts/systems/party_controller.gd`

Controls the party on the map.

Responsibilities:

- Spawn actors from `starting_actors`
- Instantiate each actor's `field_scene`
- Read movement input
- Move the leader
- Make followers step into previous party positions
- Handle `Q` / `E` leader cycling
- Start the current test battle with `B`
- Sync current members into `Party`

Use this file when you want to change field movement or party-following behavior.

### `scripts/systems/party.gd`

Global party state.

Godot creates it automatically as:

```text
/root/Party
```

Current responsibility:

- Remember current party members
- Provide the current leader

It stores actor data resources:

```gdscript
members: Array[Resource]
```

Use this file when you want shared party data used by menus, battles, saves, etc.

### `scripts/systems/main_menu.gd`

Esc menu system.

Godot creates it automatically as:

```text
/root/MainMenu
```

Responsibilities:

- Open menu with `Esc`
- Close menu with `Esc`
- Pause the game while the menu is open
- Show RPG Maker-style menu commands
- Show simple party status from ActorData

Current menu commands:

```text
Item
Skill
Equip
Status
Formation
Options
Save
Game End
```

This is currently a shell for menu commands. It does show real ActorData name, level, HP, and MP.
Real item, skill, equip, save, and option systems are not implemented yet.

### `scripts/components/grid_movement.gd`

Reusable movement component for field actors.

Put this script on a child node named:

```text
GridMovement
```

Responsibilities:

- Snap actor to grid
- Move actor one tile at a time
- Block movement when collision is detected
- Play directional walk animations
- Stop on idle frame after movement ends

Expected sibling node:

```text
AnimatedSprite2D
```

Expected animation names:

```text
walk_down
walk_left
walk_right
walk_up
```

Use this file when you want to change walking speed, tile movement, or directional animation behavior.

### `scripts/actors/actor.gd`

Base script for actor scenes.

Currently stores:

```gdscript
actor_data
actor_name
```

Use this file when you want every actor scene to share basic properties.

The `actor_data` value is assigned by `PartyController` when it spawns the actor's field scene.

## Actor Data

### `scripts/data/actor_data.gd`

Resource script for character data.

This is the shape of a character's real game data.

Stores:

```text
actor_id
display_name
level
hp
max_hp
mp
max_mp
attack
defense
field_scene
battle_scene
cutscene_scene
face_texture
battler_texture
```

## Battle System

### `scenes/battle/battle_scene.tscn`

Side-view battle scene.

Press `B` on the map to open this test battle.

Current flow:

```text
Actor turn
  -> Attack, Guard, or Escape
  -> choosing Attack lets you click an enemy
Enemy turn
  -> each living enemy attacks a living actor
Battle end
  -> victory when all enemies reach 0 HP
  -> defeat when all actors reach 0 HP
```

This is intentionally data-driven. The battle scene reads the current party from `/root/Party`, so it uses the same `ActorData` resources as the map and menu.

### `scripts/systems/battle_scene.gd`

Builds the battle UI and runs the turn loop.

Responsibilities:

- Show actor battler images on the right
- Show enemy battler images on the left
- Handle Attack, Guard, Escape, victory, and defeat
- Write actor HP changes back into `ActorData`

### `scripts/data/enemy_data.gd`

Resource script for monster data.

Stores:

```text
enemy_id
display_name
hp
max_hp
mp
max_mp
attack
defense
exp_reward
gold_reward
battler_texture
```

### `scripts/data/battle_troop.gd`

Resource script for enemy groups.

This is the RPG Maker-style "troop" concept. A troop is just a named list of enemy resources.

### `data/enemies/slime.tres`

Test Slime enemy data.

### `data/enemies/bat.tres`

Test Bat enemy data.

### `data/troops/test_troop.tres`

The current test troop used by `battle_scene.tscn`.

### `data/actors/test1/testactor1_data.tres`

The actual Test Actor 1 data.

This is the real character identity. It points to:

```text
field scene: actors/test1/testactor1_normal.tscn
face image: resources/chars/test1/test1_face.png
battler image: resources/chars/test1/test1_battler.png
```

### `data/actors/test2/testactor2_data.tres`

The actual Test Actor 2 data.

This is the real character identity. It points to:

```text
field scene: actors/test2/testactor2_normal.tscn
face image: resources/chars/test2/test2_face.png
battler image: resources/chars/test2/test2_battler.png
```

### `data/actors/test3/testactor3_data.tres`

The actual Test Actor 3 data.

This is the real character identity. It points to:

```text
field scene: actors/test3/testactor3_normal.tscn
face image: resources/chars/test3/test3_face.png
battler image: resources/chars/test3/test3_battler.png
```

## Actor Scenes

### `actors/test1/testactor1_normal.tscn`

Test Actor 1 field walking scene.

This is the scene used on the map. It is not the real character identity. The real character data is `data/actors/test1/testactor1_data.tres`.

Expected node structure:

```text
TestActor1 CharacterBody2D
  CollisionShape2D
  AnimatedSprite2D
  GridMovement
```

This scene already has directional walking animations:

```text
walk_down
walk_left
walk_right
walk_up
```

Use this file when you want to adjust Test Actor 1's field sprite, collision, or movement component settings.

### `actors/test2/testactor2_normal.tscn`

Test Actor 2 field scene.

This scene has directional walking animations. It is not the real character identity. The real character data is `data/actors/test2/testactor2_data.tres`.

Use this file when you want to adjust Test Actor 2's field sprite, collision, or movement component settings.

### `actors/test3/testactor3_normal.tscn`

Test Actor 3 field scene.

This scene has directional walking animations. It is not the real character identity. The real character data is `data/actors/test3/testactor3_data.tres`.

Use this file when you want to adjust Test Actor 3's field sprite, collision, or movement component settings.

## Main Scenes

### `scenes/test1.tscn`

Current main scene.

Right now this is mostly an empty world scene. The visible party is created by the `PartyController` autoload, not by this scene directly.

Use this file when you want to add maps, tilemaps, cameras, test objects, or world-level nodes.

## Character Art Resources

### `resources/chars/test1/`

Images for Test Actor 1:

```text
test1_walk.png
test1_face.png
test1_damaged.png
test1_battler.png
```

### `resources/chars/test2/`

Images for Test Actor 2:

```text
test_walk.png
test2_face.png
test2_damaged.png
test2_battler.png
```

### `resources/chars/test3/`

Images for Test Actor 3:

```text
test3_walk.png
test3_face.png
test3_damaged.png
test3_battler.png
```

The `.import` files next to these images are generated by Godot. Usually do not edit them.

## Generated Godot Files

### `*.uid`

Godot-generated resource ID files.

Usually do not edit these manually.

### `*.import`

Godot-generated import metadata for images and other assets.

Usually do not edit these manually.

## Current Character Structure

The project now works like this:

```text
Party stores ActorData resources
PartyController spawns ActorData.field_scene
Battle scene spawns ActorData.battle_scene
Cutscene system spawns ActorData.cutscene_scene
MainMenu reads ActorData stats
```

This keeps character data separate from character scene presentation.

## JSON Dialogue and Cutscene System

See `DIALOGUE_SYSTEM.md` for the beginner-facing usage guide. Dialogue and cutscene content is now JSON-first, so normal authoring should happen in `data/dialogues/*.json` and `data/cutscenes/*.json`.

New runtime flow:

```text
NPC with Interactable
  -> Z / Enter / Space from PartyController
  -> DialogueManager for normal dialogue
  -> CutscenePlayer for cutscene commands
```

Important files:

- `scripts/systems/dialogue_manager.gd`
- `scripts/systems/cutscene_player.gd`
- `scripts/components/interactable.gd`
- `data/dialogues/test_npc_dialogue.json`
- `data/cutscenes/test_cutscene.json`
- `scenes/npcs/test_npc.tscn`
- `scenes/npcs/test_cutscene_npc.tscn`
