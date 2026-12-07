class_name TelekineticGhostNPC
extends ThreatActorBase

## Fantasma Telecinético (Camada 3): apaga luzes, arremessa RigidBody3D e reage a flash/EMF.

signal lights_extinguished(count: int)
signal prop_thrown(prop: RigidBody3D, target_pos: Vector3)
signal ghost_stunned(source_tag: StringName)

@export var telekinesis_range: float = 12.0
@export var throw_impulse: float = 14.0
@export var stun_duration_sec: float = 3.0

var emf_activity_level: float = 0.85


func _ready() -> void:
	threat_id = &"fantasma"
	patrol_speed = 1.8
	chase_speed = 3.8
	attack_damage = 18.0
	causes_bleeding = false
	super._ready()


func _build_default_states(fsm: StateMachine) -> void:
	super._build_default_states(fsm)
	var stunned: EntityStunnedState = EntityStunnedState.new()
	stunned.name = &"Stunned"
	fsm.add_child(stunned)


func extinguish_nearby_lights(player: Player = null, scene_lights: Array[Light3D] = []) -> int:
	if not is_threat_active or get_current_state_name() == &"Stunned":
		return 0

	var turned_off: int = 0
	if player != null and player.flashlight_rig != null and player.flashlight_rig.is_on:
		if global_position.distance_to(player.global_position) <= telekinesis_range:
			player.flashlight_rig.set_enabled(false)
			turned_off += 1

	for light: Light3D in scene_lights:
		if light != null and light.visible and global_position.distance_to(light.global_position) <= telekinesis_range:
			light.visible = false
			turned_off += 1

	if turned_off > 0:
		lights_extinguished.emit(turned_off)
	return turned_off


func throw_nearby_prop(prop: RigidBody3D, target_pos: Vector3) -> bool:
	if prop == null or not is_threat_active or get_current_state_name() == &"Stunned":
		return false
	if global_position.distance_to(prop.global_position) > telekinesis_range:
		return false

	var dir: Vector3 = (target_pos - prop.global_position)
	if dir.length_squared() < 0.001:
		dir = Vector3.FORWARD
	dir = (dir.normalized() + Vector3(0.0, 0.25, 0.0)).normalized()
	prop.sleeping = false
	prop.apply_central_impulse(dir * throw_impulse)
	EventBus.noise_emitted.emit(prop.global_position, 14.0, 0.75, &"telekinesis_throw")
	prop_thrown.emit(prop, target_pos)
	return true


func react_to_emf_or_flash(source_tag: StringName = &"camera_flash") -> void:
	if state_machine != null and state_machine.has_state(&"Stunned"):
		state_machine.transition_to(&"Stunned", {"duration": stun_duration_sec})
	ghost_stunned.emit(source_tag)


func _on_flash_detected(_origin: Vector3, _intensity: float) -> void:
	react_to_emf_or_flash(&"camera_flash")
