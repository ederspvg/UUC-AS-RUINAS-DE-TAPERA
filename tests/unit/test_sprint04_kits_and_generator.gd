extends GutTest

const TEXTURE_PRESETS: Array[String] = [
	"concrete_mold",
	"brick_railway",
	"rusted_iron",
	"wood_rotten",
	"forest_mud",
	"lab_tile",
]

const KIT_GLBS: Array[String] = [
	"ferrovia/floor_rail_4x4.glb",
	"ferrovia/wall_brick_4x4.glb",
	"ferrovia/wall_doorway_4x4.glb",
	"ferrovia/rail_track_4m.glb",
	"ferrovia/cargo_wagon_sealed.glb",
	"galeria/tunnel_straight_4x4.glb",
	"galeria/fluvial_channel_4x4.glb",
	"galeria/valve_pillar.glb",
	"mata/forest_ground_4x4.glb",
	"mata/tree_atlantic.glb",
	"mata/bunker_entrance_4x4.glb",
	"lab_catacumba/catacomb_niche_wall_4x4.glb",
	"lab_catacumba/lab_corridor_4x4.glb",
	"lab_catacumba/bio_cage_broken.glb",
	"lab_catacumba/hydro_turbine_prop.glb",
]


func test_all_pbr_textures_and_4_modular_kits_load() -> void:
	for preset: String in TEXTURE_PRESETS:
		for suffix: String in ["albedo", "normal", "roughness"]:
			var tex_path: String = "res://assets/textures/%s_%s.png" % [preset, suffix]
			assert_true(FileAccess.file_exists(tex_path), "Textura ausente: " + tex_path)
			var tex_res: Resource = ResourceLoader.load(tex_path)
			assert_not_null(tex_res, "Falha ao carregar textura: " + tex_path)

	for rel_glb: String in KIT_GLBS:
		var glb_path: String = "res://assets/models/kits".path_join(rel_glb)
		assert_true(FileAccess.file_exists(glb_path), "Módulo GLB ausente: " + glb_path)
		var scene_res: Resource = ResourceLoader.load(glb_path)
		assert_true(scene_res is PackedScene, "Falha ao carregar kit modular: " + glb_path)


func test_dungeon_graph_generator_determinism_bfs_connectivity_and_speed() -> void:
	var gen: DungeonGraphGenerator = add_child_autofree(DungeonGraphGenerator.new())

	# Determinismo por seed
	var layout_a: Dictionary = gen.generate_layout(4242, 9, 9, 20, 0.35)
	var layout_b: Dictionary = gen.generate_layout(4242, 9, 9, 20, 0.35)
	assert_eq(layout_a["entry"], layout_b["entry"])
	assert_eq(layout_a["exit"], layout_b["exit"])
	assert_eq((layout_a["nodes"] as Dictionary).keys(), (layout_b["nodes"] as Dictionary).keys())

	# Conectividade BFS garantida e tempo < 500ms para 20 seeds com deterioração alta
	for seed_val: int in range(1001, 1021):
		var det: float = 0.75 if seed_val % 2 == 0 else 0.40
		var layout: Dictionary = gen.generate_layout(seed_val, 10, 10, 24, det)
		assert_true(bool(layout["connected"]), "Seed %d falhou na conectividade BFS" % seed_val)
		assert_true(gen.verify_connectivity_bfs(layout), "BFS deve confirmar caminho válido na seed %d" % seed_val)
		var path: Array[Vector2i] = gen.get_shortest_path_bfs(layout)
		assert_false(path.is_empty())
		assert_eq(path[0], layout["entry"])
		assert_eq(path[path.size() - 1], layout["exit"])
		assert_lt(float(layout["generation_ms"]), 500.0, "Geração excedeu 500ms na seed %d" % seed_val)

	# Construção 3D modular 4m x 4m
	var placed: int = gen.build_3d_from_layout(layout_a, &"galeria")
	assert_eq(placed, (layout_a["nodes"] as Dictionary).size())
