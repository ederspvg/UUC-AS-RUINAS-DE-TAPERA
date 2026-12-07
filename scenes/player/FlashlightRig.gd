class_name FlashlightRig
extends Node3D

## Controlador da lanterna halógena do jogador com bateria e cone volumétrico falso.

@export var spot_light: SpotLight3D = null
@export var cone_mesh: MeshInstance3D = null
@export var max_battery: float = 100.0
@export var battery_drain_per_sec: float = 1.6
@export var base_energy: float = 3.2
@export var base_cone_alpha: float = 0.16
@export var low_battery_threshold: float = 15.0
@export var exposure_interval_sec: float = 0.25

var battery: float = 100.0
var is_on: bool = false

var _flicker_phase: float = 0.0
var _exposure_timer: float = 0.0


func _ready() -> void:
	battery = max_battery
	_apply_visual_state(1.0)
	EventBus.flashlight_battery_changed.emit(battery, max_battery)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"flashlight"):
		toggle()


func _physics_process(delta: float) -> void:
	if not is_on:
		return

	var prev_battery: float = battery
	battery = maxf(0.0, battery - battery_drain_per_sec * delta)
	if not is_equal_approx(prev_battery, battery):
		EventBus.flashlight_battery_changed.emit(battery, max_battery)

	if battery <= 0.0:
		set_enabled(false)
		return

	var energy_factor: float = 1.0
	if battery <= low_battery_threshold:
		_flicker_phase += delta * 24.0
		var ratio: float = clampf(battery / maxf(low_battery_threshold, 0.001), 0.15, 1.0)
		energy_factor = ratio * (0.72 + 0.28 * sin(_flicker_phase))

	_apply_visual_state(energy_factor)

	_exposure_timer += delta
	if _exposure_timer >= exposure_interval_sec:
		_exposure_timer = 0.0
		EventBus.light_exposure_changed.emit(global_position, energy_factor)


func toggle() -> bool:
	set_enabled(not is_on)
	return is_on


func set_enabled(enabled: bool) -> void:
	var target_state: bool = enabled and battery > 0.0
	if is_on == target_state:
		_apply_visual_state(1.0)
		return
	is_on = target_state
	_exposure_timer = 0.0
	_apply_visual_state(1.0)
	EventBus.flashlight_toggled.emit(is_on)


func recharge(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev_battery: float = battery
	battery = minf(max_battery, battery + amount)
	if not is_equal_approx(prev_battery, battery):
		EventBus.flashlight_battery_changed.emit(battery, max_battery)


func get_cone_alpha() -> float:
	if cone_mesh == null:
		return 0.0
	var mat: Material = cone_mesh.material_override
	if mat is ShaderMaterial:
		var shader_mat: ShaderMaterial = mat as ShaderMaterial
		var val: Variant = shader_mat.get_shader_parameter(&"alpha_strength")
		if val is float:
			return val as float
	return 0.0


func _apply_visual_state(energy_factor: float) -> void:
	if spot_light != null:
		spot_light.visible = is_on
		spot_light.light_energy = base_energy * energy_factor if is_on else 0.0

	if cone_mesh != null:
		cone_mesh.visible = is_on
		var mat: Material = cone_mesh.material_override
		if mat is ShaderMaterial:
			var shader_mat: ShaderMaterial = mat as ShaderMaterial
			shader_mat.set_shader_parameter(&"alpha_strength", base_cone_alpha * energy_factor if is_on else 0.0)
