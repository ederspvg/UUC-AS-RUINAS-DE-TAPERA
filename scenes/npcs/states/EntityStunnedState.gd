class_name EntityStunnedState
extends State

## Estado de atordoamento para entidades sobrenaturais (ex.: Fantasma atingido por flash/EMF).

@export var default_stun_sec: float = 3.0
var _remaining: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_remaining = float(msg.get("duration", default_stun_sec))


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		transition_to(&"Patrol")
