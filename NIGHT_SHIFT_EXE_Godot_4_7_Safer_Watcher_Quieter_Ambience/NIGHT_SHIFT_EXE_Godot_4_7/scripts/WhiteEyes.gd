extends Area3D
## The White Eyes can only be banished by holding the flashlight beam on them for 1.5 seconds.

@export var zone_id: String = "server_room"
@export var blocks_patrol: bool = false
@export var flashlight_required_seconds: float = 1.5

var is_active: bool = false
var _flashlight_time: float = 0.0
var _gaze_time: float = 0.0
var _collision_shape: CollisionShape3D
var _purge_sound: AudioStreamPlayer

func _ready() -> void:
    add_to_group("anomaly_candidates")
    add_to_group("white_eyes")
    if blocks_patrol:
        add_to_group("patrol_blocker")
    collision_layer = 2
    collision_mask = 0
    monitorable = true
    _collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D
    if _collision_shape != null:
        _collision_shape.disabled = true
    _build_eyes()
    _purge_sound = AudioStreamPlayer.new()
    _purge_sound.name = "PurgeSound"
    _purge_sound.stream = preload("res://assets/audio/purge_chime.wav")
    _purge_sound.volume_db = -7.0
    add_child(_purge_sound)
    visible = false

func _build_eyes() -> void:
    var eye_material := StandardMaterial3D.new()
    eye_material.albedo_color = Color.WHITE
    eye_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    eye_material.emission_enabled = true
    eye_material.emission = Color(1.0, 1.0, 1.0)
    eye_material.emission_energy_multiplier = 2.2

    for x_position in [-0.19, 0.19]:
        var eye := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.14
        sphere.height = 0.28
        eye.mesh = sphere
        eye.material_override = eye_material
        eye.position = Vector3(x_position, 0.0, 0.0)
        add_child(eye)

    var glow := OmniLight3D.new()
    glow.name = "EyeGlow"
    glow.light_color = Color(0.9, 0.96, 1.0)
    glow.light_energy = 0.55
    glow.omni_range = 2.4
    glow.shadow_enabled = false
    add_child(glow)


func get_interaction_prompt() -> String:
    if is_active:
        return "HOLD FLASHLIGHT ON THE EYES • 1.5 SEC"
    return ""

func activate_anomaly() -> void:
    is_active = true
    _flashlight_time = 0.0
    _gaze_time = 0.0
    visible = true
    if _collision_shape != null:
        _collision_shape.disabled = false

func deactivate_anomaly() -> void:
    is_active = false
    _flashlight_time = 0.0
    _gaze_time = 0.0
    visible = false
    if _collision_shape != null:
        _collision_shape.disabled = true

func receive_flashlight(delta: float) -> void:
    if not is_active:
        return
    _flashlight_time += delta
    if _flashlight_time >= flashlight_required_seconds:
        _banish()

func stop_flashlight() -> void:
    _flashlight_time = 0.0

func _banish() -> void:
    if not is_active:
        return
    is_active = false
    visible = false
    if _collision_shape != null:
        _collision_shape.disabled = true
    _purge_sound.play()
    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null:
        hud.call("show_message", "WHITE EYES EXPOSED — SIGNAL PURGED.")

func _process(delta: float) -> void:
    if not is_active:
        return
    var player := get_tree().get_first_node_in_group("player")
    if player == null or not player.has_method("get_look_camera"):
        return
    var camera: Camera3D = player.call("get_look_camera") as Camera3D
    var to_eyes := global_position - camera.global_position
    var distance := to_eyes.length()
    var facing := -camera.global_transform.basis.z
    var is_looking := distance < 18.0 and facing.dot(to_eyes.normalized()) > 0.94
    if is_looking:
        _gaze_time += delta
        var hud := get_tree().get_first_node_in_group("game_hud")
        if hud != null and _gaze_time > 0.25:
            hud.call("add_glitch", delta * 0.62)
    else:
        _gaze_time = maxf(0.0, _gaze_time - delta * 0.7)
