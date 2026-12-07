class_name State
extends Node

## Classe base para estados individuais gerenciados por uma StateMachine.

var state_machine: StateMachine = null
var actor: Node = null


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func transition_to(target_state_name: StringName, msg: Dictionary = {}) -> bool:
	if state_machine == null:
		push_warning("State '%s' sem StateMachine associada." % name)
		return false
	return state_machine.transition_to(target_state_name, msg)
