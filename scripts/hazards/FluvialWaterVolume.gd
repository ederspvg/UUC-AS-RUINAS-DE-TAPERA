class_name FluvialWaterVolume
extends Area3D

## Volume de água turva nas Galerias Fluviais: aplica lentidão ao jogador e drena via válvulas.

signal water_level_changed(is_drained: bool)

@export var water_slow_multiplier: float = 0.52
@export var high_water_y: float = 0.95
@export var drained_water_y: float = -0.15
@export var water_mesh: MeshInstance3D = null

var is_drained: bool = false
var _submerged_player: Player = null


func _ready() -> void:
	monitoring = true
	monitorable = false
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	_apply_water_visual()


func set_drained(drained: bool) -> void:
	if is_drained == drained:
		return
	is_drained = drained
	_apply_water_visual()
	if _submerged_player != null:
		_submerged_player.set_environment_speed_multiplier(1.0 if is_drained else water_slow_multiplier)
	water_level_changed.emit(is_drained)


func apply_submersion(player: Player, submerged: bool) -> void:
	if player == null:
		return
	if submerged:
		_submerged_player = player
		player.set_environment_speed_multiplier(1.0 if is_drained else water_slow_multiplier)
	else:
		if _submerged_player == player:
			_submerged_player = null
		player.set_environment_speed_multiplier(1.0)


func _apply_water_visual() -> void:
	if water_mesh != null:
		water_mesh.position.y = drained_water_y if is_drained else high_water_y


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		apply_submersion(body as Player, true)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		apply_submersion(body as Player, false)
