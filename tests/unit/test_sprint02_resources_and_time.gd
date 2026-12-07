extends GutTest

const EXPECTED_IDS: Array[StringName] = [
	&"clara_youtuber",
	&"sebastiao_cacador",
	&"leo_espectro",
	&"arnaldo_folclore",
	&"bruno_punk",
	&"helena_eng",
	&"joaquim_ferrovia",
	&"camila_biologa",
	&"mateus_arquivista",
]

const EXPECTED_GLBS: Array[String] = [
	"clara_youtuber.glb",
	"sebastiao_cacador.glb",
	"arnaldo_folclore.glb",
	"leo_espectro.glb",
	"bruno_punk.glb",
	"helena_eng.glb",
	"joaquim_ferrovia.glb",
	"camila_biologa.glb",
	"mateus_arquivista.glb",
	"npc_vigia.glb",
	"ent_lobisomem.glb",
	"ent_chupacabra.glb",
	"ent_fantasma.glb",
]


func after_each() -> void:
	TimeCycleManager.reset_cycle()


func test_all_9_character_profiles_and_13_glb_models_load() -> void:
	var dir: DirAccess = DirAccess.open("res://data/characters")
	assert_not_null(dir)

	var found_by_id: Dictionary = {}
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".tres"):
			var res: Resource = ResourceLoader.load("res://data/characters".path_join(fname))
			assert_true(res is CharacterProfile, "Arquivo deve ser CharacterProfile: " + fname)
			var profile: CharacterProfile = res as CharacterProfile
			found_by_id[profile.id] = profile
		fname = dir.get_next()
	dir.list_dir_end()

	assert_eq(found_by_id.size(), 9, "Devem existir exatamente 9 perfis em res://data/characters/")

	for idx: int in range(EXPECTED_IDS.size()):
		var expected_id: StringName = EXPECTED_IDS[idx]
		assert_true(found_by_id.has(expected_id), "Perfil ausente: " + String(expected_id))
		var p: CharacterProfile = found_by_id[expected_id] as CharacterProfile
		assert_eq(p.slot_index, idx + 1)
		assert_true(FileAccess.file_exists(p.model_scene_path), "Modelo .glb do perfil ausente: " + p.model_scene_path)
		if idx < 3:
			assert_true(p.is_playable_unlocked, "Piloto 01-03 deve iniciar desbloqueado: " + String(expected_id))
			assert_false(p.starting_items.is_empty(), "Piloto 01-03 deve ter itens iniciais")
		else:
			assert_false(p.is_playable_unlocked, "Slot 04-09 deve iniciar reservado: " + String(expected_id))

	for glb_name: String in EXPECTED_GLBS:
		var glb_path: String = "res://assets/models/characters".path_join(glb_name)
		assert_true(FileAccess.file_exists(glb_path), "GLB ausente: " + glb_path)
		var packed: Resource = ResourceLoader.load(glb_path)
		assert_not_null(packed, "Falha ao carregar GLB: " + glb_path)


func test_lore_document_loads_correctly() -> void:
	var doc: Resource = ResourceLoader.load("res://data/lore/manifesto_carga_s09.tres")
	assert_true(doc is LoreDocument)
	var lore: LoreDocument = doc as LoreDocument
	assert_eq(lore.id, &"manifesto_carga_s09")
	assert_eq(lore.zone_id, &"Z02_EstacaoFerroviaria")
	assert_eq(lore.unlocks_flag, &"clue_vagao_s09_lido")
	assert_gt(lore.body_text.length(), 20)


func test_time_cycle_manager_transitions_and_serialization() -> void:
	var bus: Node = get_node("/root/EventBus")
	watch_signals(bus)

	TimeCycleManager.reset_cycle()
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.DIA)
	assert_eq(TimeCycleManager.day_count, 1)
	assert_false(TimeCycleManager.is_night_or_late())
	assert_eq(TimeCycleManager.get_period_name(), "Dia")

	TimeCycleManager.advance_period()
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.ENTARDECER)
	assert_false(TimeCycleManager.is_night_or_late())

	TimeCycleManager.advance_period()
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.NOITE)
	assert_true(TimeCycleManager.is_night_or_late())

	TimeCycleManager.advance_period()
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.MADRUGADA)
	assert_true(TimeCycleManager.is_night_or_late())

	TimeCycleManager.advance_period()
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.DIA)
	assert_eq(TimeCycleManager.day_count, 2)
	assert_signal_emitted(bus, "time_period_changed")

	var snapshot: Dictionary = TimeCycleManager.serialize()
	TimeCycleManager.set_period(TimeCycleManager.Period.NOITE, 9)
	TimeCycleManager.deserialize(snapshot)
	assert_eq(TimeCycleManager.current_period, TimeCycleManager.Period.DIA)
	assert_eq(TimeCycleManager.day_count, 2)
