extends Node

## Gerenciador do ciclo de turnos/tempo de Tapera: Dia, Entardecer, Noite e Madrugada.

enum Period {
	DIA = 0,
	ENTARDECER = 1,
	NOITE = 2,
	MADRUGADA = 3,
}

const PERIOD_NAMES: Array[String] = ["Dia", "Entardecer", "Noite", "Madrugada"]

@export var auto_advance_enabled: bool = false
@export var period_duration_sec: float = 300.0

var current_period: Period = Period.DIA
var day_count: int = 1
var elapsed_in_period_sec: float = 0.0


func _process(delta: float) -> void:
	if not auto_advance_enabled or period_duration_sec <= 0.0:
		return
	elapsed_in_period_sec += delta
	if elapsed_in_period_sec >= period_duration_sec:
		elapsed_in_period_sec -= period_duration_sec
		advance_period()


func advance_period() -> Period:
	var next_index: int = (int(current_period) + 1) % 4
	if next_index == 0:
		day_count += 1
	current_period = next_index as Period
	elapsed_in_period_sec = 0.0
	EventBus.time_period_changed.emit(int(current_period), day_count)
	return current_period


func set_period(new_period: Period, new_day: int = -1) -> void:
	current_period = new_period
	if new_day >= 1:
		day_count = new_day
	elapsed_in_period_sec = 0.0
	EventBus.time_period_changed.emit(int(current_period), day_count)


func reset_cycle() -> void:
	current_period = Period.DIA
	day_count = 1
	elapsed_in_period_sec = 0.0
	EventBus.time_period_changed.emit(int(current_period), day_count)


func is_night_or_late() -> bool:
	return current_period == Period.NOITE or current_period == Period.MADRUGADA


func get_period_name() -> String:
	return PERIOD_NAMES[int(current_period)]


func get_fog_density_multiplier() -> float:
	match current_period:
		Period.DIA:
			return 0.75
		Period.ENTARDECER:
			return 0.90
		Period.NOITE:
			return 1.15
		Period.MADRUGADA:
			return 1.30
		_:
			return 1.0


func get_atmosphere_color() -> Color:
	match current_period:
		Period.DIA:
			return Color(0.310, 0.420, 0.522, 1.0)
		Period.ENTARDECER:
			return Color(0.431, 0.333, 0.314, 1.0)
		Period.NOITE:
			return Color(0.231, 0.322, 0.420, 1.0)
		Period.MADRUGADA:
			return Color(0.141, 0.200, 0.267, 1.0)
		_:
			return Color(0.231, 0.322, 0.420, 1.0)


func serialize() -> Dictionary:
	return {
		"current_period": int(current_period),
		"day_count": day_count,
		"elapsed_in_period_sec": elapsed_in_period_sec,
	}


func deserialize(data: Dictionary) -> void:
	var period_idx: int = clampi(int(data.get("current_period", 0)), 0, 3)
	current_period = period_idx as Period
	day_count = maxi(1, int(data.get("day_count", 1)))
	elapsed_in_period_sec = maxf(0.0, float(data.get("elapsed_in_period_sec", 0.0)))
	EventBus.time_period_changed.emit(int(current_period), day_count)
