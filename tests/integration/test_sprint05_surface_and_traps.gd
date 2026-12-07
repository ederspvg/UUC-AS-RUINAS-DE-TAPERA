extends GutTest

const Z02_SCENE: PackedScene = preload("res://scenes/world/zones/Z02_EstacaoFerroviaria.tscn")
const Z03_SCENE: PackedScene = preload("res://scenes/world/zones/Z03_CasasDeMaquinas.tscn")


func before_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()
	TimeCycleManager.reset_cycle()


func after_each() -> void:
	SaveSystem.reset_state()
	ZoneRouter.reset_router()
	TimeCycleManager.reset_cycle()


func test_z02_station_loads_and_collects_secret_manifests() -> void:
	var z02: Z02EstacaoFerroviaria = add_child_autofree(Z02_SCENE.instantiate() as Z02EstacaoFerroviaria)
	assert_not_null(z02)
	assert_eq(z02.clock_time_label, "03:14")
	assert_true(z02.sealed_wagon_codes.has("CARGA S-09"))
	assert_true(z02.sealed_wagon_codes.has("PCH-TAPERA"))

	assert_true(z02.manifesto_pickup.interact(z02.player))
	assert_true(z02.bilhete_pickup.interact(z02.player))
	assert_true(SaveSystem.discovered_lore_ids.has(&"manifesto_carga_s09"))
	assert_true(SaveSystem.discovered_lore_ids.has(&"bilhete_operario_z02"))
	assert_true(SaveSystem.has_flag(&"clue_vagao_s09_lido"))
	assert_true(SaveSystem.has_flag(&"clue_cheiro_vagoes_z02"))


func test_z03_fuse_puzzle_unlocks_fluvial_floodgates() -> void:
	var z03: Z03CasasDeMaquinas = add_child_autofree(Z03_SCENE.instantiate() as Z03CasasDeMaquinas)
	assert_not_null(z03)

	# Comporta para Z04 começa travada sem energia
	assert_false(z03.fuse_panel.is_powered)
	assert_false(z03.transition_to_fluvial.interact(z03.player), "Comporta Z04 deve iniciar travada")

	# Coleta os 2 fusíveis industriais
	assert_true(z03.fuse_pickup_a.interact(z03.player))
	assert_true(z03.fuse_pickup_b.interact(z03.player))
	assert_eq(z03.player.inventory.get_item_count(&"industrial_fuse"), 2)

	# Insere 1º fusível: ainda sem energia
	assert_true(z03.fuse_panel.interact(z03.player))
	assert_eq(z03.fuse_panel.installed_fuses, 1)
	assert_false(z03.fuse_panel.is_powered)
	assert_false(z03.transition_to_fluvial.interact(z03.player))

	# Insere 2º fusível: restaura energia e destrava comportas Z04
	watch_signals(z03.fuse_panel)
	assert_true(z03.fuse_panel.interact(z03.player))
	assert_signal_emitted(z03.fuse_panel, "power_restored")
	assert_true(z03.fuse_panel.is_powered)
	assert_eq(z03.player.inventory.get_item_count(&"industrial_fuse"), 0)
	assert_true(SaveSystem.has_flag(&"z03_power_restored"))
	assert_true(SaveSystem.has_flag(&"zone_unlocked_z04"))
	assert_true(bool(SaveSystem.get_zone_state(&"Z03_CasasDeMaquinas", "power_restored", false)))
	assert_true(z03.fuse_panel.industrial_lights[0].visible)

	# Comporta Z04 agora libera transição
	assert_true(z03.transition_to_fluvial.interact(z03.player))

	# Coleta planta elétrica de Z03
	assert_true(z03.blueprint_pickup.interact(z03.player))
	assert_true(SaveSystem.has_flag(&"clue_ramal_alta_tensao_z03"))


func test_layer1_rotten_floor_trap_creaks_before_collapse_and_rusty_iron_bleeds() -> void:
	var z03: Z03CasasDeMaquinas = add_child_autofree(Z03_SCENE.instantiate() as Z03CasasDeMaquinas)
	var trap: RottenFloorTrap = z03.rotten_floor_trap
	var iron: RustyIronHazard = z03.rusty_iron_hazard
	var player: Player = z03.player
	var bus: Node = get_node("/root/EventBus")

	watch_signals(trap)
	watch_signals(bus)

	# Sair antes de 0.8s evita colapso, mas emite aviso de rangido e ruído
	trap.step_on(player)
	assert_true(trap.is_creaking)
	assert_signal_emitted(trap, "creak_warning_started")
	assert_signal_emitted(bus, "noise_emitted")
	trap._physics_process(0.4)
	assert_false(trap.is_collapsed)
	trap.step_off(player)
	trap._physics_process(0.8)
	assert_false(trap.is_collapsed, "Sair antes de 0.8s deve cancelar queda")
	assert_eq(player.health, player.max_health)

	# Permanecer >= 0.8s derruba o piso, aplica dano e sangramento
	trap.step_on(player)
	trap._physics_process(0.85)
	assert_true(trap.is_collapsed)
	assert_signal_emitted(trap, "floor_collapsed")
	assert_true(trap.support_collider.disabled)
	assert_lt(player.health, player.max_health)
	assert_true(player.is_bleeding)

	# Ferragem cortante também causa dano e ativa sangramento
	player.set_status(&"bleeding", false)
	var hp_before_iron: float = player.health
	assert_true(iron.trigger_contact(player))
	assert_lt(player.health, hp_before_iron)
	assert_true(player.is_bleeding)
