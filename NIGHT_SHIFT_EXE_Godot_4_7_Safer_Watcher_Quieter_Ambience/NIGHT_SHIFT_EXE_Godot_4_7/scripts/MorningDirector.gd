extends Node
## Safe daylight phase after 06:00: no new anomalies or patrols, just a few quiet office hours.

@export var seconds_per_hour: float = 70.0
@export var morning_end_hour: int = 9

var _active: bool = false
var _hour: int = 6
var _elapsed: float = 0.0

func start_morning() -> void:
    _hour = 6
    _elapsed = 0.0
    _active = true
    set_process(true)
    _update_clock()

func _process(delta: float) -> void:
    if not _active:
        return
    _elapsed += delta
    if _elapsed >= seconds_per_hour:
        _elapsed -= seconds_per_hour
        _hour += 1
        if _hour >= morning_end_hour:
            _hour = morning_end_hour
            _active = false
            set_process(false)
            var hud := get_tree().get_first_node_in_group("game_hud")
            if hud != null:
                hud.call("show_message", "09:00 AM — the day shift is underway. You are safe to explore and talk to staff.", 6.0)
    _update_clock()

func _update_clock() -> void:
    var minute := 0
    if _active:
        minute = clampi(int((_elapsed / maxf(seconds_per_hour, 0.01)) * 60.0), 0, 59)
    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null:
        hud.call("set_morning_clock", _hour, minute)


func get_morning_progress() -> float:
    # The visual dawn began at 05:30 during the final half-hour of the night.
    # Continue smoothly from that point through 09:00 without resetting the light.
    var total_hours := maxf(float(morning_end_hour) - 5.5, 1.0)
    var current_fraction := 0.5 + float(_hour - 6) + (_elapsed / maxf(seconds_per_hour, 0.01))
    if not _active and _hour >= morning_end_hour:
        current_fraction = total_hours
    return clampf(current_fraction / total_hours, 0.0, 1.0)
