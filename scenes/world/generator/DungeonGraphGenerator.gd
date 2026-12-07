class_name DungeonGraphGenerator
extends Node3D

## Gerador procedural determinístico por seed em grafo/grid 4m x 4m com conectividade garantida.

enum CellType {
	EMPTY = 0,
	ENTRY = 1,
	CORRIDOR = 2,
	CHAMBER = 3,
	HAZARD_PUDDLE = 4,
	HAZARD_GAS = 5,
	HAZARD_ROTTEN_FLOOR = 6,
	COLLAPSED_BLOCK = 7,
	EXIT = 8,
}

const DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

const KIT_PREFABS: Dictionary = {
	&"ferrovia": {
		"floor": "res://assets/models/kits/ferrovia/floor_rail_4x4.glb",
		"corridor": "res://assets/models/kits/ferrovia/rail_track_4m.glb",
		"wall": "res://assets/models/kits/ferrovia/wall_brick_4x4.glb",
	},
	&"galeria": {
		"floor": "res://assets/models/kits/galeria/fluvial_channel_4x4.glb",
		"corridor": "res://assets/models/kits/galeria/tunnel_straight_4x4.glb",
		"wall": "res://assets/models/kits/galeria/tunnel_straight_4x4.glb",
	},
	&"mata": {
		"floor": "res://assets/models/kits/mata/forest_ground_4x4.glb",
		"corridor": "res://assets/models/kits/mata/forest_ground_4x4.glb",
		"wall": "res://assets/models/kits/mata/bunker_entrance_4x4.glb",
	},
	&"lab_catacumba": {
		"floor": "res://assets/models/kits/lab_catacumba/lab_corridor_4x4.glb",
		"corridor": "res://assets/models/kits/lab_catacumba/lab_corridor_4x4.glb",
		"wall": "res://assets/models/kits/lab_catacumba/catacomb_niche_wall_4x4.glb",
	},
}

@export var cell_size: float = 4.0
@export var generated_root: Node3D = null


func generate_layout(
	seed_value: int,
	width: int = 9,
	height: int = 9,
	target_cells: int = 18,
	deterioration: float = 0.25
) -> Dictionary:
	var start_usec: int = Time.get_ticks_usec()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value

	var safe_w: int = maxi(4, width)
	var safe_h: int = maxi(4, height)
	var desired_cells: int = clampi(target_cells, 6, safe_w * safe_h)

	var entry: Vector2i = Vector2i(0, rng.randi_range(0, safe_h - 1))
	var exit_pos: Vector2i = Vector2i(safe_w - 1, rng.randi_range(0, safe_h - 1))

	var nodes: Dictionary = {}
	var edges: Dictionary = {}
	var spine_set: Dictionary = {}

	# 1. Caminho espinha dorsal garantido (Entry -> Exit)
	var cursor: Vector2i = entry
	nodes[cursor] = _make_cell(cursor, CellType.ENTRY, true)
	edges[cursor] = []
	spine_set[cursor] = true

	while cursor != exit_pos:
		var candidates: Array[Vector2i] = []
		var dx: int = exit_pos.x - cursor.x
		var dy: int = exit_pos.y - cursor.y

		if dx > 0:
			candidates.append(cursor + Vector2i(1, 0))
		elif dx < 0:
			candidates.append(cursor + Vector2i(-1, 0))

		if dy > 0:
			candidates.append(cursor + Vector2i(0, 1))
		elif dy < 0:
			candidates.append(cursor + Vector2i(0, -1))

		# Ocasional desvio perpendicular para não ficar sempre em L reto
		if rng.randf() < 0.35:
			var rand_dir: Vector2i = DIRS[rng.randi_range(0, DIRS.size() - 1)]
			var side_step: Vector2i = cursor + rand_dir
			if _in_bounds(side_step, safe_w, safe_h) and not spine_set.has(side_step):
				candidates.append(side_step)

		var next_cell: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		if not nodes.has(next_cell):
			var ctype: CellType = CellType.EXIT if next_cell == exit_pos else CellType.CORRIDOR
			nodes[next_cell] = _make_cell(next_cell, ctype, true)
			edges[next_cell] = []
		_connect_nodes(edges, cursor, next_cell)
		spine_set[next_cell] = true
		cursor = next_cell

	# Garante tipo EXIT explícito
	(nodes[exit_pos] as Dictionary)["type"] = CellType.EXIT

	# 2. Expansão de salas e ramificações até target_cells
	var attempts: int = 0
	var max_attempts: int = desired_cells * 12
	while nodes.size() < desired_cells and attempts < max_attempts:
		attempts += 1
		var keys: Array = nodes.keys()
		var base_coord: Vector2i = keys[rng.randi_range(0, keys.size() - 1)] as Vector2i
		if base_coord == exit_pos:
			continue
		var dir: Vector2i = DIRS[rng.randi_range(0, DIRS.size() - 1)]
		var branch: Vector2i = base_coord + dir
		if not _in_bounds(branch, safe_w, safe_h):
			continue
		if not nodes.has(branch):
			var branch_type: CellType = CellType.CHAMBER if rng.randf() < 0.4 else CellType.CORRIDOR
			nodes[branch] = _make_cell(branch, branch_type, false)
			edges[branch] = []
			_connect_nodes(edges, base_coord, branch)
		elif rng.randf() < 0.2:
			_connect_nodes(edges, base_coord, branch)

	# 3. Variações de deterioração (poças, gás, pisos podres e bloqueios seguros em ramificações)
	var det_rate: float = clampf(deterioration, 0.0, 0.85)
	for coord_v: Variant in nodes.keys():
		var coord: Vector2i = coord_v as Vector2i
		if coord == entry or coord == exit_pos:
			continue
		if rng.randf() > det_rate:
			continue
		var cell_dict: Dictionary = nodes[coord] as Dictionary
		var is_spine: bool = bool(cell_dict["is_spine"])
		var roll: float = rng.randf()
		if not is_spine and roll < 0.25:
			cell_dict["type"] = CellType.COLLAPSED_BLOCK
		elif roll < 0.50:
			cell_dict["type"] = CellType.HAZARD_PUDDLE
		elif roll < 0.75:
			cell_dict["type"] = CellType.HAZARD_GAS
		else:
			cell_dict["type"] = CellType.HAZARD_ROTTEN_FLOOR

	var elapsed_ms: float = float(Time.get_ticks_usec() - start_usec) / 1000.0
	var layout: Dictionary = {
		"seed": seed_value,
		"width": safe_w,
		"height": safe_h,
		"entry": entry,
		"exit": exit_pos,
		"nodes": nodes,
		"edges": edges,
		"generation_ms": elapsed_ms,
		"connected": false,
	}
	layout["connected"] = verify_connectivity_bfs(layout)
	return layout


func verify_connectivity_bfs(layout: Dictionary) -> bool:
	return not get_shortest_path_bfs(layout).is_empty()


func get_shortest_path_bfs(layout: Dictionary) -> Array[Vector2i]:
	var nodes: Dictionary = layout.get("nodes", {}) as Dictionary
	var edges: Dictionary = layout.get("edges", {}) as Dictionary
	var entry: Vector2i = layout.get("entry", Vector2i.ZERO) as Vector2i
	var exit_pos: Vector2i = layout.get("exit", Vector2i.ZERO) as Vector2i

	if not nodes.has(entry) or not nodes.has(exit_pos):
		return []

	var queue: Array[Vector2i] = [entry]
	var visited: Dictionary = {entry: true}
	var parent_map: Dictionary = {}
	var head: int = 0

	while head < queue.size():
		var curr: Vector2i = queue[head]
		head += 1
		if curr == exit_pos:
			return _reconstruct_path(parent_map, entry, exit_pos)

		var neighbors: Array = edges.get(curr, []) as Array
		for nb_v: Variant in neighbors:
			var nb: Vector2i = nb_v as Vector2i
			if visited.has(nb) or not nodes.has(nb):
				continue
			var nb_cell: Dictionary = nodes[nb] as Dictionary
			if int(nb_cell.get("type", CellType.EMPTY)) == CellType.COLLAPSED_BLOCK:
				continue
			visited[nb] = true
			parent_map[nb] = curr
			queue.append(nb)

	return []


func build_3d_from_layout(layout: Dictionary, kit_name: StringName = &"galeria", parent_container: Node3D = null) -> int:
	var target_parent: Node3D = parent_container if parent_container != null else generated_root
	if target_parent == null:
		target_parent = Node3D.new()
		target_parent.name = "GeneratedCells"
		add_child(target_parent)
		generated_root = target_parent

	for child: Node in target_parent.get_children():
		child.queue_free()

	var nodes: Dictionary = layout.get("nodes", {}) as Dictionary
	var kit: Dictionary = KIT_PREFABS.get(kit_name, KIT_PREFABS[&"galeria"]) as Dictionary
	var floor_scene: PackedScene = ResourceLoader.load(str(kit["floor"])) as PackedScene
	var corr_scene: PackedScene = ResourceLoader.load(str(kit["corridor"])) as PackedScene

	var placed_count: int = 0
	for coord_v: Variant in nodes.keys():
		var coord: Vector2i = coord_v as Vector2i
		var cell_data: Dictionary = nodes[coord] as Dictionary
		var ctype: int = int(cell_data.get("type", CellType.CORRIDOR))
		var prefab: PackedScene = corr_scene if ctype == CellType.CORRIDOR else floor_scene
		if prefab == null:
			continue

		var inst: Node3D = prefab.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = "Cell_%d_%d" % [coord.x, coord.y]
		inst.position = Vector3(float(coord.x) * cell_size, 0.0, float(coord.y) * cell_size)
		target_parent.add_child(inst)
		placed_count += 1

	return placed_count


func _make_cell(coord: Vector2i, ctype: CellType, is_spine: bool) -> Dictionary:
	return {
		"coord": coord,
		"type": int(ctype),
		"is_spine": is_spine,
	}


func _in_bounds(coord: Vector2i, width: int, height: int) -> bool:
	return coord.x >= 0 and coord.x < width and coord.y >= 0 and coord.y < height


func _connect_nodes(edges: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var list_a: Array = edges[a] as Array
	if not list_a.has(b):
		list_a.append(b)
	var list_b: Array = edges[b] as Array
	if not list_b.has(a):
		list_b.append(a)


func _reconstruct_path(parent_map: Dictionary, entry: Vector2i, exit_pos: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var curr: Vector2i = exit_pos
	while curr != entry:
		path.append(curr)
		if not parent_map.has(curr):
			return []
		curr = parent_map[curr] as Vector2i
	path.append(entry)
	path.reverse()
	return path
