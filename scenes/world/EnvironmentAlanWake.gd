class_name TaperaEnvironmentController
extends Node3D

## Controlador da atmosfera visual estilo Alan Wake 1 (neblina fria + contraste térmico).

const COLOR_SLATE_FOG: Color = Color(0.231, 0.322, 0.420, 1.0) # #3b526b
const COLOR_MOONLIGHT: Color = Color(0.45, 0.58, 0.74, 1.0)
const COLOR_AMBER_LAMP: Color = Color(0.890, 0.616, 0.231, 1.0) # #e39d3b
const COLOR_RED_FLARE: Color = Color(0.851, 0.220, 0.118, 1.0) # #d9381e

@export var world_environment: WorldEnvironment = null
@export var moonlight: DirectionalLight3D = null
@export_range(0.01, 0.15, 0.005) var default_fog_density: float = 0.045


func _ready() -> void:
	apply_alan_wake_mist(default_fog_density)


func apply_alan_wake_mist(density: float = 0.045) -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var env: Environment = world_environment.environment
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = COLOR_SLATE_FOG
	env.fog_density = clampf(density, 0.01, 0.15)
	env.ambient_light_color = COLOR_SLATE_FOG

	if moonlight != null:
		moonlight.light_color = COLOR_MOONLIGHT


func get_fog_color() -> Color:
	if world_environment == null or world_environment.environment == null:
		return Color.BLACK
	return world_environment.environment.fog_light_color


func get_fog_density() -> float:
	if world_environment == null or world_environment.environment == null:
		return 0.0
	return world_environment.environment.fog_density
