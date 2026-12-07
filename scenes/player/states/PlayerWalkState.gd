class_name PlayerWalkState
extends PlayerState

## Estado de caminhada padrão: move em velocidade moderada e regenera estamina lentamente.


func physics_update(delta: float) -> void:
	if player == null:
		return

	if Input.is_action_just_pressed(&"crouch"):
		transition_to(&"Crouch")
		return

	var input_dir: Vector2 = player.get_move_input_vector()
	if input_dir.length_squared() <= 0.01:
		transition_to(&"Idle")
		return

	if Input.is_action_pressed(&"sprint") and player.can_sprint():
		transition_to(&"Sprint")
		return

	player.move_character(input_dir, player.walk_speed, delta)
	player.regenerate_stamina(delta, player.stamina_regen_walk_per_sec)
	player.tick_footstep_noise(delta, 0.48, 4.5, 0.35, &"footstep_walk")
