class_name UUCAllyEncounterManager
extends Node

## Gerenciador de Encontros Cooperativos UUC: spawna aliado diferente do personagem ativo.

signal ally_spawned(ally_node: UUCAllyNPC, profile: CharacterProfile)

@export var profiles_dir: String = "res://data/characters"
@export var default_gift_paths: Array[String] = [
	"res://data/items/battery_pack.tres",
	"res://data/items/bandage.tres",
	"res://data/items/mask_filter.tres",
]

var _profiles: Array[CharacterProfile] = []


func _ready() -> void:
	reload_profiles()


func reload_profiles() -> void:
	_profiles.clear()
	var dir: DirAccess = DirAccess.open(profiles_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".tres"):
			var res: Resource = ResourceLoader.load(profiles_dir.path_join(fname))
			if res is CharacterProfile:
				_profiles.append(res as CharacterProfile)
		fname = dir.get_next()
	dir.list_dir_end()
	_profiles.sort_custom(func(a: CharacterProfile, b: CharacterProfile) -> bool:
		return a.slot_index < b.slot_index
	)


func get_eligible_allies(active_profile_id: StringName) -> Array[CharacterProfile]:
	if _profiles.is_empty():
		reload_profiles()
	var eligible: Array[CharacterProfile] = []
	for p: CharacterProfile in _profiles:
		if p.id != active_profile_id:
			eligible.append(p)
	return eligible


func select_eligible_ally(active_profile_id: StringName, seed_value: int = 0) -> CharacterProfile:
	var eligible: Array[CharacterProfile] = get_eligible_allies(active_profile_id)
	if eligible.is_empty():
		return null
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var idx: int = rng.randi_range(0, eligible.size() - 1)
	return eligible[idx]


func spawn_ally_encounter(parent: Node3D, active_profile_id: StringName, spawn_pos: Vector3, seed_value: int = 0) -> UUCAllyNPC:
	var chosen: CharacterProfile = select_eligible_ally(active_profile_id, seed_value)
	if chosen == null or parent == null:
		return null

	var ally: UUCAllyNPC = UUCAllyNPC.new()
	ally.name = StringName("Ally_" + String(chosen.id))
	ally.profile = chosen
	ally.position = spawn_pos
	ally.shared_clue_flag = StringName("ally_hint_" + String(chosen.id))

	var col: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 1.6
	col.shape = sphere
	ally.add_child(col)

	if chosen.model_scene_path != "" and ResourceLoader.exists(chosen.model_scene_path):
		var model_scene: PackedScene = ResourceLoader.load(chosen.model_scene_path) as PackedScene
		if model_scene != null:
			var model_inst: Node3D = model_scene.instantiate() as Node3D
			if model_inst != null:
				ally.add_child(model_inst)

	if not default_gift_paths.is_empty():
		var gift_idx: int = absi(seed_value) % default_gift_paths.size()
		var gift_res: Resource = ResourceLoader.load(default_gift_paths[gift_idx])
		if gift_res is ItemData:
			ally.gift_item = gift_res as ItemData

	parent.add_child(ally)
	ally_spawned.emit(ally, chosen)
	return ally
