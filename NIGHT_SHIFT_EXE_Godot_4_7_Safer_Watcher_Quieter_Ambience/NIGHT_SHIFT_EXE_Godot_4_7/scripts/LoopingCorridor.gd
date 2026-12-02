extends Node3D
## Hourly keycard patrol. The east-side bypass physically rejoins the main hall north of a blockage.

signal patrol_completed(hour: int)
signal bypass_completed

var patrol_active: bool = false
var current_patrol_hour: int = 0
var _bypass_used: bool = false
var _bypass_completed: bool = false

@onready var bypass_door_collision: CollisionShape3D = $BypassDoor/CollisionShape3D
@onready var bypass_door_mesh: MeshInstance3D = $BypassDoor/DoorMesh

func _ready() -> void:
    add_to_group("looping_corridor")
    $StraightGate.body_entered.connect(_on_straight_gate_body_entered)
    $BypassRouteArea.body_entered.connect(_on_bypass_route_entered)
    $BypassRouteArea.body_exited.connect(_on_bypass_route_exited)

func start_patrol(hour: int) -> void:
    patrol_active = true
    current_patrol_hour = hour
    _bypass_used = false
    _bypass_completed = false
    _set_bypass_open(false)
    if is_main_path_blocked():
        _show_message("%d:00 AM — MAIN HALL BLOCKED. Find the marked side bypass." % hour)
    else:
        _show_message("%d:00 AM — Reach the north terminal and swipe your keycard." % hour)

func is_main_path_blocked() -> bool:
    var corridor_anchor := Vector3(0.0, 1.0, -10.0)
    for candidate in get_tree().get_nodes_in_group("patrol_blocker"):
        if not is_instance_valid(candidate):
            continue
        if candidate is Node3D and bool(candidate.get("is_active")) and (candidate as Node3D).global_position.distance_to(corridor_anchor) < 6.2:
            return true
    return false

func get_interaction_prompt(action: int) -> String:
    if action == 0:
        if not patrol_active:
            return "SIDE BYPASS • LOCKED UNTIL PATROL"
        if not is_main_path_blocked():
            return "MAIN ROUTE CLEAR • BYPASS SEALED"
        return "RIGHT CLICK TO OPEN SIDE BYPASS"
    if patrol_active:
        return "RIGHT CLICK TO SWIPE KEYCARD"
    return "KEYCARD TERMINAL • NO SCAN REQUIRED"

func _on_straight_gate_body_entered(body: Node3D) -> void:
    if not patrol_active or not body.is_in_group("player"):
        return
    if is_main_path_blocked() and not _bypass_completed:
        var safe_position := body.global_position
        safe_position.z = -7.8
        body.global_position = safe_position
        if body is CharacterBody3D:
            body.velocity = Vector3.ZERO
        _show_message("THE MAIN HALL IS BLOCKED. Look right for the side bypass and right-click its control.")

func try_use_bypass(_actor: Node) -> void:
    if not patrol_active:
        _show_message("The bypass is locked outside an hourly patrol.")
        return
    if not is_main_path_blocked():
        _show_message("The main route is clear. The bypass remains sealed.")
        return
    _bypass_used = true
    _set_bypass_open(true)
    _show_message("BYPASS OPEN — follow the blue floor strip and loop back to the terminal.")

func _on_bypass_route_entered(body: Node3D) -> void:
    if body.is_in_group("player") and _bypass_used:
        _show_message("SIDE ROUTE — keep moving north. It rejoins beyond the obstruction.")

func _on_bypass_route_exited(body: Node3D) -> void:
    # The route only completes at its north end, where it rejoins the main hall.
    # Leaving through the server-room side opening must not count as a successful bypass.
    var player_position := body.global_position
    var is_north_rejoin := player_position.x < 4.6 and player_position.z > -21.6 and player_position.z < -18.0
    if body.is_in_group("player") and _bypass_used and not _bypass_completed and is_north_rejoin:
        _bypass_completed = true
        _show_message("BYPASS COMPLETE — you are behind the obstruction. Terminal ahead.")
        bypass_completed.emit()

func scan_terminal(_actor: Node) -> void:
    if not patrol_active:
        _show_message("No patrol scan is currently scheduled.")
        return
    var blocked := is_main_path_blocked()
    if blocked and (not _bypass_used or not _bypass_completed):
        _show_message("SCAN DENIED — use the side bypass to get behind the obstruction.")
        return
    patrol_active = false
    _set_bypass_open(false)
    _show_message("KEYCARD ACCEPTED — patrol %d/5 complete." % current_patrol_hour)
    patrol_completed.emit(current_patrol_hour)

func _set_bypass_open(open: bool) -> void:
    if is_instance_valid(bypass_door_collision):
        bypass_door_collision.disabled = open
    if is_instance_valid(bypass_door_mesh):
        bypass_door_mesh.rotation_degrees.y = -82.0 if open else 0.0

func _show_message(message: String) -> void:
    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null:
        hud.call("show_message", message, 3.2)
