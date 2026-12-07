class_name BunkerKeypadLock
extends Interactable3D

## Fechadura eletrônica/mecânica do Bunker Militar (Z06): aceita senha de 1986 da Ferrovia/Máquinas.

signal bunker_unlocked()
signal wrong_code_entered(code: String)

@export var accepted_codes: Array[String] = ["1986", "1969"]
@export var unlock_flag: StringName = &"z06_bunker_unlocked"
@export var unlocked_zone_flag: StringName = &"zone_unlocked_z07"
@export var auto_unlock_clue_flags: Array[StringName] = [&"clue_gate_code_z02", &"clue_ramal_alta_tensao_z03"]

var is_unlocked: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"bunker_keypad"
	if bool(SaveSystem.get_zone_state(&"Z06_BunkerMataAtlantica", "bunker_unlocked", false)):
		_set_unlocked(false)
	else:
		prompt_text = "Inserir Senha do Bunker [E]"


func interact(actor: Node) -> bool:
	if is_unlocked:
		return false
	if not super.interact(actor):
		return false

	# Se o jogador já possui uma das pistas de senha de Z02/Z03, aplica automaticamente ao interagir
	for clue_flag: StringName in auto_unlock_clue_flags:
		if SaveSystem.has_flag(clue_flag):
			_set_unlocked(true)
			return true
	return false


func submit_code(code: String) -> bool:
	if is_unlocked:
		return true
	if accepted_codes.has(code.strip_edges()):
		_set_unlocked(true)
		return true
	wrong_code_entered.emit(code)
	EventBus.noise_emitted.emit(global_position, 8.0, 0.5, &"keypad_error")
	return false


func _set_unlocked(emit_events: bool) -> void:
	is_unlocked = true
	prompt_text = "Bunker Destrancado"
	SaveSystem.set_zone_state(&"Z06_BunkerMataAtlantica", "bunker_unlocked", true)
	if unlock_flag != &"":
		SaveSystem.set_flag(unlock_flag, true)
	if unlocked_zone_flag != &"":
		SaveSystem.set_flag(unlocked_zone_flag, true)
	if emit_events:
		bunker_unlocked.emit()
