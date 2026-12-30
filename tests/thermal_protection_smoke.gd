extends SceneTree

const SurvivalVitalsScript = preload("res://scripts/survival_vitals.gd")
const WorldBuilderScript = preload("res://scripts/world_builder.gd")
const PlayerControllerScript = preload("res://scripts/player_controller.gd")

var _checks_passed := 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var exposed = SurvivalVitalsScript.new()
	var cloaked = SurvivalVitalsScript.new()
	var sheltered = SurvivalVitalsScript.new()
	for vitals in [exposed, cloaked, sheltered]:
		vitals.call("load_persistent_state", {"body_temperature": 37.0})
	exposed.call("update", 120.0, false, false, -5.0, 1.0, 1.0)
	cloaked.call("update", 120.0, false, false, -5.0, 1.0, 1.0, 0.35, false)
	sheltered.call("update", 120.0, false, false, -5.0, 1.0, 1.0, 0.35, true)
	var exposed_temperature := float(exposed.call("get_body_temperature"))
	var cloaked_temperature := float(cloaked.call("get_body_temperature"))
	var sheltered_temperature := float(sheltered.call("get_body_temperature"))
	_check(cloaked_temperature > exposed_temperature, "Trail Cloak reduces cold, wind, and rain heat loss")
	_check(sheltered_temperature > cloaked_temperature, "Wayfarer Shelter further protects core temperature")
	_check("TRAIL CLOAK" in str(cloaked.call("get_status_text")), "Survival HUD reports equipped thermal clothing")
	_check("SHELTERED" in str(sheltered.call("get_status_text")), "Survival HUD reports when shelter protection is active")

	var hot_exposed = SurvivalVitalsScript.new()
	var hot_sheltered = SurvivalVitalsScript.new()
	hot_exposed.call("update", 120.0, false, false, 42.0, 0.0, 0.0)
	hot_sheltered.call("update", 120.0, false, false, 42.0, 0.0, 0.0, 0.0, true)
	_check(
		float(hot_sheltered.call("get_body_temperature")) < float(hot_exposed.call("get_body_temperature")),
		"Roofed shelter moderates dangerous heat as well as cold exposure"
	)

	var world = WorldBuilderScript.new()
	root.add_child(world)
	world.set("world_seed", 44291)
	world.call("_configure_noise")
	world.call("_create_survival_shelter")
	var shelter_center: Vector3 = world.call("get_survival_shelter_center")
	_check(
		bool(world.call("is_position_sheltered", shelter_center + Vector3(0.0, 1.0, 0.0))),
		"Player position under the shelter roof receives protection"
	)
	_check(
		not bool(world.call("is_position_sheltered", shelter_center + Vector3(5.0, 1.0, 0.0))),
		"Positions outside the shelter footprint remain exposed"
	)

	var player = PlayerControllerScript.new()
	root.add_child(player)
	_check(int(player.call("get_thermal_gear_level")) == 1, "A new explorer starts with the Trail Cloak equipped")
	var saved_player: Dictionary = player.call("get_persistent_state")
	_check(int(saved_player.get("thermal_gear_level", 0)) == 1, "Thermal gear level is included in player saves")
	var restored_player = PlayerControllerScript.new()
	root.add_child(restored_player)
	restored_player.call("load_persistent_state", saved_player)
	_check(int(restored_player.call("get_thermal_gear_level")) == 1, "Trail Cloak equipment is restored from a save")
	restored_player.call("load_persistent_state", {"thermal_gear_level": 0})
	_check(int(restored_player.call("get_thermal_gear_level")) == 0, "A saved unequipped state is clamped and restored safely")

	print("THERMAL PROTECTION SMOKE TEST SOURCE: %d checks, %d failures." % [_checks_passed, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(description)
		push_error("FAIL: " + description)
