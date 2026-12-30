extends CharacterBody3D

@export var walk_speed: float = 6.2
@export var sprint_speed: float = 9.4
@export var ground_acceleration: float = 24.0
@export var air_acceleration: float = 8.0
@export var jump_velocity: float = 6.7
@export var mouse_sensitivity: float = 0.0025

var _camera_pivot: Node3D
var _camera: Camera3D
var _is_first_person := false
var _visual_root: Node3D
var _hud: Node
var _mobile_move_vector := Vector2.ZERO
var _mobile_sprinting := false
var _jump_buffer := 0.0
var _interactable_scan_timer := 0.0
var _nearest_interactable: Node3D

func _ready() -> void:
	floor_snap_length = 0.38
	floor_max_angle = deg_to_rad(48.0)
	_build_collision()
	_build_character_visual()
	_build_camera()

func set_hud(hud: Node) -> void:
	_hud = hud

func set_mobile_movement(value: Vector2) -> void:
	_mobile_move_vector = value.limit_length(1.0)

func set_mobile_sprinting(value: bool) -> void:
	_mobile_sprinting = value

func toggle_camera_mode() -> void:
	_is_first_person = not _is_first_person
	_visual_root.visible = not _is_first_person
	if _is_first_person:
		_camera.position = Vector3(0.0, 0.12, 0.02)
		_camera.fov = 82.0
		if is_instance_valid(_hud):
			_hud.call("show_message", "FIRST-PERSON VIEW")
	else:
		_camera.position = Vector3(0.0, 2.45, 6.7)
		_camera.fov = 72.0
		if is_instance_valid(_hud):
			_hud.call("show_message", "THIRD-PERSON VIEW")

func request_jump() -> void:
	_jump_buffer = 0.18

func try_interact() -> void:
	if not is_instance_valid(_nearest_interactable):
		_scan_for_interactable()
	if is_instance_valid(_nearest_interactable):
		if global_position.distance_to(_nearest_interactable.global_position) <= 4.6:
			if _nearest_interactable.has_method("interact"):
				_nearest_interactable.interact(self)
				_update_prompt()

func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.9
	collision.shape = capsule
	collision.position.y = 0.95
	add_child(collision)

func _build_character_visual() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "CodeGeneratedExplorer"
	add_child(_visual_root)

	var suit_material := StandardMaterial3D.new()
	suit_material.albedo_color = Color(0.075, 0.16, 0.20)
	suit_material.metallic = 0.24
	suit_material.roughness = 0.58

	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.78, 0.37, 0.14)
	trim_material.metallic = 0.42
	trim_material.roughness = 0.42

	var skin_material := StandardMaterial3D.new()
	skin_material.albedo_color = Color(0.62, 0.42, 0.30)
	skin_material.roughness = 0.78

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 1.25
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = suit_material
	body.position.y = 1.12
	_visual_root.add_child(body)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.material_override = skin_material
	head.position.y = 1.91
	_visual_root.add_child(head)

	var backpack_mesh := BoxMesh.new()
	backpack_mesh.size = Vector3(0.48, 0.62, 0.25)
	var backpack := MeshInstance3D.new()
	backpack.mesh = backpack_mesh
	backpack.material_override = trim_material
	backpack.position = Vector3(0.0, 1.2, 0.34)
	_visual_root.add_child(backpack)

	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.115
	arm_mesh.height = 0.82
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		arm.mesh = arm_mesh
		arm.material_override = suit_material
		arm.position = Vector3(side * 0.43, 1.18, 0.0)
		arm.rotation.z = side * deg_to_rad(-8.0)
		_visual_root.add_child(arm)

	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.145
	leg_mesh.height = 0.82
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		leg.mesh = leg_mesh
		leg.material_override = suit_material
		leg.position = Vector3(side * 0.18, 0.48, 0.0)
		_visual_root.add_child(leg)

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position = Vector3(0.0, 1.52, 0.0)
	_camera_pivot.rotation.x = deg_to_rad(-17.0)
	add_child(_camera_pivot)

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.position = Vector3(0.0, 2.45, 6.7)
	_camera.fov = 72.0
	_camera.near = 0.08
	_camera.far = 260.0
	_camera_pivot.add_child(_camera)
	_camera.current = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative * mouse_sensitivity)
	elif event is InputEventScreenDrag:
		var screen_width := get_viewport_rect().size.x
		if event.position.x > screen_width * 0.42:
			_rotate_camera(event.relative * 0.0042)

func _rotate_camera(motion: Vector2) -> void:
	_camera_pivot.rotation.y -= motion.x
	_camera_pivot.rotation.x = clampf(
		_camera_pivot.rotation.x - motion.y,
		deg_to_rad(-62.0),
		deg_to_rad(22.0)
	)

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_camera"):
		toggle_camera_mode()
	_interactable_scan_timer -= delta
	if _interactable_scan_timer <= 0.0:
		_interactable_scan_timer = 0.16
		_scan_for_interactable()

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _mobile_move_vector.length() > 0.08:
		input_vector = _mobile_move_vector

	if Input.is_action_just_pressed("jump"):
		request_jump()
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)

	var camera_right := _camera_pivot.global_basis.x
	var camera_back := _camera_pivot.global_basis.z
	camera_right.y = 0.0
	camera_back.y = 0.0
	camera_right = camera_right.normalized()
	camera_back = camera_back.normalized()
	var direction := (camera_right * input_vector.x + camera_back * input_vector.y).normalized()

	var sprinting := Input.is_action_pressed("sprint") or _mobile_sprinting
	var target_speed := sprint_speed if sprinting else walk_speed
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	horizontal_velocity = horizontal_velocity.move_toward(direction * target_speed, acceleration * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if _jump_buffer > 0.0 and is_on_floor():
		velocity.y = jump_velocity
		_jump_buffer = 0.0

	move_and_slide()

	if direction.length() > 0.08:
		var target_rotation := atan2(direction.x, direction.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_rotation, delta * 11.0)

func _scan_for_interactable() -> void:
	_nearest_interactable = null
	var nearest_distance := 4.6
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			_nearest_interactable = candidate
	_update_prompt()

func _update_prompt() -> void:
	if not is_instance_valid(_hud):
		return
	var prompt := ""
	if is_instance_valid(_nearest_interactable):
		if _nearest_interactable.has_method("get_interaction_label"):
			prompt = "[E]  " + str(_nearest_interactable.get_interaction_label())
		else:
			prompt = "[E]  Interact"
	_hud.call("set_interaction_prompt", prompt)