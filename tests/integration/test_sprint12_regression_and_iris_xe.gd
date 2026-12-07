extends GutTest

const ALL_ZONE_SCENES: Array[String] = [
	"res://scenes/ui/MainMenu.tscn",
	"res://scenes/world/hub/Z01_CidadeSegura.tscn",
	"res://scenes/world/zones/Z02_EstacaoFerroviaria.tscn",
	"res://scenes/world/zones/Z03_CasasDeMaquinas.tscn",
	"res://scenes/world/zones/Z04_GaleriasFluviais.tscn",
	"res://scenes/world/zones/Z05_GaleriasSubterraneas.tscn",
	"res://scenes/world/zones/Z06_BunkerMataAtlantica.tscn",
	"res://scenes/world/zones/Z07_CatacumbasSecretas.tscn",
	"res://scenes/world/zones/Z08_LaboratorioHidreletrica.tscn",
]


func test_iris_xe_texture_and_asset_budget_compliance() -> void:
	# 1. Renderer obrigatório Compatibility
	var method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	assert_eq(method, "gl_compatibility")

	# 2. Nenhuma textura em res://assets/textures/ acima de 512x512
	var tex_dir: DirAccess = DirAccess.open("res://assets/textures")
	assert_not_null(tex_dir)
	tex_dir.list_dir_begin()
	var fname: String = tex_dir.get_next()
	while fname != "":
		if not tex_dir.current_is_dir() and fname.ends_with(".png"):
			var tex: Texture2D = ResourceLoader.load("res://assets/textures".path_join(fname)) as Texture2D
			assert_not_null(tex, "Falha ao carregar textura importada: " + fname)
			assert_lte(tex.get_width(), 512, "Largura excede 512px (Iris Xe): " + fname)
			assert_lte(tex.get_height(), 512, "Altura excede 512px (Iris Xe): " + fname)
		fname = tex_dir.get_next()
	tex_dir.list_dir_end()

	# 3. Nenhum .blend/.wav residual em res://assets/
	var forbidden: Array[String] = _find_files_with_extensions("res://assets", [".blend", ".blend1", ".wav"])
	assert_true(forbidden.is_empty(), "Arquivos intermediários proibidos em assets/: " + ", ".join(forbidden))


func test_environment_avoids_heavy_forward_plus_effects() -> void:
	var env_scene: PackedScene = ResourceLoader.load("res://scenes/world/EnvironmentAlanWake.tscn") as PackedScene
	var env_ctrl: TaperaEnvironmentController = add_child_autofree(env_scene.instantiate() as TaperaEnvironmentController)
	var env: Environment = env_ctrl.world_environment.environment
	assert_false(env.volumetric_fog_enabled, "Volumetric Fog pesado proibido na Iris Xe")
	assert_false(env.sdfgi_enabled, "SDFGI pesado proibido na Iris Xe")


func test_no_fragile_relative_parent_get_node_paths() -> void:
	var violations: Array[String] = []
	for root_dir: String in ["res://scenes", "res://scripts"]:
		var gd_files: Array[String] = _find_files_with_extensions(root_dir, [".gd"])
		for path: String in gd_files:
			var f: FileAccess = FileAccess.open(path, FileAccess.READ)
			if f != null:
				var content: String = f.get_as_text()
				f.close()
				if content.contains("get_node(\"../") or content.contains("get_node('../"):
					violations.append(path)
	assert_true(violations.is_empty(), "Caminhos frágeis detectados: " + ", ".join(violations))


func test_all_8_zones_and_main_menu_instantiate_within_memory_budget() -> void:
	var main_scene_setting: String = str(ProjectSettings.get_setting("application/run/main_scene", ""))
	assert_eq(main_scene_setting, "res://scenes/ui/MainMenu.tscn")

	for scene_path: String in ALL_ZONE_SCENES:
		assert_true(ResourceLoader.exists(scene_path), "Cena ausente: " + scene_path)
		var start_ms: int = Time.get_ticks_msec()
		var packed: PackedScene = ResourceLoader.load(scene_path) as PackedScene
		assert_not_null(packed, "Falha ao carregar: " + scene_path)
		var inst: Node = packed.instantiate()
		assert_not_null(inst, "Falha ao instanciar: " + scene_path)
		add_child_autofree(inst)
		var load_ms: int = Time.get_ticks_msec() - start_ms
		assert_lt(load_ms, 1500, "Instanciação lenta demais para %s: %d ms" % [scene_path, load_ms])


func _find_files_with_extensions(dir_path: String, exts: Array[String]) -> Array[String]:
	var found: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return found
	dir.list_dir_begin()
	var item: String = dir.get_next()
	while item != "":
		if item.begins_with("."):
			item = dir.get_next()
			continue
		var full: String = dir_path.path_join(item)
		if dir.current_is_dir():
			found.append_array(_find_files_with_extensions(full, exts))
		else:
			for ext: String in exts:
				if item.ends_with(ext):
					found.append(full)
					break
		item = dir.get_next()
	dir.list_dir_end()
	return found
