class_name CharacterSelectUI
extends Control

## Tela de seleção de personagem estilo dossiê/arcade do Urbex Underground Club (UUC).

signal profile_highlighted(profile: CharacterProfile)
signal profile_confirmed(profile: CharacterProfile)

@export var profiles_dir: String = "res://data/characters"
@export var list_container: VBoxContainer = null
@export var codename_label: Label = null
@export var archetype_label: Label = null
@export var status_badge_label: Label = null
@export var bio_label: Label = null
@export var passive_label: Label = null
@export var stats_label: Label = null
@export var items_label: Label = null
@export var confirm_button: Button = null

var profiles: Array[CharacterProfile] = []
var selected_profile: CharacterProfile = null
var _slot_buttons: Dictionary = {}


func _ready() -> void:
	if confirm_button != null and not confirm_button.pressed.is_connected(_on_confirm_pressed):
		confirm_button.pressed.connect(_on_confirm_pressed)
	load_profiles_from_dir(profiles_dir)


func load_profiles_from_dir(dir_path: String = "res://data/characters") -> Array[CharacterProfile]:
	profiles.clear()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		push_warning("Diretório de perfis não encontrado: " + dir_path)
		return profiles

	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var full_path: String = dir_path.path_join(file_name)
			var res: Resource = ResourceLoader.load(full_path)
			if res is CharacterProfile:
				profiles.append(res as CharacterProfile)
		file_name = dir.get_next()
	dir.list_dir_end()

	profiles.sort_custom(func(a: CharacterProfile, b: CharacterProfile) -> bool:
		return a.slot_index < b.slot_index
	)

	_rebuild_roster_list()
	if not profiles.is_empty():
		select_profile_by_id(profiles[0].id)

	return profiles


func add_profile_runtime(profile: CharacterProfile) -> void:
	if profile == null:
		return
	for i: int in range(profiles.size()):
		if profiles[i].id == profile.id:
			profiles[i] = profile
			_rebuild_roster_list()
			return
	profiles.append(profile)
	profiles.sort_custom(func(a: CharacterProfile, b: CharacterProfile) -> bool:
		return a.slot_index < b.slot_index
	)
	_rebuild_roster_list()


func set_slot_unlocked(profile_id: StringName, unlocked: bool) -> bool:
	for p: CharacterProfile in profiles:
		if p.id == profile_id:
			p.is_playable_unlocked = unlocked
			_rebuild_roster_list()
			if selected_profile == p:
				_refresh_dossier(p)
			return true
	return false


func select_profile_by_id(profile_id: StringName) -> bool:
	for p: CharacterProfile in profiles:
		if p.id == profile_id:
			selected_profile = p
			_refresh_dossier(p)
			profile_highlighted.emit(p)
			return true
	return false


func confirm_current_selection() -> bool:
	if selected_profile == null or not selected_profile.is_playable_unlocked:
		return false
	profile_confirmed.emit(selected_profile)
	EventBus.character_selected.emit(selected_profile)
	return true


func get_unlocked_profiles() -> Array[CharacterProfile]:
	var unlocked: Array[CharacterProfile] = []
	for p: CharacterProfile in profiles:
		if p.is_playable_unlocked:
			unlocked.append(p)
	return unlocked


func _rebuild_roster_list() -> void:
	if list_container == null:
		return
	for child: Node in list_container.get_children():
		child.queue_free()
	_slot_buttons.clear()

	for p: CharacterProfile in profiles:
		var btn: Button = Button.new()
		var status_tag: String = "ATIVO" if p.is_playable_unlocked else "EXPANSÃO"
		btn.text = "%02d | %s [%s]" % [p.slot_index, p.codename, status_tag]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void:
			select_profile_by_id(p.id)
		)
		list_container.add_child(btn)
		_slot_buttons[p.id] = btn


func _refresh_dossier(p: CharacterProfile) -> void:
	if codename_label != null:
		codename_label.text = "%02d — %s" % [p.slot_index, p.codename]
	if archetype_label != null:
		archetype_label.text = p.archetype
	if status_badge_label != null:
		status_badge_label.text = "PILOTO UUC LIBERADO" if p.is_playable_unlocked else "SLOT RESERVADO (EM EXPANSÃO V1)"
	if bio_label != null:
		bio_label.text = p.bio
	if passive_label != null:
		passive_label.text = "%s: %s" % [p.passive_skill, p.passive_skill_desc]
	if stats_label != null:
		stats_label.text = "Estamina: %.0f | Furtividade: %.2fx | Sanidade: %.2fx | Mochila: %d slots" % [
			p.get_max_stamina(),
			p.get_stealth_factor(),
			p.get_sanity_resistance(),
			p.get_carry_slots(),
		]
	if items_label != null:
		if p.starting_items.is_empty():
			items_label.text = "Equipamento inicial: (definido ao desbloquear slot)"
		else:
			var names: PackedStringArray = PackedStringArray()
			for item: ItemData in p.starting_items:
				if item != null:
					names.append(item.display_name)
			items_label.text = "Equipamento inicial: " + ", ".join(names)

	if confirm_button != null:
		confirm_button.disabled = not p.is_playable_unlocked
		confirm_button.text = "INICIAR INCURSÃO" if p.is_playable_unlocked else "SLOT BLOQUEADO NA V1"


func _on_confirm_pressed() -> void:
	confirm_current_selection()
