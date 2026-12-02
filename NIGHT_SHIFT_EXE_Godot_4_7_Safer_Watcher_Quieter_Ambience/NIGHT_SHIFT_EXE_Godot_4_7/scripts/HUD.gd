extends CanvasLayer
## Immersive HUD with a single translucent dot, contextual mouse prompts, navigation and coworker dialogue.

@onready var clock_label: Label = $Root/ClockLabel
@onready var objective_label: Label = $Root/ObjectiveLabel
@onready var message_label: Label = $Root/MessageLabel
@onready var control_label: Label = $Root/ControlLabel
@onready var game_over_label: Label = $Root/GameOverLabel
@onready var glitch_overlay: ColorRect = $Root/GlitchOverlay
@onready var crosshair: Control = $Root/Crosshair
@onready var interaction_panel: Panel = $Root/InteractionPanel
@onready var interaction_label: Label = $Root/InteractionPanel/InteractionLabel
@onready var navigation_banner: Panel = $Root/NavigationBanner
@onready var waypoint_arrow: Label = $Root/NavigationBanner/WaypointArrow
@onready var waypoint_title: Label = $Root/NavigationBanner/WaypointTitle
@onready var waypoint_distance: Label = $Root/NavigationBanner/WaypointDistance
@onready var dialogue_panel: Panel = $Root/DialoguePanel
@onready var speaker_label: Label = $Root/DialoguePanel/SpeakerLabel
@onready var dialogue_text: Label = $Root/DialoguePanel/DialogueText

var _message_serial: int = 0
var _dialogue_serial: int = 0
var _glitch_intensity: float = 0.0
var _glitch_material: ShaderMaterial
var _waypoint_target: Node3D
var _waypoint_name: String = ""

func _ready() -> void:
    add_to_group("game_hud")
    _glitch_material = ShaderMaterial.new()
    _glitch_material.shader = preload("res://shaders/glitch_overlay.gdshader")
    glitch_overlay.material = _glitch_material
    glitch_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _glitch_material.set_shader_parameter("intensity", 0.0)
    game_over_label.visible = false
    interaction_panel.visible = false
    navigation_banner.visible = false
    dialogue_panel.visible = false
    _apply_panel_style(navigation_banner, Color(0.018, 0.035, 0.052, 0.91), Color(0.20, 0.59, 0.72, 0.82))
    _apply_panel_style(interaction_panel, Color(0.012, 0.020, 0.030, 0.88), Color(0.30, 0.74, 0.86, 0.9))
    _apply_panel_style(dialogue_panel, Color(0.025, 0.035, 0.045, 0.94), Color(0.45, 0.67, 0.73, 0.88))
    control_label.text = "WASD MOVE   •   SHIFT SPRINT   •   LEFT CLICK PURGE   •   RIGHT CLICK INTERACT   •   F FLASHLIGHT   •   ESC RELEASE"

func _process(delta: float) -> void:
    _glitch_intensity = maxf(0.0, _glitch_intensity - delta * 0.18)
    if _glitch_material != null:
        _glitch_material.set_shader_parameter("intensity", _glitch_intensity)
    _update_waypoint()

func _apply_panel_style(panel: Panel, background_color: Color, border_color: Color) -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = background_color
    style.border_color = border_color
    style.set_border_width_all(1)
    style.set_corner_radius_all(7)
    style.content_margin_left = 14.0
    style.content_margin_right = 14.0
    style.content_margin_top = 7.0
    style.content_margin_bottom = 7.0
    panel.add_theme_stylebox_override("panel", style)

func set_clock(hour: int, minute: int, night_number: int) -> void:
    var display_hour := 12 if hour == 0 else hour
    clock_label.text = "%02d:%02d AM   |   NIGHT %d/5" % [display_hour, minute, night_number]

func set_morning_clock(hour: int, minute: int) -> void:
    clock_label.text = "%02d:%02d AM   |   DAY SHIFT" % [hour, minute]

func set_objective(text_value: String) -> void:
    objective_label.text = text_value

func set_cctv_feed(zone_name: String, number: int, total: int) -> void:
    control_label.text = "MONITOR %d FEED %s (%d/%d)   •   LEFT CLICK PURGE   •   RIGHT CLICK INTERACT" % [number, zone_name, number, total]

func set_interaction_prompt(prompt: String, is_interactable: bool) -> void:
    interaction_panel.visible = is_interactable and not prompt.is_empty()
    interaction_label.text = prompt
    crosshair.modulate = Color(0.40, 0.95, 1.0, 0.92) if interaction_panel.visible else Color(0.96, 0.98, 1.0, 0.72)

func set_waypoint(target: Node3D, title_text: String) -> void:
    _waypoint_target = target
    _waypoint_name = title_text
    waypoint_arrow.call("set_status", "normal")
    navigation_banner.visible = is_instance_valid(target)
    if navigation_banner.visible:
        waypoint_title.text = title_text.to_upper()

func set_waypoint_status(status: String) -> void:
    waypoint_arrow.call("set_status", status)

func clear_waypoint() -> void:
    _waypoint_target = null
    _waypoint_name = ""
    navigation_banner.visible = false

func _update_waypoint() -> void:
    if not is_instance_valid(_waypoint_target):
        navigation_banner.visible = false
        return
    var player := get_tree().get_first_node_in_group("player")
    if player == null or not player.has_method("get_look_camera"):
        return
    var camera := player.call("get_look_camera") as Camera3D
    if camera == null:
        return
    var offset := _waypoint_target.global_position - camera.global_position
    var horizontal := Vector3(offset.x, 0.0, offset.z)
    var distance := horizontal.length()
    var direction := horizontal.normalized() if distance > 0.001 else Vector3.ZERO
    var forward := -camera.global_transform.basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var right := camera.global_transform.basis.x
    right.y = 0.0
    right = right.normalized()
    var ahead_dot := forward.dot(direction)
    var side_dot := right.dot(direction)
    if distance < 2.4:
        waypoint_arrow.call("set_direction", "arrived")
        waypoint_title.text = "%s  •  IN RANGE" % _waypoint_name.to_upper()
    else:
        if ahead_dot > 0.72:
            waypoint_arrow.call("set_direction", "forward")
        elif ahead_dot < -0.45:
            waypoint_arrow.call("set_direction", "back" if absf(side_dot) < 0.45 else ("left" if side_dot < 0.0 else "right"))
        else:
            waypoint_arrow.call("set_direction", "left" if side_dot < 0.0 else "right")
        waypoint_title.text = _waypoint_name.to_upper()
    waypoint_distance.text = "%d m" % roundi(distance)

func show_message(text_value: String, duration: float = 2.5) -> void:
    _message_serial += 1
    var serial := _message_serial
    message_label.text = text_value
    get_tree().create_timer(duration).timeout.connect(func() -> void:
        if serial == _message_serial:
            message_label.text = ""
    )

func show_dialogue(speaker: String, line: String) -> void:
    _dialogue_serial += 1
    var serial := _dialogue_serial
    speaker_label.text = speaker.to_upper()
    dialogue_text.text = line
    dialogue_panel.visible = true
    get_tree().create_timer(8.0).timeout.connect(func() -> void:
        if serial == _dialogue_serial:
            dialogue_panel.visible = false
    )

func add_glitch(amount: float) -> void:
    _glitch_intensity = clampf(_glitch_intensity + amount, 0.0, 1.0)

func set_game_over(reason: String, instruction: String) -> void:
    game_over_label.visible = true
    game_over_label.text = "SIGNAL LOST\n\n%s\n\n%s" % [reason, instruction]
    objective_label.text = "SHIFT TERMINATED"
    message_label.text = ""
    clear_waypoint()

func set_morning_started(completed_night: int, next_night: int, logs: Array) -> void:
    game_over_label.visible = false
    dialogue_panel.visible = false
    objective_label.text = "06:00 AM — Night %d is over. The office is bright and ordinary again. Talk to the day staff (next night: %d)." % [completed_night, next_night]
    clear_waypoint()
    set_morning_clock(6, 0)
    show_message("SUNRISE — you made it through Night %d. Everyone is acting like nothing happened." % completed_night, 7.0)
