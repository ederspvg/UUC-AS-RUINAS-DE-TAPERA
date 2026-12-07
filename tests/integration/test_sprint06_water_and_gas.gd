extends GutTest

const Z04_SCENE: PackedScene = preload("res://scenes/world/zones/Z04_GaleriasFluviais.tscn")
const Z05_SCENE: PackedScene = preload("res://scenes/world/zones/Z05_GaleriasSubterraneas.tscn")


func before_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()
	TimeCycleManager.reset_cycle()


func after_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()
	TimeCycleManager.reset_cycle()


func test_z04_fluvial_water_slows_player_and_valve_drains_passage() -> void:
	var z04: Z04GaleriasFluviais = add_child_autofree(Z04_SCENE.instantiate() as Z04GaleriasFluviais)
	assert_not_null(z04)
	assert_false(z04.water_volume.is_drained)

	var normal_speed: float = z04.player.get_effective_speed(z04.player.walk_speed)
	z04.water_volume.apply_submersion(z04.player, true)
	var submerged_speed: float = z04.player.get_effective_speed(z04.player.walk_speed)
	assert_lt(submerged_speed, normal_speed, "Água alta deve reduzir velocidade do jogador")
	assert_almost_eq(submerged_speed, normal_speed * z04.water_volume.water_slow_multiplier, 0.05)

	# Passagem para Z05 bloqueada antes de drenar
	assert_false(z04.transition_to_subterranean.interact(z04.player))

	# Ativa válvula de drenagem
	watch_signals(z04.drainage_valve)
	watch_signals(z04.water_volume)
	assert_true(z04.drainage_valve.interact(z04.player))
	assert_signal_emitted(z04.drainage_valve, "valve_activated")
	assert_signal_emitted_with_parameters(z04.water_volume, "water_level_changed", [true])
	assert_true(z04.water_volume.is_drained)
	assert_almost_eq(z04.water_volume.water_mesh.position.y, z04.water_volume.drained_water_y, 0.01)
	assert_almost_eq(z04.player.get_effective_speed(z04.player.walk_speed), normal_speed, 0.01)
	assert_true(SaveSystem.has_flag(&"z04_galleries_drained"))
	assert_true(SaveSystem.has_flag(&"zone_unlocked_z05"))
	assert_true(bool(SaveSystem.get_zone_state(&"Z04_GaleriasFluviais", "drained", false)))

	# Passagem para Z05 liberada
	assert_true(z04.transition_to_subterranean.interact(z04.player))


func test_z05_subterranean_procedural_generation_and_foreman_diary() -> void:
	var z05: Z05GaleriasSubterraneas = add_child_autofree(Z05_SCENE.instantiate() as Z05GaleriasSubterraneas)
	assert_not_null(z05)
	assert_true(bool(z05.generated_layout.get("connected", false)))
	assert_not_null(z05.generator.generated_root)
	assert_gt(z05.generator.generated_root.get_child_count(), 5)

	assert_true(z05.foreman_diary_pickup.interact(z05.player))
	assert_true(SaveSystem.discovered_lore_ids.has(&"diario_capataz_z05"))
	assert_true(SaveSystem.has_flag(&"clue_tuneis_pre_existentes_z05"))


func test_toxic_gas_pocket_consumes_mask_filter_then_triggers_cough_noise() -> void:
	var z05: Z05GaleriasSubterraneas = add_child_autofree(Z05_SCENE.instantiate() as Z05GaleriasSubterraneas)
	var player: Player = z05.player
	var pocket: ToxicGasPocket = z05.gas_pocket
	var filter_item: ItemData = ResourceLoader.load("res://data/items/mask_filter.tres") as ItemData
	var bus: Node = get_node("/root/EventBus")

	player.inventory.add_item(filter_item, 1)
	assert_true(player.toggle_mask(), "Equipar máscara deve consumir 1 filtro e ativar proteção")
	assert_eq(player.inventory.get_item_count(&"mask_filter"), 0)
	assert_true(player.has_active_gas_protection())
	assert_almost_eq(player.mask_filter_charge, 100.0, 0.01)

	watch_signals(pocket)
	watch_signals(bus)

	# 4s protegido no gás: consome filtro (100 -> 40), sem tosse
	pocket.set_occupant(player, true)
	pocket.process_exposure(4.0)
	assert_almost_eq(player.mask_filter_charge, 40.0, 0.05)
	assert_false(player.is_coughing)
	assert_false(player.is_intoxicated)
	assert_signal_emitted(pocket, "filter_consumed")

	# Mais 4s esgota o filtro; exposição seguinte dispara tosse e ruído no EventBus
	pocket.process_exposure(4.0)
	assert_almost_eq(player.mask_filter_charge, 0.0, 0.01)
	assert_false(player.has_active_gas_protection())

	pocket.process_exposure(1.1)
	assert_true(player.is_coughing)
	assert_true(player.is_intoxicated)
	assert_signal_emitted(pocket, "gas_cough_triggered")
	assert_signal_emitted(bus, "noise_emitted")
