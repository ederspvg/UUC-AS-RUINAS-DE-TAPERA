class_name GiantCaimanNPC
extends ThreatActorBase

## Jacaré-de-papo-amarelo gigante das Galerias Fluviais (Z04): ativo apenas com água alta.


func _ready() -> void:
	threat_id = &"jacare"
	patrol_speed = 1.6
	chase_speed = 4.4
	attack_damage = 24.0
	causes_bleeding = true
	super._ready()
	refresh_water_activity()


func refresh_water_activity() -> bool:
	var drained: bool = SaveSystem.has_flag(&"z04_galleries_drained")
	is_threat_active = not drained
	visible = is_threat_active
	return is_threat_active
