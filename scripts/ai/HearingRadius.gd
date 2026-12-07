class_name HearingRadius
extends Node3D

## Sensor auditivo e de flash luminoso conectado ao EventBus para ameaças reais e sobrenaturais.

signal sound_heard(origin: Vector3, intensity: float, source_tag: StringName)
signal flash_detected(origin: Vector3, intensity: float)

@export var hearing_sensitivity: float = 1.0
@export var max_hearing_range: float = 28.0
@export var reacts_to_light_flash: bool = true

var has_stimulus: bool = false
var last_stimulus_origin: Vector3 = Vector3.ZERO
var last_stimulus_tag: StringName = &""


func _ready() -> void:
	if not EventBus.noise_emitted.is_connected(_on_noise_emitted):
		EventBus.noise_emitted.connect(_on_noise_emitted)
	if not EventBus.light_exposure_changed.is_connected(_on_light_exposure_changed):
		EventBus.light_exposure_changed.connect(_on_light_exposure_changed)


func clear_stimulus() -> void:
	has_stimulus = false
	last_stimulus_tag = &""


func evaluate_noise(origin: Vector3, noise_radius: float, intensity: float, source_tag: StringName) -> bool:
	var eff_range: float = minf(max_hearing_range, noise_radius * hearing_sensitivity)
	var dist: float = global_position.distance_to(origin)
	if dist > eff_range:
		return false

	has_stimulus = true
	last_stimulus_origin = origin
	last_stimulus_tag = source_tag
	sound_heard.emit(origin, intensity, source_tag)

	if source_tag == &"camera_flash" and reacts_to_light_flash:
		flash_detected.emit(origin, intensity)
	return true


func _on_noise_emitted(origin: Vector3, radius: float, intensity: float, source_tag: StringName) -> void:
	evaluate_noise(origin, radius, intensity, source_tag)


func _on_light_exposure_changed(origin: Vector3, intensity: float) -> void:
	if not reacts_to_light_flash:
		return
	var dist: float = global_position.distance_to(origin)
	if dist <= max_hearing_range * 0.75 and intensity >= 0.9:
		has_stimulus = true
		last_stimulus_origin = origin
		last_stimulus_tag = &"light_flash"
		flash_detected.emit(origin, intensity)
