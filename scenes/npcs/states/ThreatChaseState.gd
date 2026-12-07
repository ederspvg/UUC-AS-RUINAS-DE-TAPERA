class_name ThreatChaseState
extends State

## Estado de perseguição e ataque corpo-a-corpo.


func physics_update(delta: float) -> void:
	if not (actor is ThreatActorBase):
		return
	var threat: ThreatActorBase = actor as ThreatActorBase
	if not threat.is_threat_active or threat.target_player == null:
		transition_to(&"Patrol")
		return

	var dist: float = threat.move_toward_point(threat.target_player.global_position, threat.chase_speed, delta)
	if dist <= threat.attack_range:
		threat.perform_attack(threat.target_player)
	elif not threat.detect_player(threat.target_player) and dist > threat.vision_cone.view_distance * 1.3:
		threat.investigate_target = threat.target_player.global_position
		threat.target_player = null
		transition_to(&"Investigate")
