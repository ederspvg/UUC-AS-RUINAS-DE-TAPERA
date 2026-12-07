class_name CatacombTunnelPuzzle
extends Interactable3D

## Puzzle secreto das Catacumbas (Z07): alinha os 3 nichos memoriais + chave/pista para abrir o túnel à Hidrelétrica.

signal seal_state_changed(activated_count: int, total_seals: int)
signal tunnel_opened()
signal puzzle_blocked(reason: String)

@export var required_key_item_id: StringName = &"chave_tunel_hidreletrica"
@export var required_lore_flag: StringName = &"clue_ligacao_ferrovia_lab_z07"
@export var tunnel_open_flag: StringName = &"z07_hydro_tunnel_open"
@export var unlocked_zone_flag: StringName = &"zone_unlocked_z08"

var seals_activated: Array[bool] = [false, false, false]
var is_tunnel_open: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"catacomb_tunnel_puzzle"
	if bool(SaveSystem.get_zone_state(&"Z07_CatacumbasSecretas", "tunnel_open", false)):
		seals_activated = [true, true, true]
		_open_tunnel(false)
	else:
		_refresh_prompt()


func activate_seal(seal_idx: int) -> bool:
	if is_tunnel_open or seal_idx < 0 or seal_idx >= seals_activated.size():
		return false
	if not seals_activated[seal_idx]:
		seals_activated[seal_idx] = true
		seal_state_changed.emit(get_activated_seals_count(), seals_activated.size())
		_refresh_prompt()
	return true


func get_activated_seals_count() -> int:
	var count: int = 0
	for s: bool in seals_activated:
		if s:
			count += 1
	return count


func are_all_seals_active() -> bool:
	return get_activated_seals_count() == seals_activated.size()


func interact(actor: Node) -> bool:
	if is_tunnel_open:
		return false
	if not super.interact(actor):
		return false
	return try_open_tunnel(actor)


func try_open_tunnel(actor: Node) -> bool:
	if is_tunnel_open:
		return true

	if not are_all_seals_active():
		puzzle_blocked.emit("Alinhe os 3 nichos dos operários (%d/3)." % get_activated_seals_count())
		return false

	var has_key: bool = false
	if actor is Player:
		var p: Player = actor as Player
		if p.inventory != null and p.inventory.has_item(required_key_item_id, 1):
			has_key = true

	var has_lore: bool = SaveSystem.has_flag(required_lore_flag)
	if not has_key and not has_lore:
		puzzle_blocked.emit("Falta a chave mestra do túnel ou a inscrição dos operários.")
		return false

	_open_tunnel(true)
	return true


func _open_tunnel(emit_events: bool) -> void:
	is_tunnel_open = true
	prompt_text = "Passagem Secreta para Hidrelétrica Aberta"
	SaveSystem.set_zone_state(&"Z07_CatacumbasSecretas", "tunnel_open", true)
	if tunnel_open_flag != &"":
		SaveSystem.set_flag(tunnel_open_flag, true)
	if unlocked_zone_flag != &"":
		SaveSystem.set_flag(unlocked_zone_flag, true)
	if emit_events:
		EventBus.noise_emitted.emit(global_position, 15.0, 0.85, &"catacomb_stone_slide")
		tunnel_opened.emit()


func _refresh_prompt() -> void:
	if is_tunnel_open:
		prompt_text = "Passagem Secreta Aberta"
	else:
		prompt_text = "Mecanismo do Túnel Profundo (Nichos %d/3) [E]" % get_activated_seals_count()
