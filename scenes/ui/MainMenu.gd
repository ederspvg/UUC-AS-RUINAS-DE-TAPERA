class_name MainMenu
extends Control

## Menu principal v1.0: conecta Seleção de Personagem UUC, Continue (SaveSystem) e Opções.

@export var character_select_ui: CharacterSelectUI = null
@export var options_menu_ui: OptionsMenuUI = null
@export var continue_button: Button = null
@export var status_label: Label = null


func _ready() -> void:
	if character_select_ui != null:
		character_select_ui.visible = false
		if not character_select_ui.profile_confirmed.is_connected(_on_profile_confirmed):
			character_select_ui.profile_confirmed.connect(_on_profile_confirmed)

	if options_menu_ui != null:
		options_menu_ui.visible = false

	if continue_button != null:
		continue_button.disabled = not SaveSystem.has_save("slot_01")


func _on_new_expedition_pressed() -> void:
	if character_select_ui != null:
		character_select_ui.visible = true


func _on_continue_pressed() -> void:
	if not SaveSystem.has_save("slot_01"):
		if status_label != null:
			status_label.text = "Nenhum registro salvo encontrado."
		return
	if SaveSystem.load_game("slot_01"):
		get_tree().change_scene_to_file(ZoneRouter.get_scene_path(&"Z01_CidadeSegura"))


func _on_options_pressed() -> void:
	if options_menu_ui != null:
		options_menu_ui.sync_from_manager()
		options_menu_ui.visible = true


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_profile_confirmed(profile: CharacterProfile) -> void:
	SaveSystem.reset_state()
	TimeCycleManager.reset_cycle()
	SaveSystem.active_profile_id = profile.id
	get_tree().change_scene_to_file(ZoneRouter.get_scene_path(&"Z01_CidadeSegura"))
