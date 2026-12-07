class_name ElectricalFusePanel
extends Interactable3D

## Quadro elétrico da subestação auxiliar (Z03): consome fusíveis e destrava comportas.

signal fuse_inserted(installed_count: int, required_count: int)
signal power_restored()

@export var required_fuses: int = 2
@export var fuse_item_id: StringName = &"industrial_fuse"
@export var target_gate_flag: StringName = &"z03_power_restored"
@export var unlocked_zone_flag: StringName = &"zone_unlocked_z04"
@export var floodgate_transition: ZoneTransition = null
@export var industrial_lights: Array[OmniLight3D] = []

var installed_fuses: int = 0
var is_powered: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"fuse_panel"
	if bool(SaveSystem.get_zone_state(&"Z03_CasasDeMaquinas", "power_restored", false)):
		installed_fuses = required_fuses
		_activate_power(false)
	else:
		_apply_light_state(false)
		_refresh_prompt()


func interact(actor: Node) -> bool:
	if is_powered:
		return false
	if not super.interact(actor):
		return false

	if actor is Player:
		var player: Player = actor as Player
		if player.inventory != null:
			return insert_fuse_from_inventory(player.inventory)
	return false


func insert_fuse_from_inventory(inventory: InventorySystem) -> bool:
	if is_powered or inventory == null:
		return false
	if not inventory.has_item(fuse_item_id, 1):
		return false
	if not inventory.remove_item(fuse_item_id, 1):
		return false
	return _register_installed_fuse()


func insert_fuse_direct() -> bool:
	if is_powered:
		return false
	return _register_installed_fuse()


func _register_installed_fuse() -> bool:
	installed_fuses += 1
	fuse_inserted.emit(installed_fuses, required_fuses)
	if installed_fuses >= required_fuses:
		_activate_power(true)
	else:
		_refresh_prompt()
	return true


func _activate_power(emit_events: bool) -> void:
	is_powered = true
	SaveSystem.set_zone_state(&"Z03_CasasDeMaquinas", "power_restored", true)
	if target_gate_flag != &"":
		SaveSystem.set_flag(target_gate_flag, true)
	if unlocked_zone_flag != &"":
		SaveSystem.set_flag(unlocked_zone_flag, true)

	_apply_light_state(true)
	_refresh_prompt()
	if emit_events:
		EventBus.noise_emitted.emit(global_position, 12.0, 0.75, &"generator_power_on")
		power_restored.emit()


func _apply_light_state(powered: bool) -> void:
	for light: OmniLight3D in industrial_lights:
		if light != null:
			light.visible = powered
			light.light_color = Color(0.890, 0.616, 0.231, 1.0)


func _refresh_prompt() -> void:
	if is_powered:
		prompt_text = "Subestação Energizada (Comportas Abertas)"
	else:
		prompt_text = "Inserir Fusível (%d/%d) [E]" % [installed_fuses, required_fuses]
