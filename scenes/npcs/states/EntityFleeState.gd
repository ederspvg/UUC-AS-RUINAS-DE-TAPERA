class_name EntityFleeState
extends State

## Estado de fuga para criaturas que temem fogo/sinalizador (ex.: Chupa-Cabra).

@export var default_flee_sec: float = 4.0
var _flee_origin: Vector3 = Vector3.ZERO
var _remaining: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_flee_origin = msg.get("origin", Vector3.ZERO) as Vector3
	_remaining = float(msg.get("duration", default_flee_sec))


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		transition_to(&"Patrol")
		return
	if actor is ThreatActorBase:
		var threat: ThreatActorBase = actor as ThreatActorBase
		var away_dir: Vector3 = (threat.global_position - _flee_origin)
		away_dir.y = 0.0
		if away_dir.length_squared() < 0.01:
			away_dir = Vector3.BACK
		var dest: Vector3 = threat.global_position + away_dir.normalized() * 12.0
		threat.move_toward_point(dest, threat.chase_speed * 1.15, delta)
