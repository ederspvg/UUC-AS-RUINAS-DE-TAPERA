extends GutTest

const HUB_SCENE: PackedScene = preload("res://scenes/world/hub/Z01_CidadeSegura.tscn")
const TEST_SAVE_DIR: String = "res://temp_assets/test_saves_s03"


func before_each() -> void:
	SaveSystem.set_save_directory(TEST_SAVE_DIR)
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func after_each() -> void:
	SaveSystem.delete_save("hub_test")
	SaveSystem.set_save_directory(SaveSystem.DEFAULT_SAVE_DIR)
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()


func test_z01_hub_rest_infirmary_and_exit_transition() -> void:
	var hub: Z01CidadeSegura = add_child_autofree(HUB_SCENE.instantiate() as Z01CidadeSegura)
	assert_not_null(hub)
	assert_not_null(hub.player)
	assert_not_null(hub.dialogue_system)
	assert_not_null(hub.shop_system)
	assert_not_null(hub.journal_ui)
	assert_eq(hub.hub_npcs.size(), 4, "Z01 deve conter os 4 NPCs do hub")

	# Descanso avança turno, restaura HP/estamina e salva
	hub.player.health = 45.0
	hub.player.stamina = 10.0
	hub.player.is_exhausted = true
	assert_true(hub.rest_and_save("hub_test"))
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.ENTARDECER)
	assert_eq(hub.player.health, hub.player.max_health)
	assert_eq(hub.player.stamina, hub.player.max_stamina)
	assert_false(hub.player.is_exhausted)
	assert_true(SaveSystem.has_save("hub_test"))

	# Enfermaria cura saúde e limpa status fisiológicos
	hub.player.health = 35.0
	hub.player.set_status(&"bleeding", true)
	hub.player.set_status(&"coughing", true)
	hub.player.set_status(&"intoxicated", true)
	assert_true(hub.use_infirmary())
	assert_eq(hub.player.health, hub.player.max_health)
	assert_false(hub.player.is_bleeding)
	assert_false(hub.player.is_coughing)
	assert_false(hub.player.is_intoxicated)

	# Saída para a Serra emite transição para Z02_EstacaoFerroviaria
	var bus: Node = get_node("/root/EventBus")
	watch_signals(bus)
	assert_true(hub.exit_serra_point.interact(hub.player))
	assert_signal_emitted_with_parameters(bus, "zone_transition_requested", ["Z02_EstacaoFerroviaria", "spawn_default"])


func test_uuc_journal_ui_reflects_clues_map_and_trophies() -> void:
	var hub: Z01CidadeSegura = add_child_autofree(HUB_SCENE.instantiate() as Z01CidadeSegura)

	# Antes do diálogo com Mateus, Z02 está interditada no mapa
	var before_map: Array[Dictionary] = hub.journal_ui.get_map_zone_entries()
	assert_eq(before_map.size(), 8)
	assert_true(bool(before_map[0]["unlocked"]))
	assert_false(bool(before_map[1]["unlocked"]))

	# Entrevista Mateus via hub -> desbloqueia Z02
	assert_true(hub.start_npc_dialogue(&"mateus_arquivista"))
	assert_true(hub.dialogue_system.select_choice(0))

	SaveSystem.unlock_trophy(&"clara_first_reel")
	hub.open_journal(0)

	var after_map: Array[Dictionary] = hub.journal_ui.get_map_zone_entries()
	assert_true(bool(after_map[1]["unlocked"]), "Z02 deve aparecer liberada no Diário UUC após entrevista")
	assert_true(hub.journal_ui.clues_list_label.text.contains("clue_vigias_ferrovia_z02"))
	assert_true(hub.journal_ui.trophies_list_label.text.contains("clara_first_reel"))
