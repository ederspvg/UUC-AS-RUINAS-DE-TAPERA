extends Node

## Gerenciador de configurações de áudio, escala 3D (Intel Iris Xe) e acessibilidade.

signal settings_changed()

const DEFAULT_SETTINGS_PATH: String = "user://settings.json"

var settings_file_path: String = DEFAULT_SETTINGS_PATH

var master_volume: float = 0.85
var music_volume: float = 0.70
var sfx_volume: float = 0.90
var render_scale_3d: float = 1.0
var mouse_sensitivity: float = 0.0022
var head_bob_enabled: bool = true
var flash_reduction_enabled: bool = false


func _ready() -> void:
	load_settings()
	apply_to_engine()


func set_settings_path(path: String) -> void:
	settings_file_path = path


func reset_to_defaults() -> void:
	master_volume = 0.85
	music_volume = 0.70
	sfx_volume = 0.90
	render_scale_3d = 1.0
	mouse_sensitivity = 0.0022
	head_bob_enabled = true
	flash_reduction_enabled = false
	apply_to_engine()


func apply_to_engine() -> void:
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	if master_idx >= 0:
		var db: float = -80.0 if master_volume <= 0.001 else linear_to_db(master_volume)
		AudioServer.set_bus_volume_db(master_idx, db)

	if is_inside_tree() and get_viewport() != null:
		get_viewport().scaling_3d_scale = clampf(render_scale_3d, 0.5, 1.0)

	if is_inside_tree():
		for node: Node in get_tree().get_nodes_in_group(&"player"):
			if node is Player:
				var p: Player = node as Player
				p.mouse_sensitivity = mouse_sensitivity
				p.head_bob_enabled = head_bob_enabled
				p.flash_reduction_enabled = flash_reduction_enabled

	settings_changed.emit()


func to_dict() -> Dictionary:
	return {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"render_scale_3d": render_scale_3d,
		"mouse_sensitivity": mouse_sensitivity,
		"head_bob_enabled": head_bob_enabled,
		"flash_reduction_enabled": flash_reduction_enabled,
	}


func from_dict(data: Dictionary) -> void:
	master_volume = clampf(float(data.get("master_volume", 0.85)), 0.0, 1.0)
	music_volume = clampf(float(data.get("music_volume", 0.70)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.90)), 0.0, 1.0)
	render_scale_3d = clampf(float(data.get("render_scale_3d", 1.0)), 0.5, 1.0)
	mouse_sensitivity = clampf(float(data.get("mouse_sensitivity", 0.0022)), 0.0005, 0.01)
	head_bob_enabled = bool(data.get("head_bob_enabled", true))
	flash_reduction_enabled = bool(data.get("flash_reduction_enabled", false))
	apply_to_engine()


func save_settings() -> bool:
	var dir_path: String = settings_file_path.get_base_dir()
	if dir_path != "" and dir_path != "user:":
		DirAccess.make_dir_recursive_absolute(dir_path)
	var file: FileAccess = FileAccess.open(settings_file_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true


func load_settings() -> bool:
	if not FileAccess.file_exists(settings_file_path):
		return false
	var file: FileAccess = FileAccess.open(settings_file_path, FileAccess.READ)
	if file == null:
		return false
	var text: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return false
	from_dict(json.data as Dictionary)
	return true
