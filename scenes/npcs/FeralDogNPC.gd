class_name FeralDogNPC
extends ThreatActorBase

## Cão feral ágil de audição apurada (Z02/Z03): late alertando vigias e causa sangramento.


func _ready() -> void:
	threat_id = &"cao_feral"
	patrol_speed = 2.6
	chase_speed = 5.6
	attack_damage = 14.0
	causes_bleeding = true
	super._ready()
	if hearing_radius != null:
		hearing_radius.hearing_sensitivity = 1.4


func on_target_spotted_behavior(player: Player) -> void:
	EventBus.noise_emitted.emit(global_position, 18.0, 0.85, &"dog_bark")
	super.on_target_spotted_behavior(player)
