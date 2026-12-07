extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")


func before_each() -> void:
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()
	ZoneRouter.reset_router()
	ThreatDirector.reset_director()


func after_each() -> void:
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()
	ZoneRouter.reset_router()
	ThreatDirector.reset_director()


func test_security_guard_radio_triggers_forest_ranger_penalty() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.global_position = Vector3(0.0, 0.0, -6.0)

	var guard: SecurityGuardNPC = add_child_autofree(SecurityGuardNPC.new())
	guard.global_position = Vector3.ZERO
	guard.vision_cone.check_line_of_sight = false
	guard.radio_call_duration = 2.0
	guard.fine_brl = 40

	SaveSystem.currency_brl = 100
	TimeCycleManager.set_period(TimeCycleManager.Period.NOITE, 1)

	watch_signals(guard)
	assert_eq(guard.get_current_state_name(), &"Patrol")

	# Detecta jogador -> entra em RadioCall
	guard.state_machine._physics_process(0.016)
	assert_eq(guard.get_current_state_name(), &"RadioCall", "Vigia ao confirmar jogador deve iniciar chamada de rádio")

	# Completa barra de rádio -> aciona Guarda Florestal (multa, avança turno e prepara retorno a Z01)
	guard.state_machine._physics_process(1.0)
	guard.state_machine._physics_process(1.1)

	assert_signal_emitted(guard, "forest_ranger_called")
	assert_eq(guard.ranger_triggered_count, 1)
	assert_eq(SaveSystem.currency_brl, 60)
	assert_true(SaveSystem.has_flag(&"fined_by_forest_ranger"))
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.MADRUGADA)
	assert_eq(ZoneRouter.current_zone_id, &"Z01_CidadeSegura")


func test_threats_react_to_cough_and_flash_and_apply_layer2_rules() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.global_position = Vector3(2.0, 0.0, 2.0)

	# Ocupante hostil investiga som de tosse
	var squatter: HostileSquatterNPC = add_child_autofree(HostileSquatterNPC.new())
	squatter.global_position = Vector3(8.0, 0.0, 2.0)
	squatter.vision_cone.check_line_of_sight = false
	assert_eq(squatter.get_current_state_name(), &"Patrol")

	EventBus.noise_emitted.emit(player.global_position, 18.0, 0.9, &"cough")
	assert_eq(squatter.get_current_state_name(), &"Investigate", "Ocupante deve investigar tosse")
	assert_eq(squatter.investigate_target, player.global_position)

	# Cão feral investiga flash de câmera e causa dano + sangramento em alcance de ataque
	var dog: FeralDogNPC = add_child_autofree(FeralDogNPC.new())
	dog.global_position = Vector3(2.5, 0.0, 2.0)
	dog.vision_cone.check_line_of_sight = false
	ThreatDirector.emit_camera_flash(player.global_position, 16.0)
	assert_eq(dog.get_current_state_name(), &"Investigate")
	var hp_before: float = player.health
	assert_true(dog.perform_attack(player))
	assert_lt(player.health, hp_before)
	assert_true(player.is_bleeding)

	# Jacaré ativo em água alta e inativo quando drenada
	var caiman: GiantCaimanNPC = add_child_autofree(GiantCaimanNPC.new())
	assert_true(caiman.refresh_water_activity())
	SaveSystem.set_flag(&"z04_galleries_drained", true)
	assert_false(caiman.refresh_water_activity())

	# Onça inativa de dia e ativa à noite
	var jaguar: JaguarPredatorNPC = add_child_autofree(JaguarPredatorNPC.new())
	TimeCycleManager.set_period(TimeCycleManager.Period.DIA, 1)
	assert_false(jaguar.refresh_nocturnal_activity())
	TimeCycleManager.set_period(TimeCycleManager.Period.NOITE, 1)
	assert_true(jaguar.refresh_nocturnal_activity())
