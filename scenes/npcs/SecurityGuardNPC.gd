class_name SecurityGuardNPC
extends ThreatActorBase

## Vigia terceirizado com lanterna e chamada de rádio para acionar a Guarda Florestal.

signal radio_progress_changed(progress: float, duration: float)
signal forest_ranger_called(guard: SecurityGuardNPC, player: Player, fine_brl: int)

@export var radio_call_duration: float = 2.5
@export var fine_brl: int = 40
@export var ranger_release_zone: StringName = &"Z01_CidadeSegura"
@export var ranger_release_spawn: StringName = &"spawn_ranger_release"

var radio_progress: float = 0.0
var ranger_triggered_count: int = 0


func _ready() -> void:
	threat_id = &"vigia"
	patrol_speed = 2.1
	chase_speed = 3.6
	super._ready()


func _build_default_states(fsm: StateMachine) -> void:
	super._build_default_states(fsm)
	var radio_state: GuardRadioCallState = GuardRadioCallState.new()
	radio_state.name = &"RadioCall"
	fsm.add_child(radio_state)


func on_target_spotted_behavior(player: Player) -> void:
	target_player = player
	if state_machine != null and state_machine.has_state(&"RadioCall"):
		state_machine.transition_to(&"RadioCall")


func reset_radio_progress() -> void:
	radio_progress = 0.0
	radio_progress_changed.emit(radio_progress, radio_call_duration)


func tick_radio_call(delta: float) -> void:
	if target_player == null or not is_threat_active:
		if state_machine != null:
			state_machine.transition_to(&"Patrol")
		return

	var dist: float = global_position.distance_to(target_player.global_position)
	if not detect_player(target_player) and dist > 4.5:
		investigate_target = target_player.global_position
		target_player = null
		if state_machine != null:
			state_machine.transition_to(&"Investigate")
		return

	radio_progress += delta
	radio_progress_changed.emit(radio_progress, radio_call_duration)
	if radio_progress >= radio_call_duration:
		trigger_forest_ranger_penalty(target_player)
		radio_progress = 0.0
		if state_machine != null:
			state_machine.transition_to(&"Patrol")


func trigger_forest_ranger_penalty(player: Player) -> void:
	ranger_triggered_count += 1
	var applied_fine: int = mini(SaveSystem.currency_brl, fine_brl)
	SaveSystem.currency_brl = maxi(0, SaveSystem.currency_brl - fine_brl)
	SaveSystem.set_flag(&"fined_by_forest_ranger", true)
	TimeCycleManager.advance_period()
	EventBus.noise_emitted.emit(global_position, 14.0, 0.8, &"guard_radio_dispatch")
	if player != null:
		ZoneRouter.prepare_transition(player, ranger_release_zone, ranger_release_spawn)
	forest_ranger_called.emit(self, player, applied_fine)
