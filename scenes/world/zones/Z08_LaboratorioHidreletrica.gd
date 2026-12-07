class_name Z08LaboratorioHidreletrica
extends Node3D

## Laboratório Biológico sob a Hidrelétrica de Fachada (Z08): clímax do Projeto Serra Negra.

@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var cargo_elevator: HydroCargoElevator = null
@export var dossier_pickup: LorePickup3D = null
@export var daniel_tape_pickup: LorePickup3D = null
@export var metal_tag_pickup: LorePickup3D = null
@export var emf_reading_pickup: LorePickup3D = null
@export var extraction_point: ExtractionPoint = null
@export var transition_to_catacombs: ZoneTransition = null


func _ready() -> void:
	if environment_controller != null:
		var base_density: float = environment_controller.default_fog_density
		environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier())
