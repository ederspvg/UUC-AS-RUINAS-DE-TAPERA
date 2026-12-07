class_name ThreatPatrolState
extends State

## Estado de patrulha padrão das ameaças.


func physics_update(delta: float) -> void:
	if not (actor is ThreatActorBase):
		return
	var threat: ThreatActorBase = actor as ThreatActorBase
	if not threat.is_threat_active:
		return

	var candidate: Player = threat.find_nearest_player()
	if candidate != null and threat.detect_player(candidate):
		threat.on_target_spotted_behavior(candidate)
		return

	if not threat.patrol_points.is_empty():
		var dest: Vector3 = threat.get_current_patrol_target()
		var dist: float = threat.move_toward_point(dest, threat.patrol_speed, delta)
		if dist <= 0.35:
			threat.advance_patrol_point()
