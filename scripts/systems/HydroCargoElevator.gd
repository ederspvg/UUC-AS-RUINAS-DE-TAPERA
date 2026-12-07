class_name HydroCargoElevator
extends Interactable3D

## Elevador de carga da Hidrelétrica (Z08) que desce da sala de turbinas para o Bio-Lab subterrâneo.

signal elevator_descended(target_position: Vector3)

@export var biolab_arrival_point: Marker3D = null
@export var descent_flag: StringName = &"z08_biolab_reached"

var has_descended: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"cargo_elevator"
	prompt_text = "Acionar Elevador de Carga (-40m Subsolo) [E]"


func interact(actor: Node) -> bool:
	if not super.interact(actor):
		return false

	var dest: Vector3 = biolab_arrival_point.global_position if biolab_arrival_point != null else Vector3(0.0, -12.0, -24.0)
	if actor is Player:
		(actor as Player).global_position = dest

	has_descended = true
	SaveSystem.set_zone_state(&"Z08_LaboratorioHidreletrica", "biolab_reached", true)
	if descent_flag != &"":
		SaveSystem.set_flag(descent_flag, true)
	EventBus.noise_emitted.emit(global_position, 16.0, 0.8, &"cargo_elevator_clank")
	elevator_descended.emit(dest)
	return true
