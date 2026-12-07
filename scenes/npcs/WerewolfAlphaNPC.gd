class_name WerewolfAlphaNPC
extends ThreatActorBase

## Lobisomem / Experimento Alfa (Camada 3): guiado por som agudo e rastro de sangue.

signal blood_scent_detected(player: Player)

@export var blood_scent_range: float = 24.0


func _ready() -> void:
	threat_id = &"lobisomem_alfa"
	patrol_speed = 2.8
	chase_speed = 6.8
	attack_damage = 32.0
	causes_bleeding = true
	super._ready()
	if hearing_radius != null:
		hearing_radius.hearing_sensitivity = 1.6
		hearing_radius.max_hearing_range = 34.0


func track_bleeding_player(player: Player) -> bool:
	if not is_threat_active or player == null or not player.is_bleeding:
		return false
	if global_position.distance_to(player.global_position) > blood_scent_range:
		return false
	target_player = player
	investigate_target = player.global_position
	if state_machine != null and state_machine.has_state(&"Chase"):
		state_machine.transition_to(&"Chase")
	blood_scent_detected.emit(player)
	return true


func _on_sound_heard(origin: Vector3, intensity: float, source_tag: StringName) -> void:
	super._on_sound_heard(origin, intensity, source_tag)
	if source_tag == &"cough" or source_tag == &"shotgun_blast":
		investigate_target = origin
		var nearest: Player = find_nearest_player()
		if nearest != null:
			target_player = nearest
		if state_machine != null and state_machine.has_state(&"Chase") and target_player != null:
			state_machine.transition_to(&"Chase")
