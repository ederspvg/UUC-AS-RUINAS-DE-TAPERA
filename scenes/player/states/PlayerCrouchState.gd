class_name PlayerCrouchState
extends PlayerState

## Estado agachado: reduz perfil de colisão, altura de câmera e assinatura sonora.


func enter(msg: Dictionary = {}) -> void:
	super.enter(msg)
	if player != null:
		player.set_crouching(true)
		player.reset_footstep_timer()


func exit() -> void:
	if player != null:
		player.set_crouching(false)


func physics_update(delta: float) -> void:
	if player == null:
		return

	var input_dir: Vector2 = player.get_move_input_vector()
	if Input.is_action_just_pressed(&"crouch"):
		if input_dir.length_squared() > 0.01:
			transition_to(&"Walk")
		else:
			transition_to(&"Idle")
		return

	player.move_character(input_dir, player.crouch_speed, delta)
	player.regenerate_stamina(delta, player.stamina_regen_crouch_per_sec)
	if input_dir.length_squared() > 0.01:
		player.tick_footstep_noise(delta, 0.62, 1.8, 0.15, &"footstep_crouch")
