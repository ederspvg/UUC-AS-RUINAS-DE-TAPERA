class_name DrainageValve
extends Interactable3D

## Válvula mecânica das Galerias Fluviais (Z04) que drena o nível da água e libera passagem.

signal valve_activated(valve: DrainageValve)

@export var water_volume: FluvialWaterVolume = null
@export var drained_flag: StringName = &"z04_galleries_drained"
@export var unlocked_zone_flag: StringName = &"zone_unlocked_z05"

var is_activated: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"drainage_valve"
	if bool(SaveSystem.get_zone_state(&"Z04_GaleriasFluviais", "drained", false)):
		_set_activated(false)
	else:
		prompt_text = "Girar Válvula de Drenagem [E]"


func interact(actor: Node) -> bool:
	if is_activated:
		return false
	if not super.interact(actor):
		return false
	_set_activated(true)
	return true


func _set_activated(emit_events: bool) -> void:
	is_activated = true
	prompt_text = "Válvula Aberta (Setor Drenado)"
	if water_volume != null:
		water_volume.set_drained(true)
	SaveSystem.set_zone_state(&"Z04_GaleriasFluviais", "drained", true)
	if drained_flag != &"":
		SaveSystem.set_flag(drained_flag, true)
	if unlocked_zone_flag != &"":
		SaveSystem.set_flag(unlocked_zone_flag, true)
	if emit_events:
		EventBus.noise_emitted.emit(global_position, 11.0, 0.7, &"valve_drain")
		valve_activated.emit(self)
