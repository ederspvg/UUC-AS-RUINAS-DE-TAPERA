class_name PlayerSprintState
extends PlayerState

## Estado de corrida: consome estamina e gera ruído elevado até exaustão ou soltar o botão.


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

	if not Input.is_action_pressed(&"sprint") or not player.can_sprint():
		transition_to(&"Walk")
		return

	player.move_character(input_dir, player.sprint_speed, delta)
	player.consume_stamina(delta)
	player.tick_footstep_noise(delta, 0.30, 10.5, 0.85, &"footstep_sprint")

	if not player.can_sprint():
		transition_to(&"Walk")
