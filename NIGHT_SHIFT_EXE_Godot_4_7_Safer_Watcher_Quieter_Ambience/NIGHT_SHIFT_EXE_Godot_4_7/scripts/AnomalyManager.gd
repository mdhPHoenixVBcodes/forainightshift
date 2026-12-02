extends Node
## Randomly activates anomaly candidates and enforces the unpurged-anomaly fail state.

signal game_over_requested(reason: String)

@export var spawn_interval_min: float = 15.0
@export var spawn_interval_max: float = 25.0
@export var max_unpurged_anomalies: int = 4

var _time_to_spawn: float = 20.0
var _game_over_sent: bool = false

func _ready() -> void:
    add_to_group("anomaly_manager")
    randomize()
    _schedule_next_spawn()

func _process(delta: float) -> void:
    if _game_over_sent:
        return
    _time_to_spawn -= delta
    if _time_to_spawn <= 0.0:
        _spawn_anomaly()
        _schedule_next_spawn()
        var active_count := get_active_count()
        if active_count > max_unpurged_anomalies:
            _game_over_sent = true
            game_over_requested.emit("Too many anomalies remained unpurged. The office has become unrecoverable.")
            set_process(false)

func _schedule_next_spawn() -> void:
    _time_to_spawn = randf_range(spawn_interval_min, spawn_interval_max)

func _spawn_anomaly() -> void:
    var inactive: Array[Node] = []
    for candidate in get_tree().get_nodes_in_group("anomaly_candidates"):
        if is_instance_valid(candidate) and not bool(candidate.get("is_active")):
            inactive.append(candidate)
    if inactive.is_empty():
        return
    var selected: Node = inactive[randi_range(0, inactive.size() - 1)]
    if selected.has_method("activate_anomaly"):
        selected.call("activate_anomaly")
        var hud := get_tree().get_first_node_in_group("game_hud")
        if hud != null:
            hud.call("show_message", "REALITY DISTORTION DETECTED — CHECK CCTV.", 2.8)

func get_active_count() -> int:
    var count := 0
    for candidate in get_tree().get_nodes_in_group("anomaly_candidates"):
        if is_instance_valid(candidate) and bool(candidate.get("is_active")):
            count += 1
    return count

func purge_zone(zone_id: String) -> int:
    var purged := 0
    for anomaly in get_tree().get_nodes_in_group("reportable_anomalies"):
        if not is_instance_valid(anomaly):
            continue
        if String(anomaly.get("zone_id")) == zone_id and bool(anomaly.get("is_active")):
            if anomaly.has_method("purge") and bool(anomaly.call("purge")):
                purged += 1
    return purged

func reset_all() -> void:
    for candidate in get_tree().get_nodes_in_group("anomaly_candidates"):
        if is_instance_valid(candidate) and candidate.has_method("deactivate_anomaly"):
            candidate.call("deactivate_anomaly")
    _game_over_sent = false
    _schedule_next_spawn()
    set_process(true)
