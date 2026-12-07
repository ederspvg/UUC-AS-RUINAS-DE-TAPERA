class_name VisionCone3D
extends Node3D

## Sensor visual reutilizável com cone de visão, bônus de detecção por lanterna e linha de visão.

signal target_spotted(target: Node3D)
signal target_lost(target: Node3D)

@export var view_distance: float = 16.0
@export var fov_degrees: float = 65.0
@export var light_bonus_range: float = 8.0
@export var crouch_range_multiplier: float = 0.65
@export var check_line_of_sight: bool = true
@export var los_collision_mask: int = 1

var last_seen_target: Node3D = null


func get_effective_view_distance(target: Node3D) -> float:
	var eff: float = view_distance
	if target is Player:
		var p: Player = target as Player
		if p.flashlight_rig != null and p.flashlight_rig.is_on:
			eff += light_bonus_range
		if p.is_crouching:
			eff *= crouch_range_multiplier
	return eff


func can_see_target(target: Node3D, exclude_rids: Array[RID] = []) -> bool:
	if target == null:
		return false

	var origin: Vector3 = global_position
	var target_pos: Vector3 = target.global_position + Vector3(0.0, 1.0, 0.0)
	var to_target: Vector3 = target_pos - origin
	var dist: float = Vector3(to_target.x, 0.0, to_target.z).length()
	var max_dist: float = get_effective_view_distance(target)
	if dist > max_dist or dist < 0.001:
		_notify_lost(target)
		return false

	var forward: Vector3 = -global_transform.basis.z
	var flat_forward: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	var flat_dir: Vector3 = Vector3(to_target.x, 0.0, to_target.z).normalized()
	if flat_forward.length_squared() < 0.001:
		flat_forward = Vector3.FORWARD

	var cos_angle: float = clampf(flat_forward.dot(flat_dir), -1.0, 1.0)
	var angle_deg: float = rad_to_deg(acos(cos_angle))
	if angle_deg > fov_degrees * 0.5:
		_notify_lost(target)
		return false

	if check_line_of_sight and is_inside_tree() and get_world_3d() != null:
		var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		if space_state != null:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, target_pos, los_collision_mask, exclude_rids)
			var hit: Dictionary = space_state.intersect_ray(query)
			if not hit.is_empty():
				var collider: Variant = hit.get("collider", null)
				if collider != target:
					_notify_lost(target)
					return false

	if last_seen_target != target:
		last_seen_target = target
		target_spotted.emit(target)
	return true


func _notify_lost(target: Node3D) -> void:
	if last_seen_target == target:
		last_seen_target = null
		target_lost.emit(target)
