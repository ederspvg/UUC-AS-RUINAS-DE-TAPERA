extends GutTest

const OPTIONS_SCENE: PackedScene = preload("res://scenes/ui/OptionsMenuUI.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const TEST_SETTINGS_PATH: String = "res://temp_assets/test_settings_s11.json"


func before_each() -> void:
	SettingsManager.set_settings_path(TEST_SETTINGS_PATH)
	SettingsManager.reset_to_defaults()
	ThreatDirector.reset_director()


func after_each() -> void:
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(TEST_SETTINGS_PATH)
	SettingsManager.set_settings_path(SettingsManager.DEFAULT_SETTINGS_PATH)
	SettingsManager.reset_to_defaults()
	ThreatDirector.reset_director()


func test_all_13_ogg_audio_resources_load_and_play_via_eventbus() -> void:
	assert_eq(AudioDirector.get_loaded_audio_ids().size(), 13, "Todos os 13 recursos .ogg devem carregar no AudioDirector")
	for key_v: Variant in AudioDirector.AUDIO_BANK.keys():
		var key: StringName = key_v as StringName
		assert_true(AudioDirector.has_audio_loaded(key), "Áudio ausente: " + String(key))

	watch_signals(AudioDirector)
	EventBus.noise_emitted.emit(Vector3(3.0, 1.0, -2.0), 18.0, 0.9, &"cough")
	assert_signal_emitted_with_parameters(AudioDirector, "sfx_3d_played", [&"sfx_cough", Vector3(3.0, 1.0, -2.0)])

	EventBus.noise_emitted.emit(Vector3(-4.0, 1.0, 0.0), 14.0, 0.8, &"guard_radio_dispatch")
	assert_signal_emitted_with_parameters(AudioDirector, "sfx_3d_played", [&"sfx_radio_static", Vector3(-4.0, 1.0, 0.0)])

	# Música adaptativa por tensão e zona
	assert_eq(AudioDirector.update_adaptive_music(0.15, &"Z02_EstacaoFerroviaria"), &"music_serra_mist")
	assert_eq(AudioDirector.update_adaptive_music(0.85, &"Z02_EstacaoFerroviaria"), &"music_tension_chase")
	assert_eq(AudioDirector.update_adaptive_music(0.20, &"Z08_LaboratorioHidreletrica"), &"music_lab_hum")


func test_options_menu_and_settings_manager_persistence() -> void:
	var player: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	var menu: OptionsMenuUI = add_child_autofree(OPTIONS_SCENE.instantiate() as OptionsMenuUI)

	menu.master_slider.value = 0.60
	menu.music_slider.value = 0.40
	menu.sfx_slider.value = 0.75
	menu.scale_slider.value = 0.75
	menu.sensitivity_slider.value = 0.0040
	menu.head_bob_toggle.button_pressed = false
	menu.flash_reduction_toggle.button_pressed = true

	watch_signals(menu)
	assert_true(menu.apply_and_save(), "OptionsMenuUI deve persistir configurações em JSON")
	assert_signal_emitted(menu, "settings_saved")

	# Verifica aplicação em tempo real no Player e Viewport
	assert_almost_eq(player.mouse_sensitivity, 0.0040, 0.0001)
	assert_false(player.head_bob_enabled)
	assert_true(player.flash_reduction_enabled)
	assert_almost_eq(get_viewport().scaling_3d_scale, 0.75, 0.01)

	# Reseta em memória e recarrega do JSON
	SettingsManager.reset_to_defaults()
	assert_true(SettingsManager.head_bob_enabled)
	assert_false(SettingsManager.flash_reduction_enabled)

	assert_true(SettingsManager.load_settings())
	assert_almost_eq(SettingsManager.master_volume, 0.60, 0.01)
	assert_almost_eq(SettingsManager.music_volume, 0.40, 0.01)
	assert_almost_eq(SettingsManager.sfx_volume, 0.75, 0.01)
	assert_almost_eq(SettingsManager.render_scale_3d, 0.75, 0.01)
	assert_almost_eq(SettingsManager.mouse_sensitivity, 0.0040, 0.0001)
	assert_false(SettingsManager.head_bob_enabled)
	assert_true(SettingsManager.flash_reduction_enabled)
