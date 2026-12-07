extends Node

## Sistema de persistência JSON para inventário, pistas, troféus, slots UUC e estado das zonas.

const DEFAULT_SAVE_DIR: String = "user://saves"

const ARCHETYPE_ENDINGS: Dictionary = {
	&"clara_youtuber": {
		"trophy_id": &"trophy_clara_sinal_revelado",
		"title": "Sinal Revelado",
		"summary": "Clara recuperou o cartão SD de Daniel no Bio-Lab e expôs a conspiração do Projeto Serra Negra ao UUC.",
	},
	&"sebastiao_cacador": {
		"trophy_id": &"trophy_tiao_presa_militar",
		"title": "A Fera Sob o Aço",
		"summary": "Tião descobriu a placa militar nas jaulas rompidas, provando que sua presa não era um bicho comum da mata.",
	},
	&"leo_espectro": {
		"trophy_id": &"trophy_leo_frequencia_oculta",
		"title": "Frequência Oculta",
		"summary": "Léo, Rafael e Bia cruzaram os registros EMF das turbinas da PCH-Tapera com os arquivos biológicos de 1986.",
	},
}

signal expedition_completed(profile_id: StringName, ending_data: Dictionary)

var save_directory: String = DEFAULT_SAVE_DIR
var active_profile_id: StringName = &"clara_youtuber"
var currency_brl: int = 100
var discovered_lore_ids: Array[StringName] = []
var unlocked_flags: Dictionary = {}
var zone_states: Dictionary = {}
var unlocked_trophies: Array[StringName] = []
var unlocked_characters: Array[StringName] = [
	&"clara_youtuber",
	&"sebastiao_cacador",
	&"leo_espectro",
]
var cached_player_state: Dictionary = {
	"health": 100.0,
	"stamina": 100.0,
	"statuses": {},
}
var cached_inventory: Array[Dictionary] = []


func set_save_directory(dir_path: String) -> void:
	save_directory = dir_path


func get_slot_path(slot_name: String) -> String:
	return save_directory.path_join("%s.json" % slot_name)


func reset_state() -> void:
	active_profile_id = &"clara_youtuber"
	currency_brl = 100
	discovered_lore_ids.clear()
	unlocked_flags.clear()
	zone_states.clear()
	unlocked_trophies.clear()
	unlocked_characters = [
		&"clara_youtuber",
		&"sebastiao_cacador",
		&"leo_espectro",
	]
	cached_player_state = {
		"health": 100.0,
		"stamina": 100.0,
		"statuses": {},
	}
	cached_inventory.clear()


func unlock_lore(lore_id: StringName) -> void:
	if lore_id != &"" and not discovered_lore_ids.has(lore_id):
		discovered_lore_ids.append(lore_id)
		EventBus.lore_collected.emit(lore_id)


func set_flag(flag_name: StringName, value: bool = true) -> void:
	unlocked_flags[String(flag_name)] = value


func has_flag(flag_name: StringName) -> bool:
	return bool(unlocked_flags.get(String(flag_name), false))


func set_zone_state(zone_id: StringName, key: String, value: Variant) -> void:
	var z_key: String = String(zone_id)
	if not zone_states.has(z_key):
		zone_states[z_key] = {}
	var z_dict: Dictionary = zone_states[z_key] as Dictionary
	z_dict[key] = value


func get_zone_state(zone_id: StringName, key: String, default_value: Variant = null) -> Variant:
	var z_key: String = String(zone_id)
	if not zone_states.has(z_key):
		return default_value
	var z_dict: Dictionary = zone_states[z_key] as Dictionary
	return z_dict.get(key, default_value)


func unlock_trophy(trophy_id: StringName) -> void:
	if trophy_id != &"" and not unlocked_trophies.has(trophy_id):
		unlocked_trophies.append(trophy_id)


func has_trophy(trophy_id: StringName) -> bool:
	return unlocked_trophies.has(trophy_id)


func get_ending_for_profile(profile_id: StringName = active_profile_id) -> Dictionary:
	if ARCHETYPE_ENDINGS.has(profile_id):
		return (ARCHETYPE_ENDINGS[profile_id] as Dictionary).duplicate(true)
	return {
		"trophy_id": StringName("trophy_%s_sobrevivente" % String(profile_id)),
		"title": "Sobrevivente da Serra Negra",
		"summary": "O agente UUC (%s) sobreviveu ao subsolo da PCH-Tapera e extraiu os dossiês de 1986." % String(profile_id),
	}


func complete_expedition(profile_id: StringName = active_profile_id) -> Dictionary:
	var ending: Dictionary = get_ending_for_profile(profile_id)
	var trophy_id: StringName = ending["trophy_id"] as StringName
	unlock_trophy(trophy_id)
	set_flag(&"expedition_completed", true)
	set_flag(StringName("ending_" + String(profile_id)), true)
	expedition_completed.emit(profile_id, ending)
	return ending


func unlock_character_slot(char_id: StringName) -> void:
	if char_id != &"" and not unlocked_characters.has(char_id):
		unlocked_characters.append(char_id)


func capture_runtime_state(player: Player = null, inventory: InventorySystem = null) -> Dictionary:
	if player != null:
		cached_player_state = {
			"health": player.health,
			"stamina": player.stamina,
			"statuses": {
				"bleeding": player.is_bleeding,
				"coughing": player.is_coughing,
				"intoxicated": player.is_intoxicated,
			},
		}
	if inventory != null:
		cached_inventory = inventory.serialize()

	var lore_strings: Array[String] = []
	for lid: StringName in discovered_lore_ids:
		lore_strings.append(String(lid))

	var trophy_strings: Array[String] = []
	for tid: StringName in unlocked_trophies:
		trophy_strings.append(String(tid))

	var char_strings: Array[String] = []
	for cid: StringName in unlocked_characters:
		char_strings.append(String(cid))

	return {
		"version": 1,
		"active_profile_id": String(active_profile_id),
		"currency_brl": currency_brl,
		"time_cycle": TimeCycleManager.serialize(),
		"player_state": cached_player_state.duplicate(true),
		"inventory": cached_inventory.duplicate(true),
		"discovered_lore_ids": lore_strings,
		"unlocked_flags": unlocked_flags.duplicate(true),
		"zone_states": zone_states.duplicate(true),
		"unlocked_trophies": trophy_strings,
		"unlocked_characters": char_strings,
	}


func save_game(slot_name: String = "slot_01", player: Player = null, inventory: InventorySystem = null) -> bool:
	var err: Error = DirAccess.make_dir_recursive_absolute(save_directory)
	if err != OK:
		push_warning("SaveSystem: falha ao criar diretório '%s' (erro %d)" % [save_directory, err])
		EventBus.save_completed.emit(slot_name, false)
		return false

	var payload: Dictionary = capture_runtime_state(player, inventory)
	var file_path: String = get_slot_path(slot_name)
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveSystem: falha ao abrir '%s' para escrita" % file_path)
		EventBus.save_completed.emit(slot_name, false)
		return false

	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	EventBus.save_completed.emit(slot_name, true)
	return true


func load_game(slot_name: String = "slot_01", player: Player = null, inventory: InventorySystem = null, item_registry: Dictionary = {}) -> bool:
	var file_path: String = get_slot_path(slot_name)
	if not FileAccess.file_exists(file_path):
		EventBus.load_completed.emit(slot_name, false)
		return false

	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		EventBus.load_completed.emit(slot_name, false)
		return false

	var json_text: String = file.get_as_text()
	file.close()

	var json: JSON = JSON.new()
	var parse_err: Error = json.parse(json_text)
	if parse_err != OK or not (json.data is Dictionary):
		push_warning("SaveSystem: JSON inválido em '%s'" % file_path)
		EventBus.load_completed.emit(slot_name, false)
		return false

	var data: Dictionary = json.data as Dictionary
	active_profile_id = StringName(str(data.get("active_profile_id", "clara_youtuber")))
	currency_brl = int(data.get("currency_brl", 100))

	if data.get("time_cycle") is Dictionary:
		TimeCycleManager.deserialize(data["time_cycle"] as Dictionary)

	if data.get("player_state") is Dictionary:
		cached_player_state = (data["player_state"] as Dictionary).duplicate(true)

	discovered_lore_ids.clear()
	for lid_v: Variant in (data.get("discovered_lore_ids", []) as Array):
		discovered_lore_ids.append(StringName(str(lid_v)))

	unlocked_flags = (data.get("unlocked_flags", {}) as Dictionary).duplicate(true)
	zone_states = (data.get("zone_states", {}) as Dictionary).duplicate(true)

	unlocked_trophies.clear()
	for tid_v: Variant in (data.get("unlocked_trophies", []) as Array):
		unlocked_trophies.append(StringName(str(tid_v)))

	unlocked_characters.clear()
	for cid_v: Variant in (data.get("unlocked_characters", []) as Array):
		unlocked_characters.append(StringName(str(cid_v)))

	cached_inventory.clear()
	for inv_v: Variant in (data.get("inventory", []) as Array):
		if inv_v is Dictionary:
			cached_inventory.append((inv_v as Dictionary).duplicate(true))

	if player != null:
		player.health = clampf(float(cached_player_state.get("health", player.max_health)), 0.0, player.max_health)
		player.stamina = clampf(float(cached_player_state.get("stamina", player.max_stamina)), 0.0, player.max_stamina)
		var statuses: Dictionary = cached_player_state.get("statuses", {}) as Dictionary
		player.set_status(&"bleeding", bool(statuses.get("bleeding", false)))
		player.set_status(&"coughing", bool(statuses.get("coughing", false)))
		player.set_status(&"intoxicated", bool(statuses.get("intoxicated", false)))

	if inventory != null:
		inventory.deserialize(cached_inventory, item_registry)

	EventBus.load_completed.emit(slot_name, true)
	return true


func has_save(slot_name: String = "slot_01") -> bool:
	return FileAccess.file_exists(get_slot_path(slot_name))


func delete_save(slot_name: String = "slot_01") -> bool:
	var path: String = get_slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK
