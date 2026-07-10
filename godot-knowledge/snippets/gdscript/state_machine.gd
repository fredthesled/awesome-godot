# Node-based finite state machine. Godot 4.x, no dependencies.
#
# Usage:
#   1. Add a Node named "StateMachine" with this script under your entity.
#   2. Add one child Node per state, each with a script extending State
#      (see state.gd next to this file). The child's node name is the
#      state name ("Idle", "Run", "Jump").
#   3. Set `initial_state` in the inspector.
#   4. States switch themselves by returning a state name from
#      process_frame/process_physics/handle_input, or emit
#      `transition_requested` for event-driven switches.
class_name StateMachine
extends Node

signal state_changed(from_state: String, to_state: String)

@export var initial_state: State

var current_state: State
var _states: Dictionary = {}  # name (String) -> State


func _ready() -> void:
	for child in get_children():
		if child is State:
			_states[child.name] = child
			child.state_machine = self
	assert(initial_state != null, "StateMachine: initial_state not set")
	current_state = initial_state
	current_state.enter("")


func _unhandled_input(event: InputEvent) -> void:
	_maybe_transition(current_state.handle_input(event))


func _process(delta: float) -> void:
	_maybe_transition(current_state.process_frame(delta))


func _physics_process(delta: float) -> void:
	_maybe_transition(current_state.process_physics(delta))


func transition_to(state_name: String) -> void:
	if state_name == current_state.name:
		return
	assert(_states.has(state_name), "StateMachine: unknown state '%s'" % state_name)
	var previous := current_state
	previous.exit()
	current_state = _states[state_name]
	current_state.enter(previous.name)
	state_changed.emit(previous.name, current_state.name)


func _maybe_transition(next: String) -> void:
	if next != "":
		transition_to(next)
