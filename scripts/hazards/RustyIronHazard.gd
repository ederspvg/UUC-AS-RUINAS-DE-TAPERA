class_name RustyIronHazard
extends Area3D

## Armadilha física de ferragens enferrujadas cortantes (Camada 1): aplica dano e sangramento.

signal hazard_triggered(hazard: RustyIronHazard, actor: Node)

@export var cut_damage: float = 10.0
@export var cooldown_sec: float = 1.5

var _cooldown_timer: float = 0.0


func _ready() -> void:
	monitoring = true
	monitorable = false
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)


func trigger_contact(actor: Node) -> bool:
	if _cooldown_timer > 0.0 or not (actor is Player):
		return false
	var player: Player = actor as Player
	player.apply_damage(cut_damage)
	player.set_status(&"bleeding", true)
	_cooldown_timer = cooldown_sec
	hazard_triggered.emit(self, player)
	return true


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		trigger_contact(body)
