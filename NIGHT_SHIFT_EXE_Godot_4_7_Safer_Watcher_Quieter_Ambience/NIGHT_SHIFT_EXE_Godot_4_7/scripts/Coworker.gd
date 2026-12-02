extends AnimatableBody3D
## Morning staff: repeatable walking routes plus subtle desk-task motion.

@export var worker_name: String = "Morgan"
@export var role: String = "Systems Analyst"
@export var dialogue: PackedStringArray = PackedStringArray([
    "I didn't see anything unusual last night. The office looked normal when I got in.",
    "You should get some coffee. You look exhausted.",
    "Facilities checked the logs. There was no incident."
])
@export var shirt_color: Color = Color(0.18, 0.34, 0.48, 1.0)
@export var skin_color: Color = Color(0.74, 0.54, 0.39, 1.0)
@export var patrol_points: PackedVector3Array = PackedVector3Array()
@export_range(0.5, 3.5) var walk_speed: float = 1.25
@export_range(0.0, 5.0) var task_pause_min: float = 1.2
@export_range(0.0, 8.0) var task_pause_max: float = 3.0

var _active := false
var _elapsed := 0.0
var _walk_phase := 0.0
var _pause_timer := 0.0
var _route_index := 0
var _is_walking := false
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _head_node: Node3D
var _dialogue_index := 0
var _task_phase := 0.0

func _ready() -> void:
	add_to_group("coworkers")
	collision_layer = 2
	collision_mask = 0
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	_build_character()
	set_process(true)

func _build_character() -> void:
	var clothing := _mat(shirt_color)
	var dark_clothing := _mat(Color(0.10, 0.14, 0.19, 1.0))
	var skin := _mat(skin_color)
	var hair := _mat(Color(0.12, 0.095, 0.075, 1.0))
	var visual := Node3D.new()
	visual.name = "WorkPose"
	add_child(visual)
	_add_capsule(visual, "Torso", 0.30, 0.72, Vector3(0, 1.25, 0), clothing)
	_add_capsule(visual, "LowerBody", 0.25, 0.55, Vector3(0, 0.67, 0), dark_clothing)
	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.13, 0.58, 0.015)
	visual.add_child(_left_leg)
	_add_capsule(_left_leg, "Leg", 0.09, 0.58, Vector3(0, -0.27, 0), dark_clothing)
	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.13, 0.58, 0.015)
	visual.add_child(_right_leg)
	_add_capsule(_right_leg, "Leg", 0.09, 0.58, Vector3(0, -0.27, 0), dark_clothing)
	_head_node = Node3D.new()
	_head_node.position = Vector3(0, 1.83, -0.015)
	visual.add_child(_head_node)
	_add_sphere(_head_node, "Head", 0.20, Vector3.ZERO, skin)
	_add_sphere(_head_node, "Hair", 0.205, Vector3(0, 0.075, 0.015), hair)
	_add_box(visual, "DeskFacingBadge", Vector3(0.11, 0.16, 0.035), Vector3(0.12, 1.37, -0.275), _mat(Color(0.78, 0.82, 0.86, 1)))
	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.31, 1.40, -0.015)
	visual.add_child(_left_arm)
	_add_capsule(_left_arm, "Arm", 0.085, 0.58, Vector3(0, -0.23, -0.08), clothing)
	_add_sphere(_left_arm, "Hand", 0.09, Vector3(0, -0.48, -0.15), skin)
	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.31, 1.40, -0.015)
	visual.add_child(_right_arm)
	_add_capsule(_right_arm, "Arm", 0.085, 0.58, Vector3(0, -0.23, -0.08), clothing)
	_add_sphere(_right_arm, "Hand", 0.09, Vector3(0, -0.48, -0.15), skin)
	var name_tag := Label3D.new()
	name_tag.text = "%s  •  %s" % [worker_name.to_upper(), role.to_upper()]
	name_tag.position = Vector3(0, 2.18, 0)
	name_tag.font_size = 16
	name_tag.pixel_size = 0.0035
	name_tag.outline_size = 4
	name_tag.modulate = Color(0.87, 0.93, 0.98, 1)
	name_tag.outline_modulate = Color(0.03, 0.04, 0.05, 1)
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	visual.add_child(name_tag)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	return material

func _add_capsule(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)

func _add_sphere(parent: Node3D, node_name: String, radius: float, pos: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)

func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)

func set_day_shift_active(active: bool) -> void:
	_active = active
	visible = active
	collision_layer = 2 if active else 0
	if active:
		if patrol_points.size() < 2:
			patrol_points = PackedVector3Array([
				global_position + Vector3(-3.0, 0, -2.0),
				global_position + Vector3(3.0, 0, -2.0),
				global_position + Vector3(3.0, 0, 3.0),
				global_position + Vector3(-3.0, 0, 3.0)
			])
		_route_index = _find_nearest_route_point()
		_pause_timer = randf_range(0.1, 0.6)
		set_process(true)
	else:
		_is_walking = false

func _find_nearest_route_point() -> int:
	var best_index := 0
	var best_distance := INF
	for i in range(patrol_points.size()):
		var d := global_position.distance_squared_to(patrol_points[i])
		if d < best_distance:
			best_distance = d
			best_index = i
	return best_index

func get_interaction_prompt() -> String:
	return "RIGHT CLICK TO TALK TO %s" % worker_name.to_upper() if visible else ""

func interact(_actor: Node) -> void:
	if not visible or dialogue.is_empty():
		return
	var line := dialogue[_dialogue_index % dialogue.size()]
	_dialogue_index += 1
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud != null:
		hud.call("show_dialogue", worker_name, line)

func _process(delta: float) -> void:
	if not _active or not visible:
		return
	_elapsed += delta
	_is_walking = false
	if patrol_points.size() >= 2:
		if _pause_timer > 0.0:
			_pause_timer = maxf(0.0, _pause_timer - delta)
		else:
			var target := patrol_points[_route_index]
			var offset := target - global_position
			offset.y = 0.0
			var distance := offset.length()
			if distance <= 0.42:
				_route_index = (_route_index + 1) % patrol_points.size()
				_pause_timer = randf_range(task_pause_min, task_pause_max)
				_task_phase = randf_range(0.0, TAU)
			else:
				var direction := offset / distance
				global_position += direction * minf(walk_speed * delta, distance)
				rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 5.0))
				_is_walking = true
				_walk_phase += delta * 7.5
	if _is_walking:
		_left_arm.rotation.x = sin(_walk_phase + PI) * 0.34
		_right_arm.rotation.x = sin(_walk_phase) * 0.34
		_left_leg.rotation.x = sin(_walk_phase) * 0.30
		_right_leg.rotation.x = sin(_walk_phase + PI) * 0.30
	else:
		# Small typing/working gestures while stopped at a workstation.
		var typing := sin(_elapsed * 8.0 + _task_phase) * 0.11
		_left_arm.rotation.x = -0.22 + typing
		_right_arm.rotation.x = -0.22 - typing
		_left_arm.rotation.z = sin(_elapsed * 1.7) * 0.035
		_right_arm.rotation.z = -sin(_elapsed * 1.7) * 0.035
		_left_leg.rotation.x = 0.0
		_right_leg.rotation.x = 0.0
	_head_node.rotation.y = sin(_elapsed * 0.55) * 0.06
