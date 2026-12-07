class_name ItemPickup3D
extends Interactable3D

## Ponto coletável 3D que adiciona ItemData ao inventário do jogador.

signal item_picked_up(item: ItemData, quantity: int)

@export var item_data: ItemData = null
@export var quantity: int = 1

var _collected: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"item_pickup"
	if item_data != null and prompt_text == "Interagir [E]":
		prompt_text = "Pegar %s [E]" % item_data.display_name


func interact(actor: Node) -> bool:
	if _collected or item_data == null:
		return false
	if not super.interact(actor):
		return false

	if actor is Player:
		var player: Player = actor as Player
		if player.inventory == null:
			return false
		var added: int = player.inventory.add_item(item_data, quantity)
		if added <= 0:
			return false
		item_picked_up.emit(item_data, added)

	_collected = true
	is_enabled = false
	visible = false
	return true
