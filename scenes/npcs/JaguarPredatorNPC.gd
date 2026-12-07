class_name JaguarPredatorNPC
extends ThreatActorBase

## Onça-pintada / Sussuarana da Mata Atlântica (Z06 à noite): emboscada silenciosa letal.

@export var is_nocturnal_only: bool = true


func _ready() -> void:
	threat_id = &"onca"
	patrol_speed = 2.8
	chase_speed = 6.2
	attack_damage = 28.0
	causes_bleeding = true
	super._ready()
	if vision_cone != null:
		vision_cone.view_distance = 18.0
	if hearing_radius != null:
		hearing_radius.hearing_sensitivity = 1.35
	refresh_nocturnal_activity()


func refresh_nocturnal_activity() -> bool:
	if is_nocturnal_only:
		is_threat_active = TimeCycleManager.is_night_or_late()
	else:
		is_threat_active = true
	visible = is_threat_active
	return is_threat_active
