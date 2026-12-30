extends Node3D

const MAX_SERVINGS := 3
const REGROW_SECONDS := 24.0

var food_id := ""
var food_kind := "grass"
var remaining_servings := MAX_SERVINGS
var _herd_controller: Node
var _visual_root: Node3D
var _regrow_timer := 0.0


func configure(id: String, kind: String, herd_controller: Node) -> void:
	food_id = id
	food_kind = "alpine_moss" if kind == "alpine_moss" else "grass"
	_herd_controller = herd_controller


func _ready() -> void:
	name = "FoodPatch_%s" % food_id.replace(":", "_")
	_build_visuals()
	if is_instance_valid(_herd_controller) and _herd_controller.has_method("register_food_source"):
		_herd_controller.call("register_food_source", self)


func _exit_tree() -> void:
	if is_instance_valid(_herd_controller) and _herd_controller.has_method("unregister_food_source"):
		_herd_controller.call("unregister_food_source", self)


func can_feed(species_id: String) -> bool:
	if food_kind == "alpine_moss":
		return species_id == "ridgehorn"
	return species_id == "mossback"


func is_available() -> bool:
	return remaining_servings > 0


func get_remaining_servings() -> int:
	return remaining_servings


func consume_for(species_id: String) -> bool:
	if not can_feed(species_id) or not is_available():
		return false

	remaining_servings -= 1
	if remaining_servings <= 0:
		_regrow_timer = REGROW_SECONDS
		if is_instance_valid(_visual_root):
			_visual_root.visible = false
	return true


func _process(delta: float) -> void:
	if _regrow_timer <= 0.0:
		return
	_regrow_timer = maxf(_regrow_timer - delta, 0.0)
	if _regrow_timer <= 0.0:
		remaining_servings = MAX_SERVINGS
		if is_instance_valid(_visual_root):
			_visual_root.visible = true


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "GeneratedEdibleGrowth"
	add_child(_visual_root)

	var base_material := StandardMaterial3D.new()
	var leaf_material := StandardMaterial3D.new()
	if food_kind == "alpine_moss":
		base_material.albedo_color = Color(0.20, 0.34, 0.22)
		leaf_material.albedo_color = Color(0.43, 0.58, 0.34)
	else:
		base_material.albedo_color = Color(0.23, 0.31, 0.17)
		leaf_material.albedo_color = Color(0.31, 0.48, 0.19)
	base_material.roughness = 1.0
	leaf_material.roughness = 0.96

	var base_mesh := SphereMesh.new()
	base_mesh.radius = 0.34
	base_mesh.height = 0.18
	base_mesh.radial_segments = 8
	base_mesh.rings = 4
	var base := MeshInstance3D.new()
	base.mesh = base_mesh
	base.material_override = base_material
	base.position.y = 0.08
	base.scale = Vector3(1.25, 0.48, 1.0)
	_visual_root.add_child(base)

	if food_kind == "alpine_moss":
		for index in range(5):
			var moss_mesh := SphereMesh.new()
			moss_mesh.radius = 0.18
			moss_mesh.height = 0.12
			moss_mesh.radial_segments = 7
			moss_mesh.rings = 4
			var moss := MeshInstance3D.new()
			moss.mesh = moss_mesh
			moss.material_override = leaf_material
			var angle := TAU * float(index) / 5.0
			moss.position = Vector3(cos(angle) * 0.22, 0.12, sin(angle) * 0.18)
			moss.scale = Vector3(1.0, 0.48, 0.82)
			_visual_root.add_child(moss)
	else:
		for index in range(7):
			var blade_mesh := CylinderMesh.new()
			blade_mesh.top_radius = 0.008
			blade_mesh.bottom_radius = 0.035
			blade_mesh.height = 0.42 + float(index % 3) * 0.07
			blade_mesh.radial_segments = 5
			var blade := MeshInstance3D.new()
			blade.mesh = blade_mesh
			blade.material_override = leaf_material
			var angle := TAU * float(index) / 7.0
			blade.position = Vector3(cos(angle) * 0.12, blade_mesh.height * 0.5, sin(angle) * 0.12)
			blade.rotation = Vector3(0.12, angle, cos(angle) * 0.22)
			_visual_root.add_child(blade)
