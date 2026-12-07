class_name RottenFloorTrap
extends Area3D

## Armadilha física de piso podre (Camada 1): aviso de rangido (0.8s) antes de ceder e causar sangramento.

signal creak_warning_started(trap: RottenFloorTrap, actor: Node)
signal floor_collapsed(trap: RottenFloorTrap, actor: Node)

@export var creak_delay_sec: float = 0.8
@export var fall_damage: float = 18.0
@export var creak_noise_radius: float = 9.0
@export var support_collider: CollisionShape3D = null
@export var floor_visual: Node3D = null
@export var audio_player: AudioStreamPlayer3D = null

var is_creaking: bool = false
var is_collapsed: bool = false
var _creak_timer: float = 0.0
var _occupant: Node = null


func _ready() -> void:
	monitoring = true
	monitorable = false
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	if not is_creaking or is_collapsed:
		return

	_creak_timer += delta
	if _creak_timer >= creak_delay_sec:
		collapse()


func step_on(actor: Node) -> void:
	if is_collapsed or is_creaking or actor == null:
		return
	_occupant = actor
	is_creaking = true
	_creak_timer = 0.0
	if audio_player != null:
		audio_player.play()
	creak_warning_started.emit(self, actor)
	EventBus.noise_emitted.emit(global_position, creak_noise_radius, 0.7, &"floor_creak")


func step_off(actor: Node) -> void:
	if actor != _occupant or is_collapsed:
		return
	is_creaking = false
	_creak_timer = 0.0
	_occupant = null


func collapse() -> void:
	if is_collapsed:
		return
	is_collapsed = true
	is_creaking = false

	if support_collider != null:
		support_collider.disabled = true
	if floor_visual != null:
		floor_visual.position.y -= 0.45
		floor_visual.rotation_degrees.x = 22.0

	if _occupant is Player:
		var player: Player = _occupant as Player
		player.apply_damage(fall_damage)
		player.set_status(&"bleeding", true)

	EventBus.noise_emitted.emit(global_position, creak_noise_radius * 1.4, 0.95, &"floor_collapse")
	floor_collapsed.emit(self, _occupant)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		step_on(body)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		step_off(body)
