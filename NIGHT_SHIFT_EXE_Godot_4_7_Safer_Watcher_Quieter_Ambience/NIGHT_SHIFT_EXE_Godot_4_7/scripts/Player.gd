extends CharacterBody3D
## First-person controller: left-click purges anomalies; right-click uses terminals, CCTV buttons and coworkers.

@export var walk_speed: float = 4.4
@export var sprint_speed: float = 6.5
@export var acceleration: float = 14.0
@export var mouse_sensitivity: float = 0.0022
@export var max_look_angle_degrees: float = 84.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay
@onready var flashlight_ray: RayCast3D = $Head/Camera3D/FlashlightRay
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight

var flashlight_on: bool = true
var _pitch: float = 0.0
var _current_eye_target: Node3D = null
var _current_interactable: Node = null
var _anomaly_proximity_time: float = 0.0
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func _ready() -> void:
    add_to_group("player")
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    interaction_ray.enabled = true
    flashlight_ray.enabled = true
    flashlight.visible = flashlight_on
    mouse_sensitivity = float(SaveManager.get_setting("mouse_sensitivity", mouse_sensitivity))

func _unhandled_input(event: InputEvent) -> void:
    # Browser pointer lock must be requested directly from a real mouse click.
    if event is InputEventMouseButton and event.pressed:
        if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            get_viewport().set_input_as_handled()
            return
        if event.button_index == MOUSE_BUTTON_LEFT:
            _try_purge()
            get_viewport().set_input_as_handled()
            return
        if event.button_index == MOUSE_BUTTON_RIGHT:
            _try_interact()
            get_viewport().set_input_as_handled()
            return

    if event.is_action_pressed("ui_cancel") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        get_viewport().set_input_as_handled()
        return

    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        _pitch = clampf(_pitch - event.relative.y * mouse_sensitivity,
            deg_to_rad(-max_look_angle_degrees), deg_to_rad(max_look_angle_degrees))
        head.rotation.x = _pitch

    # E remains as a keyboard accessibility fallback for right-click interactions.
    if event.is_action_pressed("interact"):
        _try_interact()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("toggle_flashlight"):
        flashlight_on = not flashlight_on
        flashlight.visible = flashlight_on
        if not flashlight_on:
            _stop_shining_at_eyes()
        get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
    _refresh_interaction_feedback()

func _physics_process(delta: float) -> void:
    var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
    var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
    var direction := (global_transform.basis * local_direction).normalized()
    var target_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed

    if direction.length_squared() > 0.001:
        velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)
    else:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

    if not is_on_floor():
        velocity.y -= _gravity * delta
    else:
        velocity.y = 0.0

    move_and_slide()
    _update_flashlight_hit(delta)
    _update_anomaly_proximity_glitch(delta)

func _refresh_interaction_feedback() -> void:
    interaction_ray.force_raycast_update()
    var interactable: Node = null
    if interaction_ray.is_colliding():
        interactable = _find_interactable(interaction_ray.get_collider())

    _current_interactable = interactable
    var prompt := ""
    if is_instance_valid(interactable) and interactable.has_method("get_interaction_prompt"):
        prompt = String(interactable.call("get_interaction_prompt"))
    elif is_instance_valid(interactable) and interactable.has_method("interact"):
        prompt = "RIGHT CLICK TO INTERACT"

    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null:
        hud.call("set_interaction_prompt", prompt, not prompt.is_empty())

func _find_interactable(collider: Object) -> Node:
    if not collider is Node:
        return null
    var current := collider as Node
    while current != null:
        if current.has_method("get_interaction_prompt") or current.has_method("interact") or current.has_method("purge"):
            return current
        current = current.get_parent()
    return null

func _get_aim_target() -> Node:
    interaction_ray.force_raycast_update()
    if not interaction_ray.is_colliding():
        return null
    return _find_interactable(interaction_ray.get_collider())

func _try_purge() -> void:
    var target := _get_aim_target()
    if target == null:
        _show_message("Aim at an active anomaly and LEFT CLICK to purge it.")
        return
    if target.has_method("purge"):
        if bool(target.get("is_active")) and bool(target.call("purge")):
            _show_message("ANOMALY PURGED — REALITY STABILIZED.")
        else:
            _show_message("This object is currently normal.")
    elif target.is_in_group("white_eyes"):
        _show_message("Keep the flashlight on the White Eyes for 1.5 seconds.")
    else:
        _show_message("LEFT CLICK is reserved for anomalies. RIGHT CLICK to interact.")

func _try_interact() -> void:
    var target := _get_aim_target()
    if target == null:
        _show_message("Nothing in reach. Aim at a button, terminal or coworker.")
        return
    if target.has_method("purge") and bool(target.get("is_active")):
        _show_message("LEFT CLICK TO PURGE ANOMALY.")
        return
    if target.has_method("interact"):
        target.call("interact", self)
    elif target.is_in_group("white_eyes"):
        _show_message("Keep the flashlight beam on the White Eyes for 1.5 seconds.")
    elif target.has_method("get_interaction_prompt"):
        var prompt := String(target.call("get_interaction_prompt"))
        if not prompt.is_empty():
            _show_message(prompt)

func _update_flashlight_hit(delta: float) -> void:
    if not flashlight_on:
        _stop_shining_at_eyes()
        return

    flashlight_ray.force_raycast_update()
    if flashlight_ray.is_colliding():
        var hit: Object = flashlight_ray.get_collider()
        if hit is Node3D and hit.is_in_group("white_eyes"):
            if _current_eye_target != hit:
                _stop_shining_at_eyes()
                _current_eye_target = hit
            if hit.has_method("receive_flashlight"):
                hit.call("receive_flashlight", delta)
            return

    _stop_shining_at_eyes()

func _update_anomaly_proximity_glitch(delta: float) -> void:
    var nearest_distance := INF
    for anomaly in get_tree().get_nodes_in_group("anomaly_candidates"):
        if not is_instance_valid(anomaly) or not (anomaly is Node3D):
            continue
        if not bool(anomaly.get("is_active")):
            continue
        var distance := global_position.distance_to((anomaly as Node3D).global_position)
        nearest_distance = minf(nearest_distance, distance)

    var proximity_range := 6.0
    if nearest_distance <= proximity_range:
        _anomaly_proximity_time += delta
        if _anomaly_proximity_time > 1.25:
            var closeness := clampf(1.0 - nearest_distance / proximity_range, 0.12, 1.0)
            var exposure := clampf((_anomaly_proximity_time - 1.25) / 3.0, 0.0, 1.0)
            var glitch_amount := delta * (0.38 + exposure * 0.52) * closeness
            var hud := get_tree().get_first_node_in_group("game_hud")
            if hud != null:
                hud.call("add_glitch", glitch_amount)
    else:
        _anomaly_proximity_time = maxf(0.0, _anomaly_proximity_time - delta * 0.85)

func _stop_shining_at_eyes() -> void:
    if is_instance_valid(_current_eye_target) and _current_eye_target.has_method("stop_flashlight"):
        _current_eye_target.call("stop_flashlight")
    _current_eye_target = null

func get_look_camera() -> Camera3D:
    return camera

func _show_message(message: String) -> void:
    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null:
        hud.call("show_message", message)
