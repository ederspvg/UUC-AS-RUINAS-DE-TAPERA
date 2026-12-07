class_name Z03CasasDeMaquinas
extends Node3D

## Casas de Máquinas (Z03): funicular, caldeiras, puzzle de fusíveis e armadilhas físicas da Camada 1.

@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var fuse_panel: ElectricalFusePanel = null
@export var fuse_pickup_a: ItemPickup3D = null
@export var fuse_pickup_b: ItemPickup3D = null
@export var blueprint_pickup: LorePickup3D = null
@export var rotten_floor_trap: RottenFloorTrap = null
@export var rusty_iron_hazard: RustyIronHazard = null
@export var transition_to_station: ZoneTransition = null
@export var transition_to_fluvial: ZoneTransition = null


func _ready() -> void:
	if environment_controller != null:
		var base_density: float = environment_controller.default_fog_density
		environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier())
