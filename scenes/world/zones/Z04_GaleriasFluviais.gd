class_name Z04GaleriasFluviais
extends Node3D

## Galerias Fluviais (Z04): água turva, lentidão na água, válvula de drenagem e saída para Z05.

@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var water_volume: FluvialWaterVolume = null
@export var drainage_valve: DrainageValve = null
@export var transition_to_machines: ZoneTransition = null
@export var transition_to_subterranean: ZoneTransition = null


func _ready() -> void:
	if environment_controller != null:
		var base_density: float = environment_controller.default_fog_density
		environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier())
