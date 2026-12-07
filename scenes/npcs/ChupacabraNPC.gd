class_name ChupacabraNPC
extends ThreatActorBase

## Chupa-Cabra (Camada 3): ágil furtivo que drena estamina/sangue e foge de fogo/sinalizador.

signal fled_from_fire(fire_origin: Vector3)

@export var stamina_drain_on_hit: float = 25.0
@export var fire_fear_radius: float = 18.0


func _ready() -> void:
	threat_id = &"chupa_cabra"
	patrol_speed = 3.0
	chase_speed = 6.5
	attack_damage = 14.0
	causes_bleeding = true
	super._ready()


func _build_default_states(fsm: StateMachine) -> void:
	super._build_default_states(fsm)
	var flee: EntityFleeState = EntityFleeState.new()
	flee.name = &"Flee"
	fsm.add_child(flee)


func perform_attack(player: Player) -> bool:
	if not super.perform_attack(player):
		return false
	player.stamina = maxf(0.0, player.stamina - stamina_drain_on_hit)
	EventBus.player_stamina_changed.emit(player.stamina, player.max_stamina)
	return true


func react_to_flare(flare_origin: Vector3) -> bool:
	if global_position.distance_to(flare_origin) > fire_fear_radius:
		return false
	target_player = null
	if state_machine != null and state_machine.has_state(&"Flee"):
		state_machine.transition_to(&"Flee", {"origin": flare_origin, "duration": 4.0})
	fled_from_fire.emit(flare_origin)
	return true


func _on_sound_heard(origin: Vector3, intensity: float, source_tag: StringName) -> void:
	if source_tag == &"flare_ignited":
		react_to_flare(origin)
		return
	super._on_sound_heard(origin, intensity, source_tag)
