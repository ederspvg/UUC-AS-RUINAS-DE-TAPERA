class_name ZoneTransition
extends Interactable3D

## Portal ou conector entre zonas (portão, escada, bueiro, túnel) com preservação de estado.

signal transition_executed(target_zone_id: StringName, target_spawn_id: StringName)
signal transition_blocked(reason: String)

@export var target_zone_id: StringName = &""
@export var target_scene_path: String = ""
@export var target_spawn_id: StringName = &"spawn_default"
@export var required_flag: StringName = &""
@export var auto_trigger_on_enter: bool = false
@export var change_scene_immediately: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"zone_transition"
	if auto_trigger_on_enter:
		monitoring = true
		if not body_entered.is_connected(_on_body_entered):
			body_entered.connect(_on_body_entered)


func interact(actor: Node) -> bool:
	if not super.interact(actor):
		return false
	return trigger_transition(actor)


func trigger_transition(actor: Node) -> bool:
	if required_flag != &"" and not SaveSystem.has_flag(required_flag):
		var msg: String = "Passagem bloqueada (requer pista/chave: %s)." % String(required_flag)
		transition_blocked.emit(msg)
		return false

	var player: Player = actor as Player if actor is Player else null
	if change_scene_immediately:
		var err: Error = ZoneRouter.transition_to_zone_scene(player, target_zone_id, target_spawn_id, target_scene_path)
		if err != OK:
			transition_blocked.emit("Cena destino indisponível (%s)." % String(target_zone_id))
			return false
	else:
		if not ZoneRouter.prepare_transition(player, target_zone_id, target_spawn_id):
			return false

	transition_executed.emit(target_zone_id, target_spawn_id)
	return true


func _on_body_entered(body: Node3D) -> void:
	if auto_trigger_on_enter and body is Player:
		trigger_transition(body)
