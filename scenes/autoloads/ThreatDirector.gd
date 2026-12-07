extends Node

## Diretor de Ameaças (ThreatDirector): FSM + Árvore de Decisão avaliando Zona, Turno, Pistas, Ruído e Luz.

signal spawn_profile_updated(zone_id: StringName, threat_ids: Array[StringName])
signal camera_flash_emitted(origin: Vector3, radius: float)

class DirectorState extends State:
	var director: Node = null

	func enter(msg: Dictionary = {}) -> void:
		super.enter(msg)
		director = actor

class CalmState extends DirectorState:
	func physics_update(_delta: float) -> void:
		if director != null and director.tension_score >= 0.30:
			transition_to(&"Suspicious")

class SuspiciousState extends DirectorState:
	func physics_update(_delta: float) -> void:
		if director == null:
			return
		if director.tension_score >= 0.70:
			transition_to(&"Alert")
		elif director.tension_score < 0.20:
			transition_to(&"Calm")

class AlertState extends DirectorState:
	func physics_update(_delta: float) -> void:
		if director == null:
			return
		if director.tension_score >= 0.90:
			transition_to(&"Hunting")
		elif director.tension_score < 0.55:
			transition_to(&"Suspicious")

class HuntingState extends DirectorState:
	func physics_update(_delta: float) -> void:
		if director == null:
			return
		if director.tension_score < 0.75:
			transition_to(&"Alert")

@export var tension_decay_per_sec: float = 0.08

var state_machine: StateMachine = null
var tension_score: float = 0.0
var recent_noise_level: float = 0.0
var recent_light_level: float = 0.0
var active_zone_id: StringName = &"Z01_CidadeSegura"


func _ready() -> void:
	_setup_fsm()
	if not EventBus.noise_emitted.is_connected(_on_noise_emitted):
		EventBus.noise_emitted.connect(_on_noise_emitted)
	if not EventBus.light_exposure_changed.is_connected(_on_light_exposure_changed):
		EventBus.light_exposure_changed.connect(_on_light_exposure_changed)


func _setup_fsm() -> void:
	state_machine = StateMachine.new()
	state_machine.name = &"DirectorFSM"
	state_machine.actor_node = self

	var calm: CalmState = CalmState.new()
	calm.name = &"Calm"
	var susp: SuspiciousState = SuspiciousState.new()
	susp.name = &"Suspicious"
	var alert: AlertState = AlertState.new()
	alert.name = &"Alert"
	var hunt: HuntingState = HuntingState.new()
	hunt.name = &"Hunting"

	state_machine.add_child(calm)
	state_machine.add_child(susp)
	state_machine.add_child(alert)
	state_machine.add_child(hunt)
	state_machine.initial_state = calm
	state_machine.state_changed.connect(_on_fsm_state_changed)
	add_child(state_machine)


func _physics_process(delta: float) -> void:
	if tension_score > 0.0:
		tension_score = maxf(0.0, tension_score - tension_decay_per_sec * delta)
	recent_noise_level = maxf(0.0, recent_noise_level - tension_decay_per_sec * 1.5 * delta)
	recent_light_level = maxf(0.0, recent_light_level - tension_decay_per_sec * 1.5 * delta)


func reset_director() -> void:
	tension_score = 0.0
	recent_noise_level = 0.0
	recent_light_level = 0.0
	active_zone_id = &"Z01_CidadeSegura"
	if state_machine != null:
		state_machine.transition_to(&"Calm", {"force": true})


func get_current_alert_state() -> StringName:
	if state_machine == null:
		return &"Calm"
	return state_machine.get_current_state_name()


func register_stimulus(noise_amount: float, light_amount: float) -> void:
	recent_noise_level = clampf(maxf(recent_noise_level, noise_amount), 0.0, 1.0)
	recent_light_level = clampf(maxf(recent_light_level, light_amount), 0.0, 1.0)
	tension_score = clampf(tension_score + noise_amount * 0.55 + light_amount * 0.40, 0.0, 1.0)
	if state_machine != null:
		state_machine._physics_process(0.0)


func emit_camera_flash(origin: Vector3, radius: float = 16.0) -> void:
	register_stimulus(0.45, 1.0)
	EventBus.light_exposure_changed.emit(origin, 1.0)
	EventBus.noise_emitted.emit(origin, radius, 0.85, &"camera_flash")
	camera_flash_emitted.emit(origin, radius)


func evaluate_spawn_profile(
	zone_id: StringName,
	period: TimeCycleManager.Period = TimeCycleManager.current_period,
	clue_count: int = SaveSystem.discovered_lore_ids.size(),
	noise_level: float = recent_noise_level,
	light_level: float = recent_light_level,
	is_z04_drained: bool = SaveSystem.has_flag(&"z04_galleries_drained")
) -> Array[StringName]:
	active_zone_id = zone_id
	var threats: Array[StringName] = []
	var is_night: bool = (period == TimeCycleManager.Period.NOITE or period == TimeCycleManager.Period.MADRUGADA)

	match zone_id:
		&"Z01_CidadeSegura":
			threats = []
		&"Z02_EstacaoFerroviaria":
			threats.append(&"vigia")
			if is_night or noise_level >= 0.65 or light_level >= 0.70:
				threats.append(&"cao_feral")
			if is_night and clue_count >= 4:
				threats.append(&"fantasma")
		&"Z03_CasasDeMaquinas":
			threats.append(&"ocupante_hostil")
			if is_night or noise_level >= 0.50:
				threats.append(&"vigia")
				threats.append(&"cao_feral")
		&"Z04_GaleriasFluviais":
			if not is_z04_drained:
				threats.append(&"jacare")
			elif is_night and noise_level >= 0.70:
				threats.append(&"ocupante_hostil")
		&"Z05_GaleriasSubterraneas":
			threats.append(&"ocupante_hostil")
			if is_night and clue_count >= 5:
				threats.append(&"fantasma")
		&"Z06_BunkerMataAtlantica":
			if is_night:
				threats.append(&"onca")
				if clue_count >= 3:
					threats.append(&"chupa_cabra")
				if clue_count >= 6 or (noise_level >= 0.80 and clue_count >= 4):
					threats.append(&"lobisomem_alfa")
			else:
				threats.append(&"vigia")
		&"Z07_CatacumbasSecretas":
			threats.append(&"fantasma")
		&"Z08_LaboratorioHidreletrica":
			threats.append(&"fantasma")
			threats.append(&"chupa_cabra")
			threats.append(&"lobisomem_alfa")
		_:
			threats = []

	spawn_profile_updated.emit(zone_id, threats)
	return threats


func create_threat_instance(threat_id: StringName) -> ThreatActorBase:
	match threat_id:
		&"vigia":
			return SecurityGuardNPC.new()
		&"ocupante_hostil":
			return HostileSquatterNPC.new()
		&"cao_feral":
			return FeralDogNPC.new()
		&"jacare":
			return GiantCaimanNPC.new()
		&"onca":
			return JaguarPredatorNPC.new()
		&"fantasma":
			return TelekineticGhostNPC.new()
		&"chupa_cabra":
			return ChupacabraNPC.new()
		&"lobisomem_alfa":
			return WerewolfAlphaNPC.new()
		_:
			return null


func _on_noise_emitted(_origin: Vector3, _radius: float, intensity: float, _source_tag: StringName) -> void:
	register_stimulus(intensity, 0.0)


func _on_light_exposure_changed(_origin: Vector3, intensity: float) -> void:
	register_stimulus(0.0, intensity * 0.5)


func _on_fsm_state_changed(_prev: StringName, _next_state: StringName) -> void:
	EventBus.threat_alert_changed.emit(tension_score, self)
