class_name ThreatInvestigateState
extends State

## Estado de investigação: move-se até a última origem de som (tosse/flash) ou luz.

@export var investigate_timeout_sec: float = 5.0
var _timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_timer = 0.0


func physics_update(delta: float) -> void:
	if not (actor is ThreatActorBase):
		return
	var threat: ThreatActorBase = actor as ThreatActorBase
	if not threat.is_threat_active:
		transition_to(&"Patrol")
		return

	var candidate: Player = threat.find_nearest_player()
	if candidate != null and threat.detect_player(candidate):
		threat.on_target_spotted_behavior(candidate)
		return

	_timer += delta
	var dist: float = threat.move_toward_point(threat.investigate_target, threat.patrol_speed * 1.2, delta)
	if dist <= 0.6 or _timer >= investigate_timeout_sec:
		if threat.hearing_radius != null:
			threat.hearing_radius.clear_stimulus()
		transition_to(&"Patrol")
