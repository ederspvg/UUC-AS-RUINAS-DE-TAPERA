class_name OptionsMenuUI
extends Control

## Menu de Opções, Performance (Iris Xe) e Acessibilidade (Head-Bob e Redução de Flash).

signal settings_saved()
signal menu_closed()

@export var master_slider: HSlider = null
@export var music_slider: HSlider = null
@export var sfx_slider: HSlider = null
@export var scale_slider: HSlider = null
@export var sensitivity_slider: HSlider = null
@export var head_bob_toggle: CheckButton = null
@export var flash_reduction_toggle: CheckButton = null
@export var status_label: Label = null


func _ready() -> void:
	sync_from_manager()


func sync_from_manager() -> void:
	if master_slider != null:
		master_slider.value = SettingsManager.master_volume
	if music_slider != null:
		music_slider.value = SettingsManager.music_volume
	if sfx_slider != null:
		sfx_slider.value = SettingsManager.sfx_volume
	if scale_slider != null:
		scale_slider.value = SettingsManager.render_scale_3d
	if sensitivity_slider != null:
		sensitivity_slider.value = SettingsManager.mouse_sensitivity
	if head_bob_toggle != null:
		head_bob_toggle.button_pressed = SettingsManager.head_bob_enabled
	if flash_reduction_toggle != null:
		flash_reduction_toggle.button_pressed = SettingsManager.flash_reduction_enabled


func apply_and_save() -> bool:
	if master_slider != null:
		SettingsManager.master_volume = float(master_slider.value)
	if music_slider != null:
		SettingsManager.music_volume = float(music_slider.value)
	if sfx_slider != null:
		SettingsManager.sfx_volume = float(sfx_slider.value)
	if scale_slider != null:
		SettingsManager.render_scale_3d = float(scale_slider.value)
	if sensitivity_slider != null:
		SettingsManager.mouse_sensitivity = float(sensitivity_slider.value)
	if head_bob_toggle != null:
		SettingsManager.head_bob_enabled = head_bob_toggle.button_pressed
	if flash_reduction_toggle != null:
		SettingsManager.flash_reduction_enabled = flash_reduction_toggle.button_pressed

	SettingsManager.apply_to_engine()
	var ok: bool = SettingsManager.save_settings()
	if status_label != null:
		status_label.text = "Preferências salvas." if ok else "Preferências aplicadas na sessão."
	settings_saved.emit()
	return ok


func _on_save_button_pressed() -> void:
	apply_and_save()


func _on_reset_button_pressed() -> void:
	SettingsManager.reset_to_defaults()
	sync_from_manager()
	if status_label != null:
		status_label.text = "Configurações padrão restauradas."


func _on_close_button_pressed() -> void:
	visible = false
	menu_closed.emit()
