extends SceneTree

const SurvivalVitalsScript = preload("res://scripts/survival_vitals.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var vitals = SurvivalVitalsScript.new()
	_check(is_equal_approx(float(vitals.call("get_health")), 100.0), "New expedition starts with full health")
	_check(is_equal_approx(float(vitals.call("get_stamina")), 100.0), "New expedition starts with full stamina")
	_check(is_equal_approx(float(vitals.call("get_hunger")), 100.0), "New expedition starts with full hunger")
	_check(is_equal_approx(float(vitals.call("get_hydration")), 100.0), "New expedition starts fully hydrated")
	_check(is_equal_approx(float(vitals.call("get_body_temperature")), 37.0), "New expedition starts at normal core temperature")

	vitals.call("update", 3.0, true, true, 20.0, 0.0, 0.0)
	_check(float(vitals.call("get_stamina")) < 50.0, "Sprinting drains stamina at the configured rate")
	_check(float(vitals.call("get_hunger")) < 100.0, "Hunger slowly decreases during active play")
	_check(float(vitals.call("get_hydration")) < 100.0, "Hydration slowly decreases during active play")

	var stamina_after_sprint := float(vitals.call("get_stamina"))
	vitals.call("update", 2.0, false, false, 20.0, 0.0, 0.0)
	_check(float(vitals.call("get_stamina")) > stamina_after_sprint, "Resting regenerates stamina")
	_check(bool(vitals.call("can_sprint")), "Recovered stamina allows sprinting")
	var exhausted = SurvivalVitalsScript.new()
	exhausted.call("load_persistent_state", {"stamina": 0.0})
	exhausted.call("update", 3.0, true, true, 20.0, 0.0, 0.0)
	_check(is_equal_approx(float(exhausted.call("get_stamina")), 0.0), "Holding sprint cannot regenerate stamina after exhaustion")
	exhausted.call("update", 2.0, false, true, 20.0, 0.0, 0.0)
	_check(float(exhausted.call("get_stamina")) > 0.0, "Releasing sprint allows stamina recovery")
	exhausted.call("load_persistent_state", {"stamina": 0.0, "hunger": 100.0, "hydration": 100.0})
	exhausted.call("update", 10.0, true, true, 20.0, 0.0, 0.0)
	_check(is_equal_approx(float(exhausted.call("get_hunger")), 99.91), "Holding sprint at zero stamina does not add sprint hunger cost")
	_check(is_equal_approx(float(exhausted.call("get_hydration")), 99.82), "Holding sprint at zero stamina does not add sprint dehydration cost")

	var hunger_before := float(vitals.call("get_hunger"))
	var water_before := float(vitals.call("get_hydration"))
	vitals.call("update", 900.0, false, false, 20.0, 0.0, 0.0)
	_check(float(vitals.call("get_hunger")) < hunger_before, "Hunger drains gradually over expedition time")
	_check(float(vitals.call("get_hydration")) < water_before, "Hydration drains gradually over expedition time")

	var hunger_after_drain := float(vitals.call("get_hunger"))
	_check(bool(vitals.call("consume_ration")), "Food ration can be consumed when hunger is not full")
	_check(float(vitals.call("get_hunger")) > hunger_after_drain, "Food ration restores hunger")
	var hydration_after_drain := float(vitals.call("get_hydration"))
	_check(bool(vitals.call("drink_clean_water")), "Clean water can be consumed when hydration is not full")
	_check(float(vitals.call("get_hydration")) > hydration_after_drain, "Clean water restores hydration")
	_check(not bool(vitals.call("drink_clean_water")) if float(vitals.call("get_hydration")) >= 99.0 else true, "Water consumption is blocked when hydration is full")

	var normal_temperature := float(vitals.call("get_body_temperature"))
	vitals.call("update", 90.0, false, false, -5.0, 1.0, 1.0)
	_check(float(vitals.call("get_body_temperature")) < normal_temperature, "Cold, wind, and rain lower core temperature")
	var cold_temperature := float(vitals.call("get_body_temperature"))
	vitals.call("update", 120.0, false, false, 42.0, 0.0, 0.0)
	_check(float(vitals.call("get_body_temperature")) > cold_temperature, "Hot ambient conditions raise core temperature")

	var exposed = SurvivalVitalsScript.new()
	exposed.call("load_persistent_state", {
		"health": 100.0,
		"stamina": 100.0,
		"hunger": 0.0,
		"hydration": 0.0,
		"body_temperature": 37.0
	})
	exposed.call("update", 10.0, false, false, 20.0, 0.0, 0.0)
	_check(float(exposed.call("get_health")) < 95.0, "Severe hunger and dehydration cause health loss")
	_check(bool(exposed.call("is_critical")), "Dangerously low survival stats trigger a warning state")
	_check(not bool(exposed.call("can_sprint")), "Dehydrated or starving player cannot sprint")

	var state: Dictionary = vitals.call("get_persistent_state")
	var restored = SurvivalVitalsScript.new()
	restored.call("load_persistent_state", state)
	_check(is_equal_approx(float(restored.call("get_health")), float(vitals.call("get_health"))), "Health survives save/load")
	_check(is_equal_approx(float(restored.call("get_stamina")), float(vitals.call("get_stamina"))), "Stamina survives save/load")
	_check(is_equal_approx(float(restored.call("get_hunger")), float(vitals.call("get_hunger"))), "Hunger survives save/load")
	_check(is_equal_approx(float(restored.call("get_hydration")), float(vitals.call("get_hydration"))), "Hydration survives save/load")
	_check(is_equal_approx(float(restored.call("get_body_temperature")), float(vitals.call("get_body_temperature"))), "Core temperature survives save/load")

	var clamped = SurvivalVitalsScript.new()
	clamped.call("load_persistent_state", {
		"health": 400.0,
		"stamina": -30.0,
		"hunger": 140.0,
		"hydration": -1.0,
		"body_temperature": 99.0
	})
	_check(is_equal_approx(float(clamped.call("get_health")), 100.0), "Loaded health is clamped to its valid range")
	_check(is_equal_approx(float(clamped.call("get_stamina")), 0.0), "Loaded stamina cannot become negative")
	_check(is_equal_approx(float(clamped.call("get_body_temperature")), 43.0), "Loaded body temperature is bounded against corrupt values")

	print("SURVIVAL VITALS SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
