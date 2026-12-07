extends Node

## Roteador de transição entre as 8 zonas preservando estado completo do jogador.

const ZONE_SCENES: Dictionary = {
	&"Z01_CidadeSegura": "res://scenes/world/hub/Z01_CidadeSegura.tscn",
	&"Z02_EstacaoFerroviaria": "res://scenes/world/zones/Z02_EstacaoFerroviaria.tscn",
	&"Z03_CasasDeMaquinas": "res://scenes/world/zones/Z03_CasasDeMaquinas.tscn",
	&"Z04_GaleriasFluviais": "res://scenes/world/zones/Z04_GaleriasFluviais.tscn",
	&"Z05_GaleriasSubterraneas": "res://scenes/world/zones/Z05_GaleriasSubterraneas.tscn",
	&"Z06_BunkerMataAtlantica": "res://scenes/world/zones/Z06_BunkerMataAtlantica.tscn",
	&"Z07_CatacumbasSecretas": "res://scenes/world/zones/Z07_CatacumbasSecretas.tscn",
	&"Z08_LaboratorioHidreletrica": "res://scenes/world/zones/Z08_LaboratorioHidreletrica.tscn",
}

var current_zone_id: StringName = &"Z01_CidadeSegura"
var pending_spawn_id: StringName = &"spawn_default"
var _preserved_snapshot: Dictionary = {}
var _has_preserved_snapshot: bool = false


func reset_router() -> void:
	current_zone_id = &"Z01_CidadeSegura"
	pending_spawn_id = &"spawn_default"
	_preserved_snapshot.clear()
	_has_preserved_snapshot = false


func get_scene_path(zone_id: StringName) -> String:
	return str(ZONE_SCENES.get(zone_id, ""))


func capture_player_state(player: Player) -> Dictionary:
	if player == null:
		return {}

	var inv_snapshot: Array[Dictionary] = []
	if player.inventory != null:
		inv_snapshot = player.inventory.serialize()

	var battery_val: float = 100.0
	var light_on: bool = false
	if player.flashlight_rig != null:
		battery_val = player.flashlight_rig.battery
		light_on = player.flashlight_rig.is_on

	_preserved_snapshot = {
		"health": player.health,
		"stamina": player.stamina,
		"is_exhausted": player.is_exhausted,
		"is_bleeding": player.is_bleeding,
		"is_coughing": player.is_coughing,
		"is_intoxicated": player.is_intoxicated,
		"flashlight_battery": battery_val,
		"flashlight_on": light_on,
		"inventory": inv_snapshot,
	}
	_has_preserved_snapshot = true
	return _preserved_snapshot.duplicate(true)


func prepare_transition(player: Player, target_zone_id: StringName, target_spawn_id: StringName = &"spawn_default") -> bool:
	if target_zone_id == &"":
		return false
	capture_player_state(player)
	current_zone_id = target_zone_id
	pending_spawn_id = target_spawn_id
	EventBus.zone_transition_requested.emit(String(target_zone_id), String(target_spawn_id))
	return true


func apply_preserved_state(target_player: Player, item_registry: Dictionary = {}, spawn_position: Variant = null) -> bool:
	if target_player == null:
		return false

	if spawn_position is Vector3:
		target_player.global_position = spawn_position as Vector3

	if not _has_preserved_snapshot:
		return false

	target_player.health = clampf(float(_preserved_snapshot.get("health", target_player.max_health)), 0.0, target_player.max_health)
	target_player.stamina = clampf(float(_preserved_snapshot.get("stamina", target_player.max_stamina)), 0.0, target_player.max_stamina)
	target_player.is_exhausted = bool(_preserved_snapshot.get("is_exhausted", false))
	target_player.set_status(&"bleeding", bool(_preserved_snapshot.get("is_bleeding", false)))
	target_player.set_status(&"coughing", bool(_preserved_snapshot.get("is_coughing", false)))
	target_player.set_status(&"intoxicated", bool(_preserved_snapshot.get("is_intoxicated", false)))

	if target_player.flashlight_rig != null:
		target_player.flashlight_rig.battery = clampf(
			float(_preserved_snapshot.get("flashlight_battery", target_player.flashlight_rig.max_battery)),
			0.0,
			target_player.flashlight_rig.max_battery
		)
		target_player.flashlight_rig.set_enabled(bool(_preserved_snapshot.get("flashlight_on", false)))

	if target_player.inventory != null and not item_registry.is_empty():
		var inv_data: Array = _preserved_snapshot.get("inventory", []) as Array
		target_player.inventory.deserialize(inv_data, item_registry)

	return true


func has_preserved_state() -> bool:
	return _has_preserved_snapshot


func get_preserved_snapshot() -> Dictionary:
	return _preserved_snapshot.duplicate(true)


func transition_to_zone_scene(player: Player, target_zone_id: StringName, target_spawn_id: StringName = &"spawn_default", scene_override_path: String = "") -> Error:
	var target_path: String = scene_override_path if scene_override_path != "" else get_scene_path(target_zone_id)
	if target_path == "" or not ResourceLoader.exists(target_path):
		return ERR_FILE_NOT_FOUND
	prepare_transition(player, target_zone_id, target_spawn_id)
	return get_tree().change_scene_to_file(target_path)
