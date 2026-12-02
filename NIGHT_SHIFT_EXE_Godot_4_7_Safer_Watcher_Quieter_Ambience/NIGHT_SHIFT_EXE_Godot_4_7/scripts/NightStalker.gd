extends Node3D
## The Watcher freezes while observed, advances while unseen, and waits behind the player.
## CCTV cameras retain the eyes-only silhouette via render layers.

@export var min_wait_seconds := 18.0
@export var max_wait_seconds := 34.0
@export var spawn_distance := 13.0
@export var unseen_move_speed := 3.6
@export var reveal_distance := 3.2
@export var despawn_distance := 1.55
@export var look_freeze_dot := 0.38
@export var turn_away_grace := 0.75
@export var maximum_encounter_seconds := 38.0
@export var security_room_x_min := 4.4
@export var security_room_x_max := 16.2
@export var security_room_z_min := 16.0
@export var security_room_z_max := 28.5
@export var patrol_zone_z_limit := 15.2

var _player: Node3D
var _camera: Camera3D
var _active := false
var _wait := 0.0
var _encounter_time := 0.0
var _unseen_time := 0.0
var _stalking := false
var _has_been_seen := false
var _close_reveal_played := false
var _body_root: Node3D
var _eyes_root: Node3D
var _glitch_bits: Array[MeshInstance3D] = []

func _ready() -> void:
	visible = false
	_player = get_tree().get_first_node_in_group("player") as Node3D
	_build_entity()
	_wait = randf_range(min_wait_seconds, max_wait_seconds)
	set_process(true)

func set_night_active(active: bool) -> void:
	_active = active
	if not active:
		visible = false
		_reset_encounter()
		_wait = randf_range(min_wait_seconds, max_wait_seconds)

func _reset_encounter() -> void:
	_encounter_time = 0.0
	_unseen_time = 0.0
	_stalking = false
	_has_been_seen = false
	_close_reveal_played = false

func _build_entity() -> void:
	_body_root = Node3D.new()
	_body_root.name = "HallwaySilhouette"
	add_child(_body_root)
	_eyes_root = Node3D.new()
	_eyes_root.name = "WhiteEyes"
	add_child(_eyes_root)
	var black := _mat(Color(0.004, 0.006, 0.009, 1), true)
	var black_soft := _mat(Color(0.012, 0.016, 0.021, 1), true)
	_capsule(_body_root, "Ribcage", 0.22, 0.88, Vector3(0, 1.35, 0), black)
	_capsule(_body_root, "Neck", 0.075, 0.25, Vector3(0, 1.91, 0), black)
	_sphere(_body_root, "Head", 0.22, Vector3(0, 2.17, 0), black)
	_segment(_body_root, "LeftUpperArm", Vector3(-0.23, 1.72, 0), Vector3(-0.42, 1.02, 0), 0.085, black)
	_segment(_body_root, "LeftForearm", Vector3(-0.42, 1.02, 0), Vector3(-0.48, 0.38, -0.03), 0.055, black_soft)
	_segment(_body_root, "RightUpperArm", Vector3(0.23, 1.72, 0), Vector3(0.42, 1.02, 0), 0.085, black)
	_segment(_body_root, "RightForearm", Vector3(0.42, 1.02, 0), Vector3(0.48, 0.38, -0.03), 0.055, black_soft)
	_segment(_body_root, "LeftThigh", Vector3(-0.12, 1.0, 0), Vector3(-0.17, 0.48, 0), 0.105, black)
	_segment(_body_root, "LeftShin", Vector3(-0.17, 0.48, 0), Vector3(-0.22, 0.08, -0.05), 0.055, black_soft)
	_segment(_body_root, "RightThigh", Vector3(0.12, 1.0, 0), Vector3(0.17, 0.48, 0), 0.105, black)
	_segment(_body_root, "RightShin", Vector3(0.17, 0.48, 0), Vector3(0.22, 0.08, -0.05), 0.055, black_soft)
	for side in [-1.0, 1.0]:
		var hand := Vector3(side * 0.48, 0.36, -0.03)
		for finger in range(3):
			var spread := (float(finger) - 1.0) * 0.075
			_segment(_body_root, "Finger", hand + Vector3(side * spread, 0, 0), hand + Vector3(side * (spread + 0.025), -0.22, -0.015), 0.018, black)
		_capsule(_body_root, "Foot", 0.055, 0.23, Vector3(side * 0.22, 0.035, -0.12), black)
	for i in range(34):
		var shard := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(randf_range(0.015, 0.065), randf_range(0.025, 0.15), 0.018)
		shard.mesh = box
		shard.position = Vector3(randf_range(-0.62, 0.62), randf_range(0.25, 2.25), randf_range(-0.07, 0.07))
		shard.material_override = black_soft
		shard.layers = 2
		_body_root.add_child(shard)
		_glitch_bits.append(shard)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color.WHITE
	eye_mat.emission_enabled = true
	eye_mat.emission = Color.WHITE
	eye_mat.emission_energy_multiplier = 2.8
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.075
		eye_mesh.height = 0.15
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.105, 2.19, -0.205)
		eye.material_override = eye_mat
		eye.layers = 1
		_eyes_root.add_child(eye)

func _mat(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _capsule(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	mesh_instance.layers = 2
	parent.add_child(mesh_instance)

func _sphere(parent: Node3D, node_name: String, radius: float, pos: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	mesh_instance.layers = 2
	parent.add_child(mesh_instance)

func _segment(parent: Node3D, node_name: String, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.72
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 7
	mesh_instance.mesh = mesh
	mesh_instance.position = (a + b) * 0.5
	mesh_instance.look_at_from_position(mesh_instance.position, b, Vector3.UP)
	mesh_instance.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	mesh_instance.material_override = material
	mesh_instance.layers = 2
	parent.add_child(mesh_instance)

func _process(delta: float) -> void:
	if not _active:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(_player):
		return
	# The Watcher is restricted to public patrol corridors. It never enters the security room.
	if _player_is_in_security_room():
		if _stalking:
			# If the player retreats to safety, end the encounter without following.
			visible = false
			_stalking = false
			_reset_encounter()
			_wait = randf_range(min_wait_seconds, max_wait_seconds)
		return
	if not is_instance_valid(_camera):
		_camera = _player.get_node_or_null("Head/Camera3D") as Camera3D
	if _wait > 0.0 and not _stalking:
		_wait -= delta
		if _wait <= 0.0:
			_begin_encounter()
		return
	if not _stalking:
		return

	_encounter_time += delta
	var to_watcher := global_position + Vector3.UP * 1.35 - (_camera.global_position if is_instance_valid(_camera) else _player.global_position)
	var distance := global_position.distance_to(_player.global_position)
	var look_dot := -1.0
	if is_instance_valid(_camera) and to_watcher.length_squared() > 0.001:
		look_dot = (-_camera.global_basis.z).dot(to_watcher.normalized())
	var is_observed := look_dot >= look_freeze_dot and distance > despawn_distance

	if is_observed:
		if _unseen_time >= turn_away_grace and distance < reveal_distance and not _close_reveal_played:
			_close_reveal_played = true
			var hud := get_tree().get_first_node_in_group("game_hud")
			if hud != null:
				hud.call("add_glitch", 0.28)
				hud.call("show_message", "IT MOVED WHEN YOU LOOKED AWAY.", 2.2)
		_has_been_seen = true
		_unseen_time = 0.0
	else:
		_unseen_time += delta
		if _unseen_time >= turn_away_grace:
			_advance_behind_player(delta)

	var face_target := _player.global_position + Vector3.UP * 1.1
	look_at(Vector3(face_target.x, global_position.y + 1.1, face_target.z), Vector3.UP)

	if distance <= despawn_distance or _encounter_time >= maximum_encounter_seconds:
		_finish_encounter(distance <= despawn_distance)
	elif _has_been_seen and _unseen_time > 0.0 and distance < reveal_distance:
		_apply_close_scare(delta, distance)

func _begin_encounter() -> void:
	_stalking = true
	visible = true
	_encounter_time = 0.0
	_unseen_time = 0.0
	_has_been_seen = false
	var forward := -_player.global_basis.z
	var candidate := _player.global_position + forward * spawn_distance
	candidate.x = clampf(candidate.x, -1.5, 1.5)
	candidate.z = clampf(candidate.z, -24.0, patrol_zone_z_limit)
	candidate.y = 0.0
	global_position = candidate
	look_at(Vector3(_player.global_position.x, 1.1, _player.global_position.z), Vector3.UP)


func _player_is_in_security_room() -> bool:
	var pos := _player.global_position
	return pos.x >= security_room_x_min and pos.x <= security_room_x_max and pos.z >= security_room_z_min and pos.z <= security_room_z_max

func _advance_behind_player(delta: float) -> void:
	var forward := -_player.global_basis.z
	var destination := _player.global_position - forward * 2.5
	destination.x = clampf(destination.x, -1.5, 1.5)
	destination.z = clampf(destination.z, -24.0, patrol_zone_z_limit)
	destination.y = 0.0
	var offset := destination - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > 0.05:
		global_position += offset.normalized() * minf(unseen_move_speed * delta, distance)

func _apply_close_scare(delta: float, distance: float) -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud != null:
		var intensity := clampf((reveal_distance - distance) / reveal_distance, 0.0, 1.0)
		hud.call("add_glitch", delta * (0.8 + intensity * 1.2))

func _finish_encounter(was_close: bool) -> void:
	visible = false
	_stalking = false
	if was_close:
		var hud := get_tree().get_first_node_in_group("game_hud")
		if hud != null:
			hud.call("add_glitch", 0.32)
			hud.call("show_message", "THE WATCHER WAS RIGHT BEHIND YOU.", 2.4)
	_reset_encounter()
	_wait = randf_range(min_wait_seconds, max_wait_seconds)
