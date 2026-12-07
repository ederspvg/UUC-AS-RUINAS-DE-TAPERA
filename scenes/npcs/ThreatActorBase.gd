class_name ThreatActorBase
extends CharacterBody3D

## Classe base de ameaças reais/sobrenaturais com FSM explícita, visão e audição.

signal attacked_player(actor: ThreatActorBase, player: Player, damage: float)

@export var threat_id: StringName = &"threat_base"
@export var state_machine: StateMachine = null
@export var vision_cone: VisionCone3D = null
@export var hearing_radius: HearingRadius = null
@export var patrol_points: Array[Vector3] = []
@export var patrol_speed: float = 2.0
@export var chase_speed: float = 4.2
@export var attack_range: float = 1.8
@export var attack_damage: float = 15.0
@export var causes_bleeding: bool = false
@export var attack_cooldown_sec: float = 1.4

var target_player: Player = null
var investigate_target: Vector3 = Vector3.ZERO
var is_threat_active: bool = true
var _patrol_index: int = 0
var _attack_cooldown: float = 0.0


func _ready() -> void:
	add_to_group(&"threat_actor")
	_ensure_components()


func _physics_process(delta: float) -> void:
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)


func _ensure_components() -> void:
	if vision_cone == null:
		vision_cone = VisionCone3D.new()
		vision_cone.name = &"VisionCone3D"
		vision_cone.position = Vector3(0.0, 1.4, 0.0)
		add_child(vision_cone)

	if hearing_radius == null:
		hearing_radius = HearingRadius.new()
		hearing_radius.name = &"HearingRadius"
		hearing_radius.position = Vector3(0.0, 1.4, 0.0)
		add_child(hearing_radius)

	if not hearing_radius.sound_heard.is_connected(_on_sound_heard):
		hearing_radius.sound_heard.connect(_on_sound_heard)
	if not hearing_radius.flash_detected.is_connected(_on_flash_detected):
		hearing_radius.flash_detected.connect(_on_flash_detected)

	if state_machine == null:
		state_machine = StateMachine.new()
		state_machine.name = &"StateMachine"
		state_machine.actor_node = self
		_build_default_states(state_machine)
		add_child(state_machine)


func _build_default_states(fsm: StateMachine) -> void:
	var patrol: ThreatPatrolState = ThreatPatrolState.new()
	patrol.name = &"Patrol"
	var invest: ThreatInvestigateState = ThreatInvestigateState.new()
	invest.name = &"Investigate"
	var chase: ThreatChaseState = ThreatChaseState.new()
	chase.name = &"Chase"

	fsm.add_child(patrol)
	fsm.add_child(invest)
	fsm.add_child(chase)
	fsm.initial_state = patrol


func get_current_state_name() -> StringName:
	if state_machine == null:
		return &""
	return state_machine.get_current_state_name()


func detect_player(player: Player) -> bool:
	if not is_threat_active or player == null or vision_cone == null:
		return false
	var exclude: Array[RID] = [get_rid()]
	if vision_cone.can_see_target(player, exclude):
		target_player = player
		return true
	return false


func find_nearest_player() -> Player:
	if not is_inside_tree():
		return target_player
	var best: Player = null
	var best_d_sq: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if node is Player:
			var p: Player = node as Player
			var d_sq: float = global_position.distance_squared_to(p.global_position)
			if d_sq < best_d_sq:
				best_d_sq = d_sq
				best = p
	return best


func move_toward_point(dest: Vector3, speed: float, delta: float) -> float:
	var delta_xz: Vector3 = Vector3(dest.x - global_position.x, 0.0, dest.z - global_position.z)
	var dist: float = delta_xz.length()
	if dist <= 0.15:
		velocity.x = 0.0
		velocity.z = 0.0
		return dist

	var dir: Vector3 = delta_xz / dist
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_inside_tree():
		move_and_slide()
	else:
		global_position += velocity * delta

	var yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = yaw
	return dist


func get_current_patrol_target() -> Vector3:
	if patrol_points.is_empty():
		return global_position
	return patrol_points[_patrol_index % patrol_points.size()]


func advance_patrol_point() -> void:
	if patrol_points.is_empty():
		return
	_patrol_index = (_patrol_index + 1) % patrol_points.size()


func perform_attack(player: Player) -> bool:
	if not is_threat_active or player == null or _attack_cooldown > 0.0:
		return false
	if global_position.distance_to(player.global_position) > attack_range:
		return false

	player.apply_damage(attack_damage)
	if causes_bleeding:
		player.set_status(&"bleeding", true)
	_attack_cooldown = attack_cooldown_sec
	attacked_player.emit(self, player, attack_damage)
	return true


func on_target_spotted_behavior(player: Player) -> void:
	target_player = player
	if state_machine != null and state_machine.has_state(&"Chase"):
		state_machine.transition_to(&"Chase")


func _on_sound_heard(origin: Vector3, _intensity: float, _source_tag: StringName) -> void:
	if not is_threat_active:
		return
	investigate_target = origin
	if state_machine != null and get_current_state_name() == &"Patrol" and state_machine.has_state(&"Investigate"):
		state_machine.transition_to(&"Investigate")


func _on_flash_detected(origin: Vector3, _intensity: float) -> void:
	if not is_threat_active:
		return
	var curr: StringName = get_current_state_name()
	if curr == &"Chase" or curr == &"Flee" or curr == &"Stunned":
		return
	investigate_target = origin
	if state_machine != null and state_machine.has_state(&"Investigate"):
		state_machine.transition_to(&"Investigate")
