---
name: gdscript-conventions
description: Use whenever writing or reviewing GDScript. Enforces static typing, naming conventions, signal discipline, and the "call down, signal up" rule for Godot 4.x.
---

# GDScript conventions

## When to use

Any time GDScript is being written, refactored, or reviewed.

## Instructions

1. **Static typing everywhere.** Every variable, parameter, and return type
   is annotated. Use `:=` only when the type is obvious from the right-hand
   side.

   ```gdscript
   var health: int = 100
   var speed := 300.0            # obvious from literal

   func take_damage(amount: int) -> void:
   ```

2. **Naming** (per the official style guide):
   - `snake_case` for variables, functions, signals; `_private_member` with
     leading underscore for internals.
   - `PascalCase` for classes/nodes; `class_name` for any script referenced
     by other scripts.
   - `ALL_CAPS` for constants and enum values.
   - Signal names are past tense facts: `died`, `health_changed`,
     `wave_completed` — never imperative (`kill_player`).

3. **Call down, signal up.** A node may call methods on its children; it
   must never reach *up* or *sideways* with `get_parent()` or absolute
   `$/root/...` paths. Communicate upward by emitting signals; the parent
   (or scene owner) connects them. Cross-cutting events go through an
   autoload event bus, and the bus carries data, not node references.

4. **Exported references over hardcoded paths.** Prefer
   `@export var target: Node2D` (wired in the inspector) to `$"../Enemy"`.
   `@onready var sprite: Sprite2D = $Sprite2D` is fine for the node's *own*
   children.

5. **Script order:** `class_name`/`extends` → signals → enums/consts →
   `@export` vars → public vars → private vars → `@onready` vars →
   lifecycle methods (`_init`, `_ready`, `_process`, ...) → public methods →
   private methods.

6. **`_process` vs `_physics_process`:** movement and anything touching
   physics goes in `_physics_process`; purely visual per-frame work goes in
   `_process`. Never both for the same concern.

## Pitfalls

- `get_node()` on paths that break when the scene tree is refactored — the
  compiler cannot check them. Exported references fail loudly instead.
- Connecting signals in code when the connection is static — prefer the
  editor for static wiring, code for dynamic wiring, and be consistent.
- Untyped `Array`/`Dictionary` as ad-hoc data structures — define a
  `Resource` subclass or a typed array (`Array[Enemy]`) instead.
