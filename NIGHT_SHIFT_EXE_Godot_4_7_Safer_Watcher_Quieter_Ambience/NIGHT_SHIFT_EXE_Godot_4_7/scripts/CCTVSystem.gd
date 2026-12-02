extends Node3D
## Independent CCTV monitor. Two copies run two feeds apiece with separate physical controls.

@export_range(1, 2) var monitor_number: int = 1

@onready var screen: MeshInstance3D = $Screen
@onready var viewport: SubViewport = $SubViewport

var _cameras: Array[Camera3D] = []
var _zone_ids: Array[String] = []
var current_feed_index: int = 0
var _screen_material: ShaderMaterial
var _zone_titles: Array[String] = []

func _ready() -> void:
    add_to_group("cctv_monitors")
    viewport.size = Vector2i(320, 180)
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    viewport.own_world_3d = false
    _cameras = [
        $SubViewport/FeedCameraA as Camera3D,
        $SubViewport/FeedCameraB as Camera3D
    ]
    # Render world props and the entity's eyes (layer 1), but not its body silhouette (layer 2).
    for feed_camera in _cameras:
        feed_camera.cull_mask = 1

    var camera_positions: Array[Vector3]
    var targets: Array[Vector3]
    if monitor_number == 1:
        _zone_ids = ["cubicle_farm", "server_room"]
        _zone_titles = ["CUBICLE FARM", "SERVER ROOM"]
        camera_positions = [Vector3(-15.0, 4.2, -4.0), Vector3(18.0, 4.2, -5.0)]
        targets = [Vector3(-15.0, 1.0, -13.0), Vector3(18.0, 1.0, -15.0)]
    else:
        _zone_ids = ["executive_hallway", "breakroom"]
        _zone_titles = ["EXECUTIVE HALL", "BREAKROOM"]
        camera_positions = [Vector3(16.0, 4.2, 4.5), Vector3(-16.0, 4.2, 5.5)]
        targets = [Vector3(16.0, 1.0, 13.0), Vector3(-16.0, 1.0, 15.0)]

    for index in range(_cameras.size()):
        _cameras[index].global_position = camera_positions[index]
        _cameras[index].look_at(targets[index], Vector3.UP)
        _cameras[index].current = index == current_feed_index
        _cameras[index].fov = 66.0

    var plane := PlaneMesh.new()
    plane.size = Vector2(1.52, 0.86)
    screen.mesh = plane
    screen.position = Vector3(0.0, 1.58, -0.025)
    screen.rotation_degrees.x = 90.0
    _screen_material = ShaderMaterial.new()
    _screen_material.shader = preload("res://shaders/cctv_glitch.gdshader")
    _screen_material.set_shader_parameter("screen_texture", viewport.get_texture())
    _screen_material.set_shader_parameter("glitch_intensity", 0.08)
    screen.material_override = _screen_material
    _update_feed_label()

func get_button_prompt(action: int) -> String:
    if action == 0:
        return "RIGHT CLICK TO CYCLE MONITOR %d FEED" % monitor_number
    return "RIGHT CLICK TO REPORT MONITOR %d ANOMALY" % monitor_number

func cycle_feed() -> void:
    if _cameras.is_empty():
        return
    _cameras[current_feed_index].current = false
    current_feed_index = (current_feed_index + 1) % _cameras.size()
    _cameras[current_feed_index].current = true
    _update_feed_label()
    _show_message("MONITOR %d — %s" % [monitor_number, _zone_titles[current_feed_index]])

func report_current_anomaly() -> void:
    var manager := get_tree().get_first_node_in_group("anomaly_manager")
    if manager == null:
        _show_message("CCTV system offline.")
        return
    var purged: int = int(manager.call("purge_zone", _zone_ids[current_feed_index]))
    if purged > 0:
        _show_message("MONITOR %d — %d ANOMALY(IES) PURGED. %s FEED STABLE." % [monitor_number, purged, _zone_titles[current_feed_index]])
    else:
        _show_message("MONITOR %d — NO REPORTABLE ANOMALY IN %s." % [monitor_number, _zone_titles[current_feed_index]])

func _update_feed_label() -> void:
    # Monitor identity and zone remain visible on the physical frame labels.
    var label := get_node_or_null("FeedLabel") as Label3D
    if label != null:
        label.text = "MONITOR %d  •  %s" % [monitor_number, _zone_titles[current_feed_index]]

func refresh_feed_label() -> void:
    _update_feed_label()

func get_current_zone_id() -> String:
    return _zone_ids[current_feed_index]

func _show_message(message: String) -> void:
    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null:
        hud.call("show_message", message)
