extends RefCounted

const MAX_STAT := 100.0
const STARTING_BODY_TEMPERATURE := 37.0

var _health := MAX_STAT
var _stamina := MAX_STAT
var _hunger := MAX_STAT
var _hydration := MAX_STAT
var _body_temperature := STARTING_BODY_TEMPERATURE
var _clothing_insulation := 0.0
var _is_sheltered := false


func update(
	delta: float,
	is_sprinting: bool,
	is_moving: bool,
	ambient_temperature: float,
	rain_strength: float,
	wind_strength: float,
	clothing_insulation: float = 0.0,
	is_sheltered: bool = false
) -> void:
	var step := maxf(delta, 0.0)
	if step <= 0.0:
		return

	_clothing_insulation = clampf(clothing_insulation, 0.0, 0.8)
	_is_sheltered = is_sheltered

	if is_sprinting and is_moving:
		_stamina = maxf(_stamina - 17.0 * step, 0.0)
	elif is_moving:
		_stamina = minf(_stamina + 6.0 * step, MAX_STAT)
	else:
		_stamina = minf(_stamina + 13.0 * step, MAX_STAT)

	var actual_sprint_exertion := is_sprinting and is_moving and _stamina > 0.0
	var hot_environment := maxf(ambient_temperature - 28.0, 0.0)
	var hunger_drain := 0.009 + (0.003 if actual_sprint_exertion else 0.0)
	var hydration_drain := 0.018 + hot_environment * 0.0008
	if actual_sprint_exertion:
		hydration_drain += 0.008
	_hunger = maxf(_hunger - hunger_drain * step, 0.0)
	_hydration = maxf(_hydration - hydration_drain * step, 0.0)

	var thermal_offset := clampf((ambient_temperature - 20.0) * 0.12, -3.8, 2.6)
	var thermal_target := STARTING_BODY_TEMPERATURE + thermal_offset
	if ambient_temperature < 18.0:
		var wind_exposure := clampf(wind_strength, 0.0, 1.0) * (1.0 - _clothing_insulation * 0.85)
		var rain_exposure := clampf(rain_strength, 0.0, 1.0) * (1.0 - _clothing_insulation * 0.90)
		thermal_target -= wind_exposure * 1.2
		thermal_target -= rain_exposure * 0.8
		thermal_target += _clothing_insulation * 2.0
	elif ambient_temperature > 30.0:
		thermal_target += clampf(rain_strength, 0.0, 1.0) * 0.25
	if _is_sheltered:
		thermal_target = lerpf(thermal_target, STARTING_BODY_TEMPERATURE, 0.55)
	_body_temperature = move_toward(_body_temperature, thermal_target, 0.018 * step)

	var health_loss := 0.0
	if _hunger <= 0.0:
		health_loss += 0.16
	if _hydration <= 0.0:
		health_loss += 0.36
	if _body_temperature < 35.5:
		health_loss += (35.5 - _body_temperature) * 0.16
	elif _body_temperature > 38.5:
		health_loss += (_body_temperature - 38.5) * 0.16

	if health_loss > 0.0:
		_health = maxf(_health - health_loss * step, 0.0)
	elif _hunger > 55.0 and _hydration > 55.0 and _body_temperature >= 36.0 and _body_temperature <= 38.0:
		_health = minf(_health + 0.045 * step, MAX_STAT)


func consume_ration() -> bool:
	if _hunger >= 99.0:
		return false
	_hunger = minf(_hunger + 42.0, MAX_STAT)
	return true


func consume_orchard_fruit() -> bool:
	if _hunger >= 99.0:
		return false
	_hunger = minf(_hunger + 34.0, MAX_STAT)
	return true


func consume_foraged_food() -> bool:
	if _hunger >= 99.0:
		return false
	_hunger = minf(_hunger + 28.0, MAX_STAT)
	return true


func consume_farm_food() -> bool:
	if _hunger >= 99.0:
		return false
	_hunger = minf(_hunger + 40.0, MAX_STAT)
	return true


func consume_crop_food(nutrition: float) -> bool:
	if _hunger >= 99.0:
		return false
	_hunger = minf(_hunger + clampf(nutrition, 1.0, 80.0), MAX_STAT)
	return true


func consume_cooked_fish() -> bool:
	if _hunger >= 99.0:
		return false
	_hunger = minf(_hunger + 52.0, MAX_STAT)
	return true


func drink_clean_water() -> bool:
	if _hydration >= 99.0:
		return false
	_hydration = minf(_hydration + 46.0, MAX_STAT)
	if _body_temperature > 38.0:
		_body_temperature = maxf(_body_temperature - 0.35, STARTING_BODY_TEMPERATURE)
	return true


func take_damage(amount: float) -> void:
	_health = clampf(_health - maxf(amount, 0.0), 0.0, MAX_STAT)


func restore_health(amount: float) -> void:
	_health = clampf(_health + maxf(amount, 0.0), 0.0, MAX_STAT)


func can_sprint() -> bool:
	return _stamina > 1.0 and _health > 0.0 and _hunger > 0.0 and _hydration > 0.0


func get_movement_multiplier() -> float:
	var multiplier := 1.0
	if _health < 20.0:
		multiplier *= 0.78
	if _hunger < 15.0:
		multiplier *= 0.88
	if _hydration < 15.0:
		multiplier *= 0.82
	return clampf(multiplier, 0.55, 1.0)


func is_critical() -> bool:
	return _health <= 20.0 or _hunger <= 10.0 or _hydration <= 10.0 or _body_temperature < 35.5 or _body_temperature > 38.5


func get_health() -> float:
	return _health


func get_stamina() -> float:
	return _stamina


func get_hunger() -> float:
	return _hunger


func get_hydration() -> float:
	return _hydration


func get_body_temperature() -> float:
	return _body_temperature


func get_status_text() -> String:
	var status := "VITALS  /  HP %d  |  STAM %d  |  FOOD %d  |  WATER %d  |  CORE %.1f°C" % [
		roundi(_health),
		roundi(_stamina),
		roundi(_hunger),
		roundi(_hydration),
		_body_temperature
	]
	if _clothing_insulation > 0.01:
		status += "  /  TRAIL CLOAK"
	if _is_sheltered:
		status += "  /  SHELTERED"
	if is_critical():
		status += "  /  WARNING"
	return status


func get_persistent_state() -> Dictionary:
	return {
		"health": _health,
		"stamina": _stamina,
		"hunger": _hunger,
		"hydration": _hydration,
		"body_temperature": _body_temperature
	}


func load_persistent_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	_health = clampf(float(state.get("health", MAX_STAT)), 0.0, MAX_STAT)
	_stamina = clampf(float(state.get("stamina", MAX_STAT)), 0.0, MAX_STAT)
	_hunger = clampf(float(state.get("hunger", MAX_STAT)), 0.0, MAX_STAT)
	_hydration = clampf(float(state.get("hydration", MAX_STAT)), 0.0, MAX_STAT)
	_body_temperature = clampf(float(state.get("body_temperature", STARTING_BODY_TEMPERATURE)), 30.0, 43.0)
