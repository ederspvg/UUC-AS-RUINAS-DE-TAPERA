extends GutTest

const Z08_SCENE: PackedScene = preload("res://scenes/world/zones/Z08_LaboratorioHidreletrica.tscn")
const TEST_SAVE_DIR: String = "res://temp_assets/test_saves_s09"


func before_each() -> void:
	SaveSystem.set_save_directory(TEST_SAVE_DIR)
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func after_each() -> void:
	SaveSystem.delete_save("ending_test")
	SaveSystem.set_save_directory(SaveSystem.DEFAULT_SAVE_DIR)
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func test_z08_biolab_elevator_archives_and_extraction_trophy() -> void:
	var z08: Z08LaboratorioHidreletrica = add_child_autofree(Z08_SCENE.instantiate() as Z08LaboratorioHidreletrica)
	assert_not_null(z08)

	# Extração bloqueada sem coletar o dossiê final
	watch_signals(z08.extraction_point)
	assert_false(z08.extraction_point.interact(z08.player))
	assert_signal_emitted(z08.extraction_point, "extraction_blocked")

	# Elevador de carga desce ao subsolo biológico (-40m simulados)
	var start_y: float = z08.player.global_position.y
	assert_true(z08.cargo_elevator.interact(z08.player))
	assert_true(z08.cargo_elevator.has_descended)
	assert_lt(z08.player.global_position.y, start_y)
	assert_true(SaveSystem.has_flag(&"z08_biolab_reached"))

	# Coleta os arquivos militares e registros dos personagens
	SaveSystem.active_profile_id = &"clara_youtuber"
	assert_true(z08.dossier_pickup.interact(z08.player))
	assert_true(z08.daniel_tape_pickup.interact(z08.player))
	assert_true(SaveSystem.has_flag(&"clue_dossie_final_serra_negra"))
	assert_true(SaveSystem.has_flag(&"clara_find_daniel_sd"))

	# Extração conclui expedição e registra troféu específico de Clara
	assert_true(z08.extraction_point.interact(z08.player))
	assert_signal_emitted(z08.extraction_point, "extraction_completed")
	assert_true(SaveSystem.has_trophy(&"trophy_clara_sinal_revelado"))
	assert_true(SaveSystem.has_flag(&"expedition_completed"))
	assert_true(SaveSystem.has_flag(&"ending_clara_youtuber"))

	# Persiste e recarrega troféu no SaveSystem
	assert_true(SaveSystem.save_game("ending_test", z08.player, z08.player.inventory))
	SaveSystem.reset_state()
	assert_true(SaveSystem.load_game("ending_test"))
	assert_true(SaveSystem.has_trophy(&"trophy_clara_sinal_revelado"))


func test_archetype_specific_endings_for_all_three_pilots() -> void:
	var clara_end: Dictionary = SaveSystem.complete_expedition(&"clara_youtuber")
	var tiao_end: Dictionary = SaveSystem.complete_expedition(&"sebastiao_cacador")
	var leo_end: Dictionary = SaveSystem.complete_expedition(&"leo_espectro")

	assert_eq(clara_end["trophy_id"], &"trophy_clara_sinal_revelado")
	assert_eq(tiao_end["trophy_id"], &"trophy_tiao_presa_militar")
	assert_eq(leo_end["trophy_id"], &"trophy_leo_frequencia_oculta")
	assert_true(SaveSystem.has_trophy(&"trophy_clara_sinal_revelado"))
	assert_true(SaveSystem.has_trophy(&"trophy_tiao_presa_militar"))
	assert_true(SaveSystem.has_trophy(&"trophy_leo_frequencia_oculta"))
