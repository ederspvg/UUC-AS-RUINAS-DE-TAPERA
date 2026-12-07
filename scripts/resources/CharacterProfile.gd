class_name CharacterProfile
extends Resource

## Perfil de personagem do elenco UUC (pilotos jogáveis e slots expansíveis 04–09).

@export var id: StringName = &""
@export var slot_index: int = 1
@export var codename: String = ""
@export var full_name: String = ""
@export var archetype: String = ""
@export_multiline var bio: String = ""
@export_multiline var secret_motivation: String = ""
@export var is_playable_unlocked: bool = false
@export var model_scene_path: String = ""
@export var mesh_config: Dictionary = {}
@export var starting_items: Array[ItemData] = []
@export var stats: Dictionary = {
	"stamina": 100.0,
	"stealth": 1.0,
	"sanity_res": 1.0,
	"carry_slots": 6,
}
@export var passive_skill: String = ""
@export_multiline var passive_skill_desc: String = ""
@export var personal_quest_flags: Array[StringName] = []
@export var npc_dialogue_set: String = ""


func get_stat_float(key: String, default_value: float = 1.0) -> float:
	if stats.has(key):
		return float(stats[key])
	return default_value


func get_carry_slots() -> int:
	if stats.has("carry_slots"):
		return int(stats["carry_slots"])
	return 6


func get_max_stamina() -> float:
	return get_stat_float("stamina", 100.0)


func get_stealth_factor() -> float:
	return get_stat_float("stealth", 1.0)


func get_sanity_resistance() -> float:
	return get_stat_float("sanity_res", 1.0)
