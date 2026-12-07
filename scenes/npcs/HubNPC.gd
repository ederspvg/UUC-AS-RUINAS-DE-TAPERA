class_name HubNPC
extends Node3D

## NPC entrevistável na Vila Nova de Tapera (Z01) com modelo .glb e gatilho de diálogo.

signal npc_talked(npc_id: StringName, dialogue_path: String)

@export var npc_id: StringName = &""
@export var display_name: String = ""
@export var dialogue_json_path: String = ""
@export var interactable: Interactable3D = null


func _ready() -> void:
	add_to_group(&"hub_npc")
	if interactable != null and not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	npc_talked.emit(npc_id, dialogue_json_path)
