class_name Z02EstacaoFerroviaria
extends Node3D

## Estação Ferroviária de Tapera (Z02): plataforma na neblina, passarela, relógio 03:14 e vagões lacrados.

@export var player: Player = null
@export var environment_controller: TaperaEnvironmentController = null
@export var manifesto_pickup: LorePickup3D = null
@export var bilhete_pickup: LorePickup3D = null
@export var transition_to_hub: ZoneTransition = null
@export var transition_to_machines: ZoneTransition = null
@export var clock_time_label: String = "03:14"
@export var sealed_wagon_codes: Array[String] = ["CARGA S-09", "PCH-TAPERA"]


func _ready() -> void:
	if environment_controller != null:
		var base_density: float = environment_controller.default_fog_density
		environment_controller.apply_alan_wake_mist(base_density * TimeCycleManager.get_fog_density_multiplier())
