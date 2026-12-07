class_name HostileSquatterNPC
extends ThreatActorBase

## Ocupante hostil territorial protegendo depósitos clandestinos (Z03/Z05).


func _ready() -> void:
	threat_id = &"ocupante_hostil"
	patrol_speed = 2.2
	chase_speed = 4.0
	attack_damage = 16.0
	causes_bleeding = false
	super._ready()
