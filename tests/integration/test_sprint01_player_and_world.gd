extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const ENV_SCENE: PackedScene = preload("res://scenes/world/EnvironmentAlanWake.tscn")
const STAGE_SCENE: PackedScene = preload("res://scenes/world/TaperaTestStage.tscn")

const ACTIONS_TO_RESET: Array[StringName] = [
	&"move_forward",
	&"move_backward",
	&"move_left",
	&"move_right",
	&"sprint",
	&"crouch",
	&"flashlight",
	&"inspect_camera",
]


func after_each() -> void:
	for action_name: StringName in ACTIONS_TO_RESET:
		if Input.is_action_pressed(action_name):
			Input.action_release(action_name)


func _spawn_player_with_floor() -> Player:
	var root: Node3D = add_child_autofree(Node3D.new())
	var body: StaticBody3D = StaticBody3D.new()
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40.0, 0.5, 40.0)
	col.shape = box
	body.position = Vector3(0.0, -0.25, 0.0)
	body.add_child(col)
	root.add_child(body)

	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.05, 0.0)
	root.add_child(player)
	return player


func test_player_fsm_transitions_and_crouch_collision() -> void:
	var player: Player = _spawn_player_with_floor()
	assert_eq(player.get_current_state_name(), &"Idle", "Player deve iniciar em Idle")
	assert_false(player.standing_collision.disabled)
	assert_true(player.crouching_collision.disabled)

	# Idle -> Walk
	Input.action_press(&"move_forward")
	player.state_machine._physics_process(0.016)
	assert_eq(player.get_current_state_name(), &"Walk", "Movimento deve transicionar para Walk")

	# Walk -> Sprint
	Input.action_press(&"sprint")
	player.state_machine._physics_process(0.016)
	assert_eq(player.get_current_state_name(), &"Sprint", "Segurar sprint andando deve ir para Sprint")

	# Sprint -> Walk (soltar sprint)
	Input.action_release(&"sprint")
	player.state_machine._physics_process(0.016)
	assert_eq(player.get_current_state_name(), &"Walk")

	# Walk -> Idle (soltar movimento)
	Input.action_release(&"move_forward")
	player.state_machine._physics_process(0.016)
	assert_eq(player.get_current_state_name(), &"Idle")

	# Idle -> Crouch
	Input.action_press(&"crouch")
	player.state_machine._physics_process(0.016)
	Input.action_release(&"crouch")
	assert_eq(player.get_current_state_name(), &"Crouch", "Ação crouch deve ativar estado Crouch")
	assert_true(player.is_crouching)
	assert_true(player.standing_collision.disabled)
	assert_false(player.crouching_collision.disabled)

	# Crouch -> Idle
	Input.action_press(&"crouch")
	player.state_machine._physics_process(0.016)
	Input.action_release(&"crouch")
	assert_eq(player.get_current_state_name(), &"Idle", "Segundo crouch deve retornar para Idle")
	assert_false(player.is_crouching)


func test_player_stamina_exhaustion_and_physiological_statuses() -> void:
	var player: Player = _spawn_player_with_floor()
	var bus: Node = get_node("/root/EventBus")
	watch_signals(bus)

	# Drena toda estamina para verificar exaustão e recuperação
	player.consume_stamina(10.0)
	assert_eq(player.stamina, 0.0)
	assert_true(player.is_exhausted)
	assert_false(player.can_sprint(), "Jogador exausto não pode correr")

	# Regenera abaixo do limiar (25.0): continua exausto
	player.regenerate_stamina(1.0, 20.0)
	assert_true(player.is_exhausted)

	# Regenera acima do limiar: sai de exaustão
	player.regenerate_stamina(1.0, 10.0)
	assert_false(player.is_exhausted)
	assert_true(player.can_sprint())

	# Sangramento reduz velocidade efetiva e drena HP
	var base_eff: float = player.get_effective_speed(player.walk_speed)
	player.set_status(&"bleeding", true)
	assert_lt(player.get_effective_speed(player.walk_speed), base_eff)
	var hp_before: float = player.health
	player._physics_process(1.0)
	assert_lt(player.health, hp_before, "Sangramento deve reduzir saúde ao longo do tempo")
	player.set_status(&"bleeding", false)

	# Intoxicação reduz regeneração de estamina pela metade
	player.stamina = 40.0
	player.set_status(&"intoxicated", true)
	player.regenerate_stamina(1.0, 20.0)
	assert_almost_eq(player.stamina, 50.0, 0.05, "Intoxicação deve reduzir regeneração pela metade")
	player.set_status(&"intoxicated", false)

	# Tosse emite ruído no EventBus
	player.set_status(&"coughing", true)
	player._physics_process(0.1)
	assert_signal_emitted(bus, "noise_emitted")


func test_flashlight_battery_and_volumetric_cone() -> void:
	var player: Player = _spawn_player_with_floor()
	var rig: FlashlightRig = player.flashlight_rig
	assert_not_null(rig)
	assert_false(rig.is_on)
	assert_almost_eq(rig.get_cone_alpha(), 0.0, 0.001)

	rig.toggle()
	assert_true(rig.is_on)
	assert_true(rig.spot_light.visible)
	assert_true(rig.cone_mesh.visible)
	assert_gt(rig.get_cone_alpha(), 0.05)

	var bat_before: float = rig.battery
	rig._physics_process(2.0)
	assert_lt(rig.battery, bat_before, "Lanterna ligada deve consumir bateria")

	# Esgotar bateria deve desligar lanterna automaticamente
	rig._physics_process(100.0)
	assert_eq(rig.battery, 0.0)
	assert_false(rig.is_on)
	assert_almost_eq(rig.get_cone_alpha(), 0.0, 0.001)

	rig.recharge(50.0)
	assert_eq(rig.battery, 50.0)


func test_hybrid_camera_ots_and_first_person_tool_mode() -> void:
	var player: Player = _spawn_player_with_floor()
	assert_false(player.is_first_person_mode)
	assert_gt(player.camera_pivot.position.x, 0.2, "Câmera OTS deve estar deslocada para o ombro direito")
	assert_gt(player.spring_arm.spring_length, 1.5)
	assert_true(player.visual_root.visible)

	# Entra no Modo Ferramenta (1ª Pessoa)
	player.set_active_tool(Player.ToolType.BINOCULAR)
	player.set_first_person_mode(true)
	for _i: int in range(30):
		player._physics_process(0.05)

	assert_true(player.is_first_person_mode)
	assert_false(player.visual_root.visible, "Malha do jogador deve ficar oculta em 1ª pessoa")
	assert_lt(player.spring_arm.spring_length, 0.1)
	assert_almost_eq(player.camera.fov, player.binocular_fov, 1.5)

	# Retorna para 3ª Pessoa Over-the-Shoulder
	player.set_first_person_mode(false)
	for _i: int in range(30):
		player._physics_process(0.05)

	assert_false(player.is_first_person_mode)
	assert_true(player.visual_root.visible)
	assert_almost_eq(player.spring_arm.spring_length, player.ots_arm_length, 0.1)
	assert_almost_eq(player.camera.fov, player.ots_fov, 1.5)

	# Valida entrada via evento de ação inspect_camera
	var press_ev: InputEventAction = InputEventAction.new()
	press_ev.action = &"inspect_camera"
	press_ev.pressed = true
	player._unhandled_input(press_ev)
	assert_true(player.is_first_person_mode)

	var release_ev: InputEventAction = InputEventAction.new()
	release_ev.action = &"inspect_camera"
	release_ev.pressed = false
	player._unhandled_input(release_ev)
	assert_false(player.is_first_person_mode)


func test_world_environment_alan_wake_and_stage_load() -> void:
	var env_ctrl: TaperaEnvironmentController = add_child_autofree(ENV_SCENE.instantiate() as TaperaEnvironmentController)
	assert_not_null(env_ctrl)
	assert_not_null(env_ctrl.world_environment)
	var env: Environment = env_ctrl.world_environment.environment
	assert_true(env.fog_enabled, "Neblina deve estar habilitada")
	assert_eq(env.fog_mode, Environment.FOG_MODE_EXPONENTIAL, "Neblina deve usar modo exponencial")
	assert_almost_eq(env.fog_light_color.r, 0.231, 0.02)
	assert_almost_eq(env.fog_light_color.g, 0.322, 0.02)
	assert_almost_eq(env.fog_light_color.b, 0.420, 0.02)
	assert_between(env.fog_density, 0.02, 0.08, "Densidade da neblina deve limitar visibilidade entre ~35m e ~70m")

	var stage: Node3D = add_child_autofree(STAGE_SCENE.instantiate() as Node3D)
	assert_not_null(stage, "TaperaTestStage deve instanciar sem erros")
