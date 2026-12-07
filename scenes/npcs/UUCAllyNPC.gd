class_name UUCAllyNPC
extends Interactable3D

## Aliado UUC colaborador (personagem diferente do ativo) que ajuda com cura, item ou dica.

signal aid_provided(ally_id: StringName, aid_summary: Dictionary)

@export var profile: CharacterProfile = null
@export var aid_heal_amount: float = 25.0
@export var gift_item: ItemData = null
@export var shared_clue_flag: StringName = &""

var has_assisted: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"uuc_ally"
	if profile != null:
		prompt_text = "Falar com %s (Aliado UUC) [E]" % profile.codename


func interact(actor: Node) -> bool:
	if has_assisted:
		return false
	if not super.interact(actor):
		return false
	if actor is Player:
		var result: Dictionary = provide_cooperative_aid(actor as Player)
		return not result.is_empty()
	return false


func provide_cooperative_aid(player: Player) -> Dictionary:
	if has_assisted or player == null:
		return {}

	var ally_id: StringName = profile.id if profile != null else &"uuc_ally"
	player.heal(aid_heal_amount)
	if player.is_bleeding:
		player.set_status(&"bleeding", false)

	var item_given_id: StringName = &""
	if gift_item != null and player.inventory != null:
		if player.inventory.add_item(gift_item, 1) > 0:
			item_given_id = gift_item.id

	if shared_clue_flag != &"":
		SaveSystem.set_flag(shared_clue_flag, true)

	has_assisted = true
	prompt_text = "%s já compartilhou suprimentos" % (profile.codename if profile != null else "Aliado")

	var summary: Dictionary = {
		"ally_id": ally_id,
		"healed": aid_heal_amount,
		"item_given": item_given_id,
		"clue_flag": shared_clue_flag,
	}
	aid_provided.emit(ally_id, summary)
	return summary
