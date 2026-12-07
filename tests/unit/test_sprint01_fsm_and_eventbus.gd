extends GutTest


class MockState extends State:
	var entered_count: int = 0
	var exited_count: int = 0
	var last_msg: Dictionary = {}

	func enter(msg: Dictionary = {}) -> void:
		entered_count += 1
		last_msg = msg

	func exit() -> void:
		exited_count += 1


func test_event_bus_autoload_and_signals_exist() -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	assert_not_null(bus, "Autoload EventBus deve estar ativo em /root/EventBus")

	var expected_signals: Array[String] = [
		"player_stamina_changed",
		"player_health_changed",
		"player_status_changed",
		"player_state_changed",
		"noise_emitted",
		"flashlight_toggled",
		"flashlight_battery_changed",
		"light_exposure_changed",
		"camera_mode_changed",
		"interaction_prompt_changed",
		"interact_requested",
	]
	for sig_name: String in expected_signals:
		assert_true(bus.has_signal(sig_name), "EventBus deve declarar o sinal: " + sig_name)


func test_state_machine_transitions_and_guards() -> void:
	var root_actor: Node3D = add_child_autofree(Node3D.new())
	var fsm: StateMachine = StateMachine.new()
	fsm.actor_node = root_actor

	var state_a: MockState = MockState.new()
	state_a.name = &"Alpha"
	var state_b: MockState = MockState.new()
	state_b.name = &"Beta"

	fsm.add_child(state_a)
	fsm.add_child(state_b)
	fsm.initial_state = state_a
	root_actor.add_child(fsm)

	assert_eq(fsm.get_current_state_name(), &"Alpha", "Estado inicial deve ser Alpha")
	assert_eq(state_a.entered_count, 1)
	assert_eq(state_a.actor, root_actor)

	watch_signals(fsm)
	var ok_transition: bool = fsm.transition_to(&"Beta", {"reason": "test"})
	assert_true(ok_transition)
	assert_eq(fsm.get_current_state_name(), &"Beta")
	assert_eq(state_a.exited_count, 1)
	assert_eq(state_b.entered_count, 1)
	assert_eq(state_b.last_msg.get("reason", ""), "test")
	assert_signal_emitted_with_parameters(fsm, "state_changed", [&"Alpha", &"Beta"])

	var invalid_transition: bool = fsm.transition_to(&"Inexistente")
	assert_false(invalid_transition, "Transição para estado inexistente deve retornar false")
	assert_eq(fsm.get_current_state_name(), &"Beta")
