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


func test_telekinetic_ghost_lights_rigidbody_and_flash_stun() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.global_position = Vector3(0.0, 0.0, 0.0)
	player.flashlight_rig.set_enabled(true)

	var scene_light: OmniLight3D = add_child_autofree(OmniLight3D.new())
	scene_light.global_position = Vector3(2.0, 2.0, 0.0)
	scene_light.visible = true

	var prop: RigidBody3D = add_child_autofree(RigidBody3D.new())
	var prop_col: CollisionShape3D = CollisionShape3D.new()
	prop_col.shape = BoxShape3D.new()
	prop.add_child(prop_col)
	prop.global_position = Vector3(1.5, 0.5, 0.0)

	var ghost: TelekineticGhostNPC = ThreatDirector.create_threat_instance(&"fantasma") as TelekineticGhostNPC
	add_child_autofree(ghost)
	ghost.global_position = Vector3(4.0, 0.0, 0.0)

	watch_signals(ghost)
	var turned_off: int = ghost.extinguish_nearby_lights(player, [scene_light])
	assert_eq(turned_off, 2, "Fantasma deve apagar lanterna e luz próxima")
	assert_false(player.flashlight_rig.is_on)
	assert_false(scene_light.visible)
	assert_signal_emitted_with_parameters(ghost, "lights_extinguished", [2])

	assert_true(ghost.throw_nearby_prop(prop, player.global_position))
	assert_signal_emitted(ghost, "prop_thrown")
	await wait_physics_frames(3)
	assert_gt(prop.linear_velocity.length(), 0.5, "RigidBody3D deve receber impulso telecinético")

	# Flash da câmera atordoa o fantasma na FSM
	ThreatDirector.emit_camera_flash(player.global_position, 16.0)
	assert_eq(ghost.get_current_state_name(), &"Stunned")
	assert_signal_emitted(ghost, "ghost_stunned")

	# Após duração do stun, retorna para Patrol
	ghost.state_machine._physics_process(ghost.stun_duration_sec + 0.1)
	assert_eq(ghost.get_current_state_name(), &"Patrol")


func test_chupacabra_flee_from_flare_and_werewolf_blood_and_sound_hunt() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.global_position = Vector3(0.0, 0.0, 0.0)
	var flare: ItemData = ResourceLoader.load("res://data/items/flare.tres") as ItemData
	player.inventory.add_item(flare, 1)

	var chupa: ChupacabraNPC = ThreatDirector.create_threat_instance(&"chupa_cabra") as ChupacabraNPC
	add_child_autofree(chupa)
	chupa.global_position = Vector3(1.2, 0.0, 0.0)

	# Ataque do Chupa-Cabra drena estamina e causa sangramento
	var stam_before: float = player.stamina
	assert_true(chupa.perform_attack(player))
	assert_lt(player.stamina, stam_before)
	assert_true(player.is_bleeding)

	# Usar sinalizador faz Chupa-Cabra entrar em Flee e se afastar
	watch_signals(chupa)
	assert_true(player.inventory.use_item(&"flare", player, player.flashlight_rig))
	assert_eq(chupa.get_current_state_name(), &"Flee")
	assert_signal_emitted(chupa, "fled_from_fire")
	var dist_before: float = chupa.global_position.distance_to(player.global_position)
	chupa.state_machine._physics_process(0.5)
	assert_gt(chupa.global_position.distance_to(player.global_position), dist_before)

	# Lobisomem / Experimento Alfa rastreia jogador sangrando e som de tosse
	var wolf: WerewolfAlphaNPC = ThreatDirector.create_threat_instance(&"lobisomem_alfa") as WerewolfAlphaNPC
	add_child_autofree(wolf)
	wolf.global_position = Vector3(10.0, 0.0, 0.0)
	assert_eq(wolf.get_current_state_name(), &"Patrol")

	watch_signals(wolf)
	assert_true(wolf.track_bleeding_player(player))
	assert_eq(wolf.get_current_state_name(), &"Chase")
	assert_signal_emitted(wolf, "blood_scent_detected")

	# Reset para Patrol e testa gatilho de tosse
	wolf.state_machine.transition_to(&"Patrol")
	EventBus.noise_emitted.emit(player.global_position, 20.0, 0.95, &"cough")
	assert_eq(wolf.get_current_state_name(), &"Chase")


func test_uuc_ally_encounter_spawns_different_character_and_aids_player() -> void:
	var manager: UUCAllyEncounterManager = add_child_autofree(UUCAllyEncounterManager.new())
	var stage: Node3D = add_child_autofree(Node3D.new())
	var pilots: Array[StringName] = [&"clara_youtuber", &"sebastiao_cacador", &"leo_espectro"]

	for active_id: StringName in pilots:
		for seed_idx: int in range(1, 6):
			var chosen: CharacterProfile = manager.select_eligible_ally(active_id, seed_idx * 17)
			assert_not_null(chosen)
			assert_ne(chosen.id, active_id, "Aliado UUC nunca pode ser igual ao personagem ativo")

	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.health = 50.0
	player.set_status(&"bleeding", true)

	var ally: UUCAllyNPC = manager.spawn_ally_encounter(stage, &"clara_youtuber", Vector3(2.0, 0.0, 0.0), 42)
	assert_not_null(ally)
	assert_ne(ally.profile.id, &"clara_youtuber")

	watch_signals(ally)
	assert_true(ally.interact(player))
	assert_signal_emitted(ally, "aid_provided")
	assert_gt(player.health, 50.0, "Aliado UUC deve curar parcialmente o jogador")
	assert_false(player.is_bleeding, "Aliado UUC deve estancar sangramento")
	assert_true(SaveSystem.has_flag(ally.shared_clue_flag))
	assert_false(ally.interact(player), "Mesmo aliado não deve repetir ajuda infinita")
