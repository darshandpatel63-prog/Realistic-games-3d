extends SceneTree


func _initialize() -> void:
	var script_path := "res://scripts/player_controller.gd"
	var source := FileAccess.get_file_as_string(script_path)
	if source.is_empty():
		push_error("PLAYER CONTROLLER SOURCE FILE IS EMPTY OR MISSING")
		quit(1)
		return
	var parsed_script := GDScript.new()
	parsed_script.resource_path = script_path
	parsed_script.source_code = source
	var parse_result := parsed_script.reload()
	if parse_result != OK:
		push_error("PLAYER CONTROLLER PARSE FAILED  /  " + error_string(parse_result))
		quit(1)
		return
	print("PLAYER CONTROLLER GDSCRIPT PARSE: PASS")
	quit(0)
