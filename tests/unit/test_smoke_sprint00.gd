extends GutTest


const REQUIRED_ACTIONS: Array[String] = [
	"move_forward",
	"move_backward",
	"move_left",
	"move_right",
	"sprint",
	"crouch",
	"flashlight",
	"inspect_camera",
	"interact",
	"use_mask",
	"inventory",
]

const REQUIRED_DIRS: Array[String] = [
	"res://addons/gut",
	"res://assets/audio/sfx",
	"res://assets/audio/music",
	"res://assets/models/characters",
	"res://assets/models/kits",
	"res://assets/models/props",
	"res://assets/shaders",
	"res://assets/textures",
	"res://data/characters",
	"res://data/items",
	"res://data/lore",
	"res://data/zones",
	"res://scenes/autoloads",
	"res://scenes/player",
	"res://scenes/npcs",
	"res://scenes/world/hub",
	"res://scenes/world/zones",
	"res://scenes/world/generator",
	"res://scenes/ui",
	"scripts",
]

const SMOKE_ASSETS: Array[String] = [
	"res://assets/textures/concrete_mold_albedo.png",
	"res://assets/textures/concrete_mold_normal.png",
	"res://assets/textures/concrete_mold_roughness.png",
	"res://assets/models/kits/ferrovia/floor_rail_4x4.glb",
	"res://assets/models/characters/clara_youtuber.glb",
	"res://assets/audio/sfx/sfx_footstep_wood.ogg",
]


func test_renderer_is_compatibility() -> void:
	var method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	assert_eq(method, "gl_compatibility", "Renderer deve ser gl_compatibility (OpenGL 3.3)")


func test_input_map_actions_exist() -> void:
	for action_name: String in REQUIRED_ACTIONS:
		assert_true(InputMap.has_action(action_name), "InputMap deve conter a ação: " + action_name)


func test_directory_structure_exists() -> void:
	for dir_path: String in REQUIRED_DIRS:
		var resolved_path: String = dir_path if dir_path.begins_with("res://") else "res://" + dir_path
		assert_true(DirAccess.dir_exists_absolute(resolved_path), "Diretório obrigatório ausente: " + resolved_path)


func test_smoke_assets_exist_and_load() -> void:
	for asset_path: String in SMOKE_ASSETS:
		assert_true(FileAccess.file_exists(asset_path), "Asset smoke ausente: " + asset_path)
		var res: Resource = ResourceLoader.load(asset_path)
		assert_not_null(res, "Falha ao carregar resource: " + asset_path)

