# Scene architecture methodology

How to structure Godot scenes so projects stay composable and refactorable.
This is the reasoning behind the rules that `skills/gdscript-conventions`
enforces mechanically.

## Scenes are components

Every scene should be able to run on its own (F6, "Play Current Scene")
without crashing. If a scene needs siblings or a specific parent to even
load, it is not a component — it is a fragment, and fragments are where
corruption and coupling accumulate. Practical test: press F6 on every scene
before committing. Missing dependencies should degrade gracefully
(`if target == null: return`), not crash.

## Composition over inheritance

Build variety by composing scenes and attaching behavior nodes, not by deep
script inheritance chains. A `Powerup` scene instanced inside ten different
pickups beats a `BasePickup` class with ten subclasses. Reserve inheritance
for true is-a relationships that share both data *and* lifecycle
(e.g. every enemy extends `Enemy` for the health/death contract).

## Communication rules

- **Call down:** a parent may call methods on children it owns.
- **Signal up:** children report facts via signals; they never know who
  listens.
- **Bus across:** unrelated systems communicate through an autoload event
  bus (`Events.enemy_died.emit(points)`). Payloads are data (ints, Resources),
  never node references — a node reference in a bus signal is a coupling leak
  and a freed-instance crash waiting to happen.

## Autoload discipline

Autoloads are global mutable state; each one makes every scene harder to
test in isolation. Keep the whitelist short and justified — typically:
`Events` (signal bus), `SaveManager`, `AudioManager`, and a scene-transition
manager. Game rules, player stats, inventory, etc. belong in the scene tree
or in `Resource` files, not in autoloads.

## Data lives in Resources

Tunable data (enemy stats, weapon definitions, wave tables) goes in custom
`Resource` subclasses saved as `.tres` files, not in constants inside
scripts. Designers (or future you) can then rebalance without touching code,
and resources diff cleanly in git.

## Directory reflection

The scene tree architecture should be readable from the filesystem: each
component scene and its script live together in one directory
(`scenes/enemies/slime/slime.tscn`, `slime.gd`, `slime_stats.tres`).
If two files must change together, they should live together.
