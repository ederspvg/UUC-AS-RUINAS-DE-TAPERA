extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")


func before_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()


func after_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()


func _build_item_registry() -> Dictionary:
	var reg: Dictionary = {}
	for fname: String in ["dslr_camera.tres", "battery_pack.tres", "bandage.tres"]:
		var item: ItemData = ResourceLoader.load("res://data/items".path_join(fname)) as ItemData
		if item != null:
			reg[item.id] = item
	return reg


func test_zone_transition_flag_gate_and_player_state_preservation() -> void:
	var registry: Dictionary = _build_item_registry()

	var source_player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	source_player.health = 62.5
	source_player.stamina = 38.0
	source_player.set_status(&"bleeding", true)
	source_player.set_status(&"coughing", true)
	source_player.flashlight_rig.battery = 44.0
	source_player.flashlight_rig.set_enabled(true)
	source_player.inventory.add_item(registry[&"dslr_camera"] as ItemData, 1)
	source_player.inventory.add_item(registry[&"battery_pack"] as ItemData, 3)

	var portal: ZoneTransition = add_child_autofree(ZoneTransition.new())
	portal.target_zone_id = &"Z05_GaleriasSubterraneas"
	portal.target_spawn_id = &"spawn_norte"
	portal.required_flag = &"clue_flooded_galleries_z04"
	portal.change_scene_immediately = false

	watch_signals(portal)
	assert_false(portal.interact(source_player), "Transição deve bloquear sem flag obrigatória")
	assert_signal_emitted(portal, "transition_blocked")

	SaveSystem.set_flag(&"clue_flooded_galleries_z04", true)
	assert_true(portal.interact(source_player), "Transição deve liberar com flag ativa")
	assert_signal_emitted_with_parameters(portal, "transition_executed", [&"Z05_GaleriasSubterraneas", &"spawn_norte"])
	assert_true(ZoneRouter.has_preserved_state())
	assert_eq(ZoneRouter.current_zone_id, &"Z05_GaleriasSubterraneas")

	# Simula novo Player carregado na zona destino
	var target_player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	var target_spawn: Vector3 = Vector3(12.0, 0.2, -8.0)
	assert_true(ZoneRouter.apply_preserved_state(target_player, registry, target_spawn))

	assert_eq(target_player.global_position, target_spawn)
	assert_almost_eq(target_player.health, 62.5, 0.01)
	assert_almost_eq(target_player.stamina, 38.0, 0.01)
	assert_true(target_player.is_bleeding)
	assert_true(target_player.is_coughing)
	assert_almost_eq(target_player.flashlight_rig.battery, 44.0, 0.01)
	assert_true(target_player.flashlight_rig.is_on)
	assert_true(target_player.inventory.has_item(&"dslr_camera"))
	assert_eq(target_player.inventory.get_item_count(&"battery_pack"), 3)
