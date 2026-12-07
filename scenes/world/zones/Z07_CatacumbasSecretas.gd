class_name Z07CatacumbasSecretas
extends Node3D

## Catacumbas Secretas (Z07): nichos funerários dos operários e puzzle do túnel da Hidrelétrica.

@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var worker_lore_pickup: LorePickup3D = null
@export var tunnel_key_pickup: ItemPickup3D = null
@export var tunnel_puzzle: CatacombTunnelPuzzle = null
@export var transition_to_bunker: ZoneTransition = null
@export var transition_to_hydro_lab: ZoneTransition = null


func _ready() -> void:
	if environment_controller != null:
		var base_density: float = environment_controller.default_fog_density
		environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier() * 1.15)
