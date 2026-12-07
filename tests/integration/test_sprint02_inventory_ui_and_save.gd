extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const CHAR_SELECT_SCENE: PackedScene = preload("res://scenes/ui/CharacterSelectUI.tscn")
const TEST_SAVE_DIR: String = "res://temp_assets/test_saves"


func before_each() -> void:
	SaveSystem.set_save_directory(TEST_SAVE_DIR)
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func after_each() -> void:
	SaveSystem.delete_save("test_slot")
	SaveSystem.set_save_directory(SaveSystem.DEFAULT_SAVE_DIR)
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func _build_item_registry() -> Dictionary:
	var registry: Dictionary = {}
	var dir: DirAccess = DirAccess.open("res://data/items")
	if dir != null:
		dir.list_dir_begin()
		var fname: String = dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".tres"):
				var item: ItemData = ResourceLoader.load("res://data/items".path_join(fname)) as ItemData
				if item != null:
					registry[item.id] = item
			fname = dir.get_next()
		dir.list_dir_end()
	return registry


func test_inventory_system_stacking_limits_and_consumables() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	var inv: InventorySystem = player.inventory
	assert_not_null(inv)

	var clara: CharacterProfile = ResourceLoader.load("res://data/characters/01_clara_youtuber.tres") as CharacterProfile
	inv.configure_for_profile(clara)
	assert_eq(inv.max_slots, 6)
	assert_true(inv.has_item(&"dslr_camera"))
	assert_true(inv.has_item(&"directional_mic"))
	assert_eq(inv.get_used_slots_count(), 2)

	var battery: ItemData = ResourceLoader.load("res://data/items/battery_pack.tres") as ItemData
	var bandage: ItemData = ResourceLoader.load("res://data/items/bandage.tres") as ItemData
	var filter: ItemData = ResourceLoader.load("res://data/items/mask_filter.tres") as ItemData

	var added_bat: int = inv.add_item(battery, 3)
	assert_eq(added_bat, 3)
	assert_eq(inv.get_item_count(&"battery_pack"), 3)
	assert_eq(inv.get_used_slots_count(), 3, "Itens empilháveis devem ocupar 1 slot até max_stack")

	inv.add_item(bandage, 2)
	inv.add_item(filter, 1)

	# Testa uso de curativo (cura + remove sangramento)
	player.health = 50.0
	player.set_status(&"bleeding", true)
	assert_true(inv.use_item(&"bandage", player, player.flashlight_rig))
	assert_false(player.is_bleeding)
	assert_eq(player.health, 80.0)
	assert_eq(inv.get_item_count(&"bandage"), 1)

	# Testa uso de bateria
	player.flashlight_rig.battery = 20.0
	assert_true(inv.use_item(&"battery_pack", player, player.flashlight_rig))
	assert_eq(player.flashlight_rig.battery, 70.0)
	assert_eq(inv.get_item_count(&"battery_pack"), 2)

	# Testa uso de filtro
	player.set_status(&"coughing", true)
	player.set_status(&"intoxicated", true)
	assert_true(inv.use_item(&"mask_filter", player, player.flashlight_rig))
	assert_false(player.is_coughing)
	assert_false(player.is_intoxicated)
	assert_eq(inv.get_item_count(&"mask_filter"), 0)


func test_character_select_ui_roster_and_dynamic_slot_expansion() -> void:
	var ui: CharacterSelectUI = add_child_autofree(CHAR_SELECT_SCENE.instantiate() as CharacterSelectUI)
	assert_eq(ui.profiles.size(), 9, "UI deve carregar os 9 perfis ordenados")
	assert_eq(ui.get_unlocked_profiles().size(), 3, "Inicialmente 3 pilotos desbloqueados")

	# Slot 04 inicia bloqueado
	assert_true(ui.select_profile_by_id(&"arnaldo_folclore"))
	assert_false(ui.confirm_current_selection(), "Não deve confirmar slot 04-09 bloqueado")

	# Slot 01 inicia liberado
	watch_signals(ui)
	assert_true(ui.select_profile_by_id(&"clara_youtuber"))
	assert_true(ui.confirm_current_selection())
	assert_signal_emitted(ui, "profile_confirmed")

	# Desbloqueio dinâmico do slot 06 (Eng. Helena) sem alterar código-núcleo
	assert_true(ui.set_slot_unlocked(&"helena_eng", true))
	assert_eq(ui.get_unlocked_profiles().size(), 4)
	assert_true(ui.select_profile_by_id(&"helena_eng"))
	assert_true(ui.confirm_current_selection(), "Slot expandido deve ser selecionável imediatamente")

	# Adição dinâmica de um perfil extra em runtime
	var custom_profile: CharacterProfile = CharacterProfile.new()
	custom_profile.id = &"test_custom_uuc"
	custom_profile.slot_index = 10
	custom_profile.codename = "Agente Extra"
	custom_profile.is_playable_unlocked = true
	ui.add_profile_runtime(custom_profile)
	assert_true(ui.select_profile_by_id(&"test_custom_uuc"))
	assert_true(ui.confirm_current_selection())


func test_save_system_roundtrip_json_persistence() -> void:
	var registry: Dictionary = _build_item_registry()
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	var inv: InventorySystem = player.inventory

	var tiao: CharacterProfile = ResourceLoader.load("res://data/characters/02_sebastiao_cacador.tres") as CharacterProfile
	inv.configure_for_profile(tiao)
	inv.add_item(registry[&"bandage"] as ItemData, 2)

	player.health = 64.5
	player.stamina = 42.0
	player.set_status(&"bleeding", true)

	TimeCycleManager.set_period(TimeCycleManager.Period.NOITE, 3)
	SaveSystem.active_profile_id = &"sebastiao_cacador"
	SaveSystem.currency_brl = 245
	SaveSystem.unlock_lore(&"manifesto_carga_s09")
	SaveSystem.set_flag(&"clue_vagao_s09_lido", true)
	SaveSystem.set_zone_state(&"Z03_CasasDeMaquinas", "power_restored", true)
	SaveSystem.unlock_trophy(&"tiao_first_track")
	SaveSystem.unlock_character_slot(&"helena_eng")

	assert_true(SaveSystem.save_game("test_slot", player, inv), "SaveSystem deve gravar JSON com sucesso")
	assert_true(SaveSystem.has_save("test_slot"))

	# Limpa tudo antes de carregar para garantir desserialização real
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()
	inv.clear_inventory()
	player.health = 100.0
	player.stamina = 100.0
	player.set_status(&"bleeding", false)

	assert_true(SaveSystem.load_game("test_slot", player, inv, registry), "SaveSystem deve carregar JSON salvo")
	assert_eq(SaveSystem.active_profile_id, &"sebastiao_cacador")
	assert_eq(SaveSystem.currency_brl, 245)
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.NOITE)
	assert_eq(TimeCycleManager.day_count, 3)
	assert_almost_eq(player.health, 64.5, 0.01)
	assert_almost_eq(player.stamina, 42.0, 0.01)
	assert_true(player.is_bleeding)
	assert_true(inv.has_item(&"shotgun_cal20"))
	assert_eq(inv.get_item_count(&"bandage"), 2)
	assert_true(SaveSystem.discovered_lore_ids.has(&"manifesto_carga_s09"))
	assert_true(SaveSystem.has_flag(&"clue_vagao_s09_lido"))
	assert_true(bool(SaveSystem.get_zone_state(&"Z03_CasasDeMaquinas", "power_restored", false)))
	assert_true(SaveSystem.unlocked_trophies.has(&"tiao_first_track"))
	assert_true(SaveSystem.unlocked_characters.has(&"helena_eng"))
