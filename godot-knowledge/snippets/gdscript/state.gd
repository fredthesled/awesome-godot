# Base class for StateMachine states (see state_machine.gd). Godot 4.x.
#
# Override any of the methods below. The process/handle methods return the
# name of the state to transition to, or "" to stay in this state.
class_name State
extends Node

var state_machine: StateMachine


func enter(_previous_state: String) -> void:
	pass


func exit() -> void:
	pass


func handle_input(_event: InputEvent) -> String:
	return ""


func process_frame(_delta: float) -> String:
	return ""


func process_physics(_delta: float) -> String:
	return ""
