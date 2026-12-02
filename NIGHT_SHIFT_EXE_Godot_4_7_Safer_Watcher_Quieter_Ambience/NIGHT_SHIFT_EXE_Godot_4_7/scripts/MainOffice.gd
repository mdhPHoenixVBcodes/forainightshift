extends Node3D
## Coordinates night patrols, CCTV room, morning reset and the safe day-shift conversation phase.

var current_night: int = 1
var _game_over: bool = false
var _night_complete: bool = false
var _beacon_time: float = 0.0
var _pre_dawn_started: bool = false

@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var office_geometry: Node3D = $WorldGeometry
@onready var environment_node: WorldEnvironment = $WorldEnvironment
@onready var anomaly_manager: Node = $AnomalyManager
@onready var night_director: Node = $NightDirector
@onready var morning_director: Node = $MorningDirector
@onready var looping_corridor: Node = $LoopingCorridor
@onready var security_desk: Node3D = $SecurityDesk
@onready var security_exit: Node3D = $NavigationTargets/SecurityRoomExit
@onready var keycard_terminal: Node3D = $LoopingCorridor/KeycardTerminal
@onready var bypass_door: Node3D = $LoopingCorridor/BypassDoor
@onready var terminal_beacon: Node3D = $LoopingCorridor/TerminalBeacon
@onready var morning_workers: Node3D = $MorningWorkers
@onready var night_stalker: Node3D = $NightStalker

func _ready() -> void:
    night_stalker.call("set_night_active", true)
    current_night = SaveManager.get_current_night()
    anomaly_manager.connect("game_over_requested", Callable(self, "_on_game_over_requested"))
    night_director.connect("patrol_alarm", Callable(self, "_on_patrol_alarm"))
    night_director.connect("night_finished", Callable(self, "_on_night_finished"))
    night_director.connect("game_over_requested", Callable(self, "_on_game_over_requested"))
    looping_corridor.connect("patrol_completed", Callable(night_director, "notify_patrol_complete"))
    looping_corridor.connect("patrol_completed", Callable(self, "_on_patrol_completed"))
    looping_corridor.connect("bypass_completed", Callable(self, "_on_bypass_completed"))
    morning_workers.visible = false
    for coworker in morning_workers.get_children():
        if coworker.has_method("set_day_shift_active"):
            coworker.call("set_day_shift_active", false)
    for monitor in get_tree().get_nodes_in_group("cctv_monitors"):
        if monitor.has_method("refresh_feed_label"):
            monitor.call("refresh_feed_label")
    hud.call("set_objective", "Night shift begins. Monitor both CCTV screens, then leave the security room to investigate reality changes.")
    hud.call("set_waypoint", security_exit, "SECURITY ROOM EXIT")
    hud.call("show_message", "12:00 AM — Leave the security room to inspect and purge anomalies. Left click purges; right click uses controls.", 7.0)

func _process(delta: float) -> void:
    if is_instance_valid(terminal_beacon) and terminal_beacon.visible:
        _beacon_time += delta
        terminal_beacon.rotation.y += delta * 0.75
        terminal_beacon.position.y = sin(_beacon_time * 2.0) * 0.12

    if not _night_complete and not _pre_dawn_started and night_director.current_hour == 5 and night_director._elapsed_in_hour >= night_director.seconds_per_hour * 0.5:
        _pre_dawn_started = true
        office_geometry.call("set_morning", true)

    if _pre_dawn_started:
        var progress_from_530 := 0.0
        if _night_complete and is_instance_valid(morning_director):
            progress_from_530 = float(morning_director.call("get_morning_progress"))
        elif night_director.current_hour == 5:
            progress_from_530 = clampf((night_director._elapsed_in_hour / maxf(night_director.seconds_per_hour, 0.01) - 0.5) / 3.5, 0.0, 1.0)
        office_geometry.call("set_morning_progress", progress_from_530)
        if environment_node.environment != null:
            var daylight := smoothstep(0.0, 1.0, progress_from_530)
            environment_node.environment.background_color = Color(0.018, 0.022, 0.032, 1).lerp(Color(0.69, 0.76, 0.79, 1), daylight)
            environment_node.environment.ambient_light_color = Color(0.22, 0.25, 0.31, 1).lerp(Color(1.0, 0.86, 0.70, 1), daylight)
            environment_node.environment.ambient_light_energy = lerpf(0.34, 1.15, daylight)

func _unhandled_input(event: InputEvent) -> void:
    if _night_complete and event.is_action_pressed("restart"):
        get_tree().reload_current_scene()

func _on_patrol_alarm(hour: int) -> void:
    if _game_over:
        return
    looping_corridor.call("start_patrol", hour)
    var route_blocked := bool(looping_corridor.call("is_main_path_blocked"))
    terminal_beacon.visible = true
    if route_blocked:
        _move_beacon_to(bypass_door, "SIDE BYPASS", Color(1.0, 0.22, 0.18, 1.0))
        hud.call("set_waypoint", bypass_door, "SIDE BYPASS")
        hud.call("set_waypoint_status", "blocked")
        hud.call("set_objective", "%d:00 AM PATROL — leave the security room and use the east-side bypass." % hour)
    else:
        _move_beacon_to(keycard_terminal, "KEYCARD TERMINAL", Color(0.12, 0.72, 1.0, 1.0))
        hud.call("set_waypoint", keycard_terminal, "KEYCARD TERMINAL")
        hud.call("set_objective", "%d:00 AM PATROL — leave the security room, reach the north terminal and swipe your keycard." % hour)

func _on_bypass_completed() -> void:
    if _game_over or _night_complete:
        return
    terminal_beacon.visible = true
    _move_beacon_to(keycard_terminal, "KEYCARD TERMINAL", Color(0.12, 0.72, 1.0, 1.0))
    hud.call("set_waypoint", keycard_terminal, "KEYCARD TERMINAL")
    hud.call("set_waypoint_status", "normal")
    hud.call("set_objective", "BYPASS COMPLETE — the main hall is clear ahead. Reach the keycard terminal and swipe your card.")

func _on_patrol_completed(hour: int) -> void:
    terminal_beacon.visible = false
    hud.call("set_waypoint", security_desk, "SECURITY CONTROL ROOM")
    hud.call("set_waypoint_status", "complete")
    hud.call("set_objective", "%d:00 AM PATROL COMPLETE — return to the security room and check both monitors." % hour)

func _move_beacon_to(target: Node3D, label_text: String, tint: Color) -> void:
    if not is_instance_valid(target) or not is_instance_valid(terminal_beacon):
        return
    terminal_beacon.global_position = target.global_position
    var label := terminal_beacon.get_node_or_null("BeaconLabel") as Label3D
    if label != null:
        label.text = label_text
        label.modulate = tint.lightened(0.18)
    var light := terminal_beacon.get_node_or_null("BeaconLight") as OmniLight3D
    if light != null:
        light.light_color = tint

func _on_game_over_requested(reason: String) -> void:
    if _game_over or _night_complete:
        return
    _game_over = true
    terminal_beacon.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    anomaly_manager.set_process(false)
    night_director.set_process(false)
    hud.call("set_game_over", reason, "Press R to retry Night %d." % current_night)

func _on_night_finished() -> void:
    if _game_over:
        return
    _night_complete = true
    terminal_beacon.visible = false
    anomaly_manager.call("reset_all")
    anomaly_manager.set_process(false)
    if not _pre_dawn_started:
        office_geometry.call("set_morning", true)
        _pre_dawn_started = true
    if environment_node.environment != null:
        environment_node.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    night_stalker.call("set_night_active", false)
    morning_workers.visible = true
    for coworker in morning_workers.get_children():
        if coworker.has_method("set_day_shift_active"):
            coworker.call("set_day_shift_active", true)
    var completed_night := current_night
    var next_night := SaveManager.complete_night()
    SaveManager.unlock_lore_log("night_%d_shift_report" % completed_night)
    hud.call("set_morning_started", completed_night, next_night, SaveManager.get_unlocked_lore_logs())
    morning_director.call("start_morning")
    office_geometry.call("set_morning_progress", morning_director.call("get_morning_progress"))
    hud.call("show_message", "06:00 AM — the sunrise is already warming the windows. Coworkers return to work as if nothing happened.", 8.0)
