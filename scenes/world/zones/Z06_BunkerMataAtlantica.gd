class_name Z06BunkerMataAtlantica
extends Node3D

## Bunker na Mata Atlântica (Z06): trilha na mata, névoa densa, armadilha, onça noturna e bunker camuflado.

@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var bunker_lock: BunkerKeypadLock = null
@export var access_log_pickup: LorePickup3D = null
@export var pitfall_trap: RottenFloorTrap = null
@export var jaguar_predator: JaguarPredatorNPC = null
@export var transition_to_subterranean: ZoneTransition = null
@export var transition_to_catacombs: ZoneTransition = null


func _ready() -> void:
	if environment_controller != null:
		var base_density: float = environment_controller.default_fog_density
		environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier() * 1.25)
	if jaguar_predator != null:
		jaguar_predator.refresh_nocturnal_activity()
