extends StaticBody3D

var _piece_type := "foundation"
var _built := false


func configure(piece_type: String, world_position: Vector3, rotation_step: int = 0) -> void:
	if piece_type not in ["foundation", "wall", "roof", "pillar"]:
		return
	_piece_type = piece_type
	position = world_position
	rotation.y = float(posmod(rotation_step, 4)) * PI * 0.5
	if not _built:
		_build_geometry()


func _ready() -> void:
	add_to_group("player_building")
	if not _built:
		_build_geometry()


func _build_geometry() -> void:
	_built = true
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.28, 0.19, 0.12)
	timber.roughness = 0.92
	var timber_trim := StandardMaterial3D.new()
	timber_trim.albedo_color = Color(0.43, 0.29, 0.16)
	timber_trim.roughness = 0.86
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.36, 0.39, 0.37)
	stone.roughness = 0.94
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.20, 0.28, 0.26)
	roof_material.roughness = 0.82

	match _piece_type:
		"foundation":
			_add_box("StoneFoundation", Vector3(1.94, 0.22, 1.94), Vector3(0.0, 0.11, 0.0), stone, true)
			_add_box("FoundationTimberEdge", Vector3(1.88, 0.08, 1.88), Vector3(0.0, 0.25, 0.0), timber_trim, false)
		"wall":
			_add_box("WallPanel", Vector3(1.92, 1.92, 0.16), Vector3(0.0, 1.0, 0.0), timber, true)
			_add_box("WallTopBeam", Vector3(2.0, 0.13, 0.24), Vector3(0.0, 1.92, 0.0), timber_trim, false)
			for side in [-1.0, 1.0]:
				_add_box("WallUpright", Vector3(0.13, 1.96, 0.22), Vector3(side * 0.89, 1.0, 0.0), timber_trim, false)
		"roof":
			_add_box("RoofPanel", Vector3(1.98, 0.16, 1.98), Vector3(0.0, 2.04, 0.0), roof_material, true)
			_add_box("RoofRidge", Vector3(2.02, 0.12, 0.18), Vector3(0.0, 2.15, 0.0), timber_trim, false)
		"pillar":
			_add_box("TimberSupport", Vector3(0.28, 2.0, 0.28), Vector3(0.0, 1.0, 0.0), timber_trim, true)
			_add_box("PillarFoot", Vector3(0.42, 0.12, 0.42), Vector3(0.0, 0.06, 0.0), stone, false)


func _add_box(part_name: String, part_size: Vector3, part_position: Vector3, material: Material, has_collision: bool) -> void:
	var mesh := BoxMesh.new()
	mesh.size = part_size
	var visual := MeshInstance3D.new()
	visual.name = part_name
	visual.mesh = mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual.position = part_position
	add_child(visual)
	if not has_collision:
		return
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = part_size
	collision.shape = shape
	collision.position = part_position
	add_child(collision)
