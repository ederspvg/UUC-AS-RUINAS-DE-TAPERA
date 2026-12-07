class_name StateMachine
extends Node

## Máquina de Estados Finita (FSM) genérica baseada em nós filhos do tipo State.

signal state_changed(previous_state: StringName, new_state: StringName)

@export var initial_state: State = null
@export var actor_node: Node = null

var current_state: State = null
var _states: Dictionary = {}


func _ready() -> void:
	var resolved_actor: Node = actor_node if actor_node != null else get_parent()
	_states.clear()

	for child: Node in get_children():
		if child is State:
			var state_node: State = child as State
			state_node.state_machine = self
			state_node.actor = resolved_actor
			_states[StringName(state_node.name)] = state_node

	if initial_state != null and initial_state.get_parent() == self:
		_enter_initial(initial_state)
	elif not _states.is_empty():
		var first_key: StringName = _states.keys()[0] as StringName
		_enter_initial(_states[first_key] as State)


func _enter_initial(state_node: State) -> void:
	current_state = state_node
	current_state.enter({})
	state_changed.emit(&"", StringName(current_state.name))


func _unhandled_input(event: InputEvent) -> void:
	if current_state != null:
		current_state.handle_input(event)


func _process(delta: float) -> void:
	if current_state != null:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func transition_to(target_state_name: StringName, msg: Dictionary = {}) -> bool:
	if not _states.has(target_state_name):
		push_warning("Estado destino inexistente na StateMachine '%s': %s" % [name, String(target_state_name)])
		return false

	var next_state: State = _states[target_state_name] as State
	if next_state == current_state and msg.is_empty():
		return false

	var prev_name: StringName = StringName(current_state.name) if current_state != null else &""
	if current_state != null:
		current_state.exit()

	current_state = next_state
	current_state.enter(msg)
	state_changed.emit(prev_name, target_state_name)
	return true


func get_current_state_name() -> StringName:
	if current_state == null:
		return &""
	return StringName(current_state.name)


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)
