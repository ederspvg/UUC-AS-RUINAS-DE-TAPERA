class_name Player
extends CharacterBody3D

## Controlador principal do jogador em 3ª pessoa Over-the-Shoulder com FSM, estamina e status fisiológicos.

enum ToolType {
	NONE = 0,
	CAMERA = 1,
	BINOCULAR = 2,
	INSPECT = 3,
}

@export_group("Referências")
@export var state_machine: StateMachine = null
@export var camera_pivot: Node3D = null
@export var spring_arm: SpringArm3D = null
@export var camera: Camera3D = null
@export var standing_collision: CollisionShape3D = null
@export var crouching_collision: CollisionShape3D = null
@export var visual_root: Node3D = null
@export var flashlight_rig: FlashlightRig = null
@export var tool_raycast: RayCast3D = null
@export var inventory: InventorySystem = null
@export var interaction_area: Area3D = null

@export_group("Movimento")
@export var walk_speed: float = 3.2
@export var sprint_speed: float = 5.6
@export var crouch_speed: float = 1.8
@export var injured_speed_multiplier: float = 0.72
@export var acceleration: float = 12.0
@export var gravity: float = 20.0

@export_group("Câmera Híbrida")
@export var mouse_sensitivity: float = 0.0022
@export var min_pitch_deg: float = -70.0
@export var max_pitch_deg: float = 70.0
@export var shoulder_offset_x: float = 0.48
@export var standing_pivot_y: float = 1.48
@export var crouching_pivot_y: float = 0.96
@export var ots_arm_length: float = 2.15
@export var ots_fov: float = 70.0
@export var first_person_fov: float = 55.0
@export var binocular_fov: float = 36.0
@export var camera_lerp_speed: float = 10.0
@export var head_bob_enabled: bool = true
@export var flash_reduction_enabled: bool = false

@export_group("Estamina & Saúde")
@export var max_stamina: float = 100.0
@export var stamina_drain_per_sec: float = 22.0
@export var stamina_regen_idle_per_sec: float = 18.0
@export var stamina_regen_walk_per_sec: float = 9.0
@export var stamina_regen_crouch_per_sec: float = 14.0
@export var exhaustion_recovery_threshold: float = 25.0
@export var max_health: float = 100.0
@export var bleeding_damage_per_sec: float = 1.5
@export var intoxicated_damage_per_sec: float = 0.8
@export var cough_interval_sec: float = 4.0
@export var cough_noise_radius: float = 18.0

var stamina: float = 100.0
var health: float = 100.0
var is_exhausted: bool = false
var is_crouching: bool = false
var is_first_person_mode: bool = false
var active_tool: ToolType = ToolType.CAMERA

var is_bleeding: bool = false
var is_coughing: bool = false
var is_intoxicated: bool = false

var is_mask_equipped: bool = false
var mask_filter_charge: float = 0.0
var max_mask_filter: float = 100.0
var environment_speed_multiplier: float = 1.0

var _pitch_rad: float = 0.0
var _cough_timer: float = 0.0
var _footstep_timer: float = 0.0


func _ready() -> void:
	add_to_group(&"player")
	stamina = max_stamina
	health = max_health
	_apply_crouch_collision(false)

	if camera_pivot != null:
		camera_pivot.position = Vector3(shoulder_offset_x, standing_pivot_y, 0.0)
	if spring_arm != null:
		spring_arm.spring_length = ots_arm_length
	if camera != null:
		camera.fov = ots_fov

	if state_machine != null and not state_machine.state_changed.is_connected(_on_state_machine_changed):
		state_machine.state_changed.connect(_on_state_machine_changed)

	EventBus.player_stamina_changed.emit(stamina, max_stamina)
	EventBus.player_health_changed.emit(health, max_health)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mouse_motion: InputEventMouseMotion = event as InputEventMouseMotion
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			rotate_camera(mouse_motion.relative)
	elif event.is_action_pressed(&"inspect_camera"):
		set_first_person_mode(true)
	elif event.is_action_released(&"inspect_camera"):
		set_first_person_mode(false)
	elif event.is_action_pressed(&"interact"):
		try_interact()
	elif event.is_action_pressed(&"use_mask"):
		toggle_mask()


func _physics_process(delta: float) -> void:
	_update_camera_rig(delta)
	_update_physiological_statuses(delta)


func rotate_camera(relative: Vector2) -> void:
	rotate_y(-relative.x * mouse_sensitivity)
	_pitch_rad = clampf(
		_pitch_rad - relative.y * mouse_sensitivity,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	if camera_pivot != null:
		camera_pivot.rotation.x = _pitch_rad


func set_first_person_mode(enabled: bool) -> void:
	if is_first_person_mode == enabled:
		return
	is_first_person_mode = enabled
	if visual_root != null:
		visual_root.visible = not enabled
	if tool_raycast != null:
		tool_raycast.enabled = enabled
	EventBus.camera_mode_changed.emit(enabled)


func set_active_tool(tool_type: ToolType) -> void:
	active_tool = tool_type


func get_inspected_target() -> Node:
	if not is_first_person_mode or tool_raycast == null:
		return null
	tool_raycast.force_raycast_update()
	if tool_raycast.is_colliding():
		return tool_raycast.get_collider() as Node
	return null


func get_nearest_interactable() -> Interactable3D:
	if interaction_area == null:
		return null
	var nearest: Interactable3D = null
	var best_dist_sq: float = INF
	for area: Area3D in interaction_area.get_overlapping_areas():
		if area is Interactable3D:
			var cand: Interactable3D = area as Interactable3D
			if not cand.is_enabled:
				continue
			var d_sq: float = global_position.distance_squared_to(cand.global_position)
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				nearest = cand
	return nearest


func try_interact() -> Interactable3D:
	var target: Interactable3D = get_nearest_interactable()
	if target != null and target.interact(self):
		return target
	return null


func _update_camera_rig(delta: float) -> void:
	if camera_pivot == null:
		return

	var base_y: float = crouching_pivot_y if is_crouching else standing_pivot_y
	var target_pivot_pos: Vector3 = Vector3(0.0, base_y + 0.14, 0.0) if is_first_person_mode else Vector3(shoulder_offset_x, base_y, 0.0)
	var target_arm_len: float = 0.0 if is_first_person_mode else ots_arm_length
	var target_fp_fov: float = binocular_fov if active_tool == ToolType.BINOCULAR else first_person_fov
	var target_fov: float = target_fp_fov if is_first_person_mode else ots_fov
	var t: float = clampf(camera_lerp_speed * delta, 0.0, 1.0)

	camera_pivot.position = camera_pivot.position.lerp(target_pivot_pos, t)
	if spring_arm != null:
		spring_arm.spring_length = lerpf(spring_arm.spring_length, target_arm_len, t)
	if camera != null:
		camera.fov = lerpf(camera.fov, target_fov, t)


func get_move_input_vector() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_backward")


func get_effective_speed(base_speed: float) -> float:
	var speed: float = base_speed * environment_speed_multiplier
	if is_bleeding:
		speed *= injured_speed_multiplier
	if is_first_person_mode:
		speed *= 0.65
	return speed


func set_environment_speed_multiplier(mult: float) -> void:
	environment_speed_multiplier = clampf(mult, 0.2, 1.5)


func toggle_mask() -> bool:
	if is_mask_equipped:
		is_mask_equipped = false
		EventBus.player_status_changed.emit(&"mask_equipped", false)
		return false

	if mask_filter_charge <= 0.0 and inventory != null and inventory.has_item(&"mask_filter", 1):
		inventory.use_item(&"mask_filter", self, flashlight_rig)

	is_mask_equipped = true
	EventBus.player_status_changed.emit(&"mask_equipped", true)
	return true


func has_active_gas_protection() -> bool:
	return is_mask_equipped and mask_filter_charge > 0.0


func recharge_mask_filter(amount: float) -> void:
	if amount <= 0.0:
		return
	mask_filter_charge = minf(max_mask_filter, mask_filter_charge + amount)


func consume_mask_filter(delta: float, drain_per_sec: float) -> bool:
	if not has_active_gas_protection():
		return false
	mask_filter_charge = maxf(0.0, mask_filter_charge - drain_per_sec * delta)
	return mask_filter_charge > 0.0


func move_character(input_dir: Vector2, base_speed: float, delta: float) -> void:
	var forward_dir: Vector3 = -global_transform.basis.z
	var right_dir: Vector3 = global_transform.basis.x
	var wish_dir: Vector3 = (right_dir * input_dir.x - forward_dir * input_dir.y)
	if wish_dir.length_squared() > 1.0:
		wish_dir = wish_dir.normalized()

	var target_speed: float = get_effective_speed(base_speed)
	var target_vel_xz: Vector3 = wish_dir * target_speed
	var accel_weight: float = clampf(acceleration * delta, 0.0, 1.0)

	velocity.x = lerpf(velocity.x, target_vel_xz.x, accel_weight)
	velocity.z = lerpf(velocity.z, target_vel_xz.z, accel_weight)

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	move_and_slide()

	if visual_root != null and not is_first_person_mode and wish_dir.length_squared() > 0.01:
		var target_yaw: float = atan2(-wish_dir.x, -wish_dir.z)
		visual_root.global_rotation.y = lerp_angle(visual_root.global_rotation.y, target_yaw, clampf(10.0 * delta, 0.0, 1.0))


func tick_footstep_noise(delta: float, interval_sec: float, radius: float, intensity: float, tag: StringName) -> void:
	_footstep_timer += delta
	if _footstep_timer >= interval_sec:
		_footstep_timer = 0.0
		EventBus.noise_emitted.emit(global_position, radius, intensity, tag)


func reset_footstep_timer() -> void:
	_footstep_timer = 0.0


func set_crouching(crouching: bool) -> void:
	if is_crouching == crouching:
		return
	is_crouching = crouching
	_apply_crouch_collision(crouching)


func _apply_crouch_collision(crouching: bool) -> void:
	if standing_collision != null:
		standing_collision.disabled = crouching
	if crouching_collision != null:
		crouching_collision.disabled = not crouching


func can_sprint() -> bool:
	if is_exhausted or is_crouching or is_first_person_mode:
		return false
	return stamina > 0.0


func consume_stamina(delta: float) -> void:
	var prev: float = stamina
	stamina = maxf(0.0, stamina - stamina_drain_per_sec * delta)
	if not is_equal_approx(prev, stamina):
		EventBus.player_stamina_changed.emit(stamina, max_stamina)
	if stamina <= 0.0 and not is_exhausted:
		is_exhausted = true
		EventBus.player_status_changed.emit(&"exhausted", true)


func regenerate_stamina(delta: float, rate: float) -> void:
	var effective_rate: float = rate * (0.5 if is_intoxicated else 1.0)
	var prev: float = stamina
	stamina = minf(max_stamina, stamina + effective_rate * delta)
	if not is_equal_approx(prev, stamina):
		EventBus.player_stamina_changed.emit(stamina, max_stamina)
	if is_exhausted and stamina >= exhaustion_recovery_threshold:
		is_exhausted = false
		EventBus.player_status_changed.emit(&"exhausted", false)


func apply_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev: float = health
	health = maxf(0.0, health - amount)
	if not is_equal_approx(prev, health):
		EventBus.player_health_changed.emit(health, max_health)


func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev: float = health
	health = minf(max_health, health + amount)
	if not is_equal_approx(prev, health):
		EventBus.player_health_changed.emit(health, max_health)


func set_status(status_name: StringName, active: bool) -> void:
	match status_name:
		&"bleeding":
			if is_bleeding != active:
				is_bleeding = active
				EventBus.player_status_changed.emit(&"bleeding", active)
		&"coughing":
			if is_coughing != active:
				is_coughing = active
				if active:
					_cough_timer = cough_interval_sec
				EventBus.player_status_changed.emit(&"coughing", active)
		&"intoxicated":
			if is_intoxicated != active:
				is_intoxicated = active
				EventBus.player_status_changed.emit(&"intoxicated", active)
		_:
			push_warning("Status fisiológico desconhecido: %s" % String(status_name))


func has_status(status_name: StringName) -> bool:
	match status_name:
		&"bleeding":
			return is_bleeding
		&"coughing":
			return is_coughing
		&"intoxicated":
			return is_intoxicated
		&"exhausted":
			return is_exhausted
		_:
			return false


func _update_physiological_statuses(delta: float) -> void:
	if is_bleeding:
		apply_damage(bleeding_damage_per_sec * delta)
	if is_intoxicated:
		apply_damage(intoxicated_damage_per_sec * delta)
	if is_coughing:
		_cough_timer += delta
		if _cough_timer >= cough_interval_sec:
			_cough_timer = 0.0
			EventBus.noise_emitted.emit(global_position, cough_noise_radius, 0.9, &"cough")


func get_current_state_name() -> StringName:
	if state_machine == null:
		return &""
	return state_machine.get_current_state_name()


func _on_state_machine_changed(previous_state: StringName, new_state: StringName) -> void:
	EventBus.player_state_changed.emit(previous_state, new_state)
