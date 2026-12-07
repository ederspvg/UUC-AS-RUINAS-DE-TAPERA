class_name LorePickup3D
extends Interactable3D

## Ponto coletável de documento LoreDocument no mundo 3D.

signal lore_picked_up(document: LoreDocument)

@export var document: LoreDocument = null
@export var single_use: bool = true

var _collected: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"lore_pickup"
	if document != null and prompt_text == "Interagir [E]":
		prompt_text = "Ler: %s [E]" % document.title


func interact(actor: Node) -> bool:
	if _collected and single_use:
		return false
	if not super.interact(actor):
		return false

	if document != null:
		SaveSystem.unlock_lore(document.id)
		if document.unlocks_flag != &"":
			SaveSystem.set_flag(document.unlocks_flag, true)
		lore_picked_up.emit(document)

	if single_use:
		_collected = true
		is_enabled = false
		visible = false
	return true
