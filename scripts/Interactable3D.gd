class_name Interactable3D
extends Area3D

## Ponto de interação reutilizável para NPCs, armazém, enfermaria, descanso e transições.

signal interacted(actor: Node)

@export var interaction_id: StringName = &""
@export var prompt_text: String = "Interagir [E]"
@export var interaction_kind: StringName = &"generic"
@export var is_enabled: bool = true


func _ready() -> void:
	add_to_group(&"interactable")
	monitoring = false
	monitorable = true


func interact(actor: Node) -> bool:
	if not is_enabled:
		return false
	interacted.emit(actor)
	EventBus.interact_requested.emit(actor, self)
	return true
