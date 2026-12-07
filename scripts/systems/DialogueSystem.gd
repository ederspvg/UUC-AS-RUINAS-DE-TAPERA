class_name DialogueSystem
extends Node

## Sistema leve de diálogos em JSON com suporte a turno (Dia/Noite) e desbloqueio de flags/pistas.

signal dialogue_started(npc_id: StringName, node_data: Dictionary)
signal dialogue_updated(node_data: Dictionary)
signal dialogue_finished(npc_id: StringName)

var is_active: bool = false
var current_npc_id: StringName = &""
var current_node_id: String = ""
var _nodes_by_id: Dictionary = {}


func start_dialogue_from_file(json_path: String) -> bool:
	if not FileAccess.file_exists(json_path):
		push_warning("DialogueSystem: arquivo não encontrado: " + json_path)
		return false

	var file: FileAccess = FileAccess.open(json_path, FileAccess.READ)
	if file == null:
		return false
	var text: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("DialogueSystem: JSON inválido em " + json_path)
		return false

	return start_dialogue_data(json.data as Dictionary)


func start_dialogue_data(data: Dictionary) -> bool:
	current_npc_id = StringName(str(data.get("npc_id", "")))
	_nodes_by_id.clear()

	var raw_nodes: Dictionary = data.get("nodes", {}) as Dictionary
	for key: Variant in raw_nodes.keys():
		var key_str: String = str(key)
		if raw_nodes[key] is Dictionary:
			_nodes_by_id[key_str] = (raw_nodes[key] as Dictionary).duplicate(true)

	var entry_id: String = str(data.get("entry_day", "start"))
	if TimeCycleManager.is_night_or_late() and data.has("entry_night"):
		entry_id = str(data.get("entry_night"))

	if not _nodes_by_id.has(entry_id):
		return false

	is_active = true
	_enter_node(entry_id)
	dialogue_started.emit(current_npc_id, get_current_node())
	return true


func get_current_node() -> Dictionary:
	if not is_active or not _nodes_by_id.has(current_node_id):
		return {}
	return (_nodes_by_id[current_node_id] as Dictionary).duplicate(true)


func select_choice(choice_index: int) -> bool:
	if not is_active:
		return false
	var node: Dictionary = get_current_node()
	var choices: Array = node.get("choices", []) as Array
	if choice_index < 0 or choice_index >= choices.size():
		return false

	var choice: Dictionary = choices[choice_index] as Dictionary
	_apply_rewards(choice)

	var next_id: String = str(choice.get("next_id", ""))
	if next_id == "" or not _nodes_by_id.has(next_id):
		end_dialogue()
		return true

	_enter_node(next_id)
	dialogue_updated.emit(get_current_node())
	return true


func advance_line() -> bool:
	if not is_active:
		return false
	var node: Dictionary = get_current_node()
	var choices: Array = node.get("choices", []) as Array
	if not choices.is_empty():
		return false

	var next_id: String = str(node.get("next_id", ""))
	if next_id == "" or not _nodes_by_id.has(next_id):
		end_dialogue()
		return true

	_enter_node(next_id)
	dialogue_updated.emit(get_current_node())
	return true


func end_dialogue() -> void:
	if not is_active:
		return
	var finished_npc: StringName = current_npc_id
	is_active = false
	current_node_id = ""
	current_npc_id = &""
	_nodes_by_id.clear()
	dialogue_finished.emit(finished_npc)


func _enter_node(node_id: String) -> void:
	current_node_id = node_id
	var node: Dictionary = _nodes_by_id[node_id] as Dictionary
	_apply_rewards(node)


func _apply_rewards(payload: Dictionary) -> void:
	if payload.has("unlock_flag"):
		var flag_str: String = str(payload.get("unlock_flag", ""))
		if flag_str != "":
			SaveSystem.set_flag(StringName(flag_str), true)

	if payload.has("unlock_flags") and payload["unlock_flags"] is Array:
		for f_val: Variant in (payload["unlock_flags"] as Array):
			var f_str: String = str(f_val)
			if f_str != "":
				SaveSystem.set_flag(StringName(f_str), true)

	if payload.has("unlock_lore"):
		var lore_str: String = str(payload.get("unlock_lore", ""))
		if lore_str != "":
			SaveSystem.unlock_lore(StringName(lore_str))
