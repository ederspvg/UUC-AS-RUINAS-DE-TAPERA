class_name GuardRadioCallState
extends State

## Estado do Vigia: preenche barra de rádio para acionar a Guarda Florestal.


func enter(_msg: Dictionary = {}) -> void:
	if actor != null and actor.has_method("reset_radio_progress"):
		actor.call("reset_radio_progress")


func physics_update(delta: float) -> void:
	if actor == null or not actor.has_method("tick_radio_call"):
		return
	actor.call("tick_radio_call", delta)
