class_name PlayerIdleState
extends PlayerState

## Estado parado do jogador: desacelera suavemente e regenera estamina em taxa máxima.


func enter(msg: Dictionary = {}) -> void:
	super.enter(msg)
	if player != null:
		player.reset_footstep_timer()


func physics_update(delta: float) -> void:
	if player == null:
		return

	if Input.is_action_just_pressed(&"crouch"):
		transition_to(&"Crouch")
		return

	var input_dir: Vector2 = player.get_move_input_vector()
	if input_dir.length_squared() > 0.01:
		if Input.is_action_pressed(&"sprint") and player.can_sprint():
			transition_to(&"Sprint")
		else:
			transition_to(&"Walk")
		return

	player.move_character(Vector2.ZERO, 0.0, delta)
	player.regenerate_stamina(delta, player.stamina_regen_idle_per_sec)
