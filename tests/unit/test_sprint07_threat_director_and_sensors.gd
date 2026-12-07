extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")


func before_each() -> void:
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()
	ThreatDirector.reset_director()


func after_each() -> void:
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()
	ThreatDirector.reset_director()


func test_threat_director_decision_tree_and_fsm_escalation() -> void:
	# Z01 é segura
	assert_true(ThreatDirector.evaluate_spawn_profile(&"Z01_CidadeSegura", TimeCycleManager.Period.NOITE, 5, 0.9, 0.9).is_empty())

	# Z02 varia por turno, ruído e pistas
	var z02_day: Array[StringName] = ThreatDirector.evaluate_spawn_profile(&"Z02_EstacaoFerroviaria", TimeCycleManager.Period.DIA, 0, 0.1, 0.1)
	assert_eq(z02_day, [&"vigia"])

	var z02_night: Array[StringName] = ThreatDirector.evaluate_spawn_profile(&"Z02_EstacaoFerroviaria", TimeCycleManager.Period.NOITE, 4, 0.2, 0.2)
	assert_true(z02_night.has(&"vigia"))
	assert_true(z02_night.has(&"cao_feral"))
	assert_true(z02_night.has(&"fantasma"))

	# Z04 depende de drenagem
	assert_eq(ThreatDirector.evaluate_spawn_profile(&"Z04_GaleriasFluviais", TimeCycleManager.Period.DIA, 0, 0.1, 0.1, false), [&"jacare"])
	assert_true(ThreatDirector.evaluate_spawn_profile(&"Z04_GaleriasFluviais", TimeCycleManager.Period.DIA, 0, 0.1, 0.1, true).is_empty())

	# Z06 escala por turno e pistas
	assert_eq(ThreatDirector.evaluate_spawn_profile(&"Z06_BunkerMataAtlantica", TimeCycleManager.Period.DIA, 0, 0.0, 0.0), [&"vigia"])
	var z06_night_high: Array[StringName] = ThreatDirector.evaluate_spawn_profile(&"Z06_BunkerMataAtlantica", TimeCycleManager.Period.NOITE, 6, 0.2, 0.2)
	assert_true(z06_night_high.has(&"onca"))
	assert_true(z06_night_high.has(&"chupa_cabra"))
	assert_true(z06_night_high.has(&"lobisomem_alfa"))

	# FSM do ThreatDirector escala com estímulos (ex.: flash de câmera)
	assert_eq(ThreatDirector.get_current_alert_state(), &"Calm")
	var bus: Node = get_node("/root/EventBus")
	watch_signals(bus)
	ThreatDirector.emit_camera_flash(Vector3.ZERO, 16.0)
	assert_ne(ThreatDirector.get_current_alert_state(), &"Calm")
	assert_signal_emitted(bus, "threat_alert_changed")


func test_vision_cone_and_hearing_radius_sensors() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.global_position = Vector3(0.0, 0.0, -10.0)

	var cone: VisionCone3D = add_child_autofree(VisionCone3D.new())
	cone.check_line_of_sight = false
	cone.global_position = Vector3.ZERO
	cone.view_distance = 12.0
	cone.fov_degrees = 60.0

	# À frente (-Z) dentro de 12m -> detecta
	assert_true(cone.can_see_target(player))

	# Atrás (+Z) -> fora do cone
	player.global_position = Vector3(0.0, 0.0, 8.0)
	assert_false(cone.can_see_target(player))

	# Alcance com lanterna vs agachado
	player.global_position = Vector3(0.0, 0.0, -15.0)
	assert_false(cone.can_see_target(player))
	player.flashlight_rig.set_enabled(true)
	assert_true(cone.can_see_target(player), "Lanterna ligada deve ampliar distância de detecção visual")
	player.flashlight_rig.set_enabled(false)
	player.set_crouching(true)
	assert_lt(cone.get_effective_view_distance(player), cone.view_distance)

	# Sensor auditivo capta tosse e flash de câmera
	var ear: HearingRadius = add_child_autofree(HearingRadius.new())
	ear.global_position = Vector3(5.0, 0.0, 0.0)
	watch_signals(ear)

	EventBus.noise_emitted.emit(Vector3(0.0, 0.0, 0.0), 18.0, 0.9, &"cough")
	assert_true(ear.has_stimulus)
	assert_eq(ear.last_stimulus_tag, &"cough")
	assert_signal_emitted(ear, "sound_heard")

	ear.clear_stimulus()
	ThreatDirector.emit_camera_flash(Vector3(1.0, 0.0, 0.0), 16.0)
	assert_true(ear.has_stimulus)
	assert_signal_emitted(ear, "flash_detected")
