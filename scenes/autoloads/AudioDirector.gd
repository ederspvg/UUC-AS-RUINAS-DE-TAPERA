extends Node

## Gerenciador de áudio 3D espacializado via EventBus e música adaptativa por tensão.

signal sfx_3d_played(tag: StringName, origin: Vector3)
signal music_layer_changed(layer_id: StringName)

const AUDIO_BANK: Dictionary = {
	&"music_serra_mist": "res://assets/audio/music/music_serra_mist.ogg",
	&"music_tension_chase": "res://assets/audio/music/music_tension_chase.ogg",
	&"music_lab_hum": "res://assets/audio/music/music_lab_hum.ogg",
	&"sfx_footstep_wood": "res://assets/audio/sfx/sfx_footstep_wood.ogg",
	&"sfx_footstep_water": "res://assets/audio/sfx/sfx_footstep_water.ogg",
	&"sfx_footstep_gravel": "res://assets/audio/sfx/sfx_footstep_gravel.ogg",
	&"sfx_footstep_metal": "res://assets/audio/sfx/sfx_footstep_metal.ogg",
	&"sfx_cough": "res://assets/audio/sfx/sfx_cough.ogg",
	&"sfx_creak_floor": "res://assets/audio/sfx/sfx_creak_floor.ogg",
	&"sfx_camera_flash": "res://assets/audio/sfx/sfx_camera_flash.ogg",
	&"sfx_radio_static": "res://assets/audio/sfx/sfx_radio_static.ogg",
	&"sfx_monster_growl": "res://assets/audio/sfx/sfx_monster_growl.ogg",
	&"sfx_heartbeat": "res://assets/audio/sfx/sfx_heartbeat.ogg",
}

const NOISE_TAG_TO_SFX: Dictionary = {
	&"footstep_walk": &"sfx_footstep_wood",
	&"footstep_sprint": &"sfx_footstep_gravel",
	&"footstep_crouch": &"sfx_footstep_wood",
	&"footstep_metal": &"sfx_footstep_metal",
	&"footstep_water": &"sfx_footstep_water",
	&"cough": &"sfx_cough",
	&"floor_creak": &"sfx_creak_floor",
	&"floor_collapse": &"sfx_creak_floor",
	&"camera_flash": &"sfx_camera_flash",
	&"guard_radio_dispatch": &"sfx_radio_static",
	&"dog_bark": &"sfx_monster_growl",
}

const POOL_SIZE: int = 8

var _streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer3D] = []
var _pool_cursor: int = 0
var _music_player: AudioStreamPlayer = null
var active_music_layer: StringName = &"music_serra_mist"
var _last_zone_id: StringName = &"Z01_CidadeSegura"


func _ready() -> void:
	_preload_bank()
	_setup_players()
	if not EventBus.noise_emitted.is_connected(_on_noise_emitted):
		EventBus.noise_emitted.connect(_on_noise_emitted)
	if not EventBus.threat_alert_changed.is_connected(_on_threat_alert_changed):
		EventBus.threat_alert_changed.connect(_on_threat_alert_changed)
	if not EventBus.zone_transition_requested.is_connected(_on_zone_transition_requested):
		EventBus.zone_transition_requested.connect(_on_zone_transition_requested)


func _preload_bank() -> void:
	_streams.clear()
	for key_v: Variant in AUDIO_BANK.keys():
		var key: StringName = key_v as StringName
		var path: String = str(AUDIO_BANK[key])
		if ResourceLoader.exists(path):
			var stream: AudioStream = ResourceLoader.load(path) as AudioStream
			if stream != null:
				_streams[key] = stream


func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = &"AdaptiveMusicPlayer"
	add_child(_music_player)

	_sfx_pool.clear()
	for i: int in range(POOL_SIZE):
		var p3d: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p3d.name = StringName("SFX3D_%d" % i)
		add_child(p3d)
		_sfx_pool.append(p3d)


func get_loaded_audio_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for k: Variant in _streams.keys():
		ids.append(k as StringName)
	return ids


func has_audio_loaded(audio_id: StringName) -> bool:
	return _streams.has(audio_id)


func play_sfx_3d(sfx_id: StringName, origin: Vector3, max_dist: float = 20.0, volume_db: float = 0.0) -> bool:
	if not _streams.has(sfx_id) or _sfx_pool.is_empty():
		return false
	var player_3d: AudioStreamPlayer3D = _sfx_pool[_pool_cursor % _sfx_pool.size()]
	_pool_cursor += 1
	player_3d.global_position = origin
	player_3d.max_distance = maxf(6.0, max_dist)
	player_3d.volume_db = volume_db + _linear_to_db(SettingsManager.sfx_volume)
	player_3d.stream = _streams[sfx_id] as AudioStream
	if not DisplayServer.get_name().to_lower().contains("headless"):
		player_3d.play()
	sfx_3d_played.emit(sfx_id, origin)
	return true


func update_adaptive_music(tension_score: float, zone_id: StringName = _last_zone_id) -> StringName:
	_last_zone_id = zone_id
	var target_layer: StringName = &"music_serra_mist"
	if tension_score >= 0.70:
		target_layer = &"music_tension_chase"
	elif zone_id == &"Z07_CatacumbasSecretas" or zone_id == &"Z08_LaboratorioHidreletrica":
		target_layer = &"music_lab_hum"

	if target_layer != active_music_layer:
		active_music_layer = target_layer
		if _music_player != null and _streams.has(target_layer):
			_music_player.stream = _streams[target_layer] as AudioStream
			_music_player.volume_db = _linear_to_db(SettingsManager.music_volume)
			if not DisplayServer.get_name().to_lower().contains("headless"):
				_music_player.play()
		music_layer_changed.emit(target_layer)
	return active_music_layer


func _linear_to_db(linear: float) -> float:
	if linear <= 0.001:
		return -80.0
	return linear_to_db(linear)


func _on_noise_emitted(origin: Vector3, radius: float, intensity: float, source_tag: StringName) -> void:
	var sfx_id: StringName = NOISE_TAG_TO_SFX.get(source_tag, &"sfx_footstep_gravel") as StringName
	var db: float = lerpf(-12.0, 0.0, clampf(intensity, 0.0, 1.0))
	play_sfx_3d(sfx_id, origin, radius, db)


func _on_threat_alert_changed(level: float, _source: Node) -> void:
	update_adaptive_music(level, _last_zone_id)


func _on_zone_transition_requested(target_zone: String, _spawn_id: String) -> void:
	update_adaptive_music(ThreatDirector.tension_score, StringName(target_zone))
