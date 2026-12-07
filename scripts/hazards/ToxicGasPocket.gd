class_name ToxicGasPocket
extends Area3D

## Bolsão de mofo negro e gás sulfuroso (Camada 1): consome filtro da máscara ou dispara tosse sonora.

signal filter_consumed(pocket: ToxicGasPocket, remaining_charge: float)
signal gas_cough_triggered(pocket: ToxicGasPocket, player: Player)

@export var filter_drain_per_sec: float = 15.0
@export var cough_delay_sec: float = 1.0
@export var cough_noise_radius: float = 20.0

var _occupant: Player = null
var _exposure_timer: float = 0.0


func _ready() -> void:
	monitoring = true
	monitorable = false
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	process_exposure(delta)


func set_occupant(player: Player, inside: bool) -> void:
	if inside:
		_occupant = player
		_exposure_timer = 0.0
	elif _occupant == player:
		_occupant = null
		_exposure_timer = 0.0


func process_exposure(delta: float) -> void:
	if _occupant == null:
		return

	if _occupant.has_active_gas_protection():
		var still_protected: bool = _occupant.consume_mask_filter(delta, filter_drain_per_sec)
		filter_consumed.emit(self, _occupant.mask_filter_charge)
		if still_protected:
			_exposure_timer = 0.0
			return

	_exposure_timer += delta
	if _exposure_timer >= cough_delay_sec:
		_exposure_timer = 0.0
		_occupant.set_status(&"coughing", true)
		_occupant.set_status(&"intoxicated", true)
		EventBus.noise_emitted.emit(_occupant.global_position, cough_noise_radius, 0.95, &"cough")
		gas_cough_triggered.emit(self, _occupant)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		set_occupant(body as Player, true)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		set_occupant(body as Player, false)
