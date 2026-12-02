extends Node
## Six-hour clock. Five hourly patrol scans are mandatory before the 6 AM reset.

signal patrol_alarm(hour: int)
signal night_finished
signal game_over_requested(reason: String)

@export var seconds_per_hour: float = 90.0

var night_number: int = 1
var current_hour: int = 0
var _elapsed_in_hour: float = 0.0
var _waiting_for_patrol: bool = false
var _finished: bool = false
var _alarm_player: AudioStreamPlayer

func _ready() -> void:
    night_number = SaveManager.get_current_night()
    _alarm_player = AudioStreamPlayer.new()
    _alarm_player.name = "HourlyAlarm"
    _alarm_player.stream = preload("res://assets/audio/alarm.wav")
    _alarm_player.volume_db = -5.0
    add_child(_alarm_player)
    _update_clock()

func _process(delta: float) -> void:
    if _finished:
        return
    _elapsed_in_hour += delta
    _update_clock()
    if _elapsed_in_hour >= seconds_per_hour:
        _elapsed_in_hour -= seconds_per_hour
        _advance_hour()

func _advance_hour() -> void:
    if _waiting_for_patrol:
        _finished = true
        game_over_requested.emit("You failed to complete the hourly keycard patrol.")
        set_process(false)
        return

    current_hour += 1
    _elapsed_in_hour = 0.0
    if current_hour >= 6:
        _finished = true
        _update_clock()
        night_finished.emit()
        set_process(false)
        return

    _waiting_for_patrol = true
    _update_clock()
    if _alarm_player != null:
        _alarm_player.play()
    patrol_alarm.emit(current_hour)

func notify_patrol_complete(hour: int) -> void:
    if _waiting_for_patrol and hour == current_hour:
        _waiting_for_patrol = false

func _update_clock() -> void:
    var display_hour := 12 if current_hour == 0 else current_hour
    var minute := 0
    if current_hour < 6:
        minute = clampi(int((_elapsed_in_hour / maxf(seconds_per_hour, 0.01)) * 60.0), 0, 59)
    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null:
        hud.call("set_clock", display_hour, minute, night_number)
