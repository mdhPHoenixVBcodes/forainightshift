extends Node
## Persistent save data for both desktop and Web exports.
## In Web builds, user:// is stored in the browser's virtual filesystem.

const SAVE_PATH := "user://save_data.json"
const MIN_NIGHT := 1
const MAX_NIGHT := 5

var data: Dictionary = {
    "current_night": 1,
    "unlocked_lore_logs": [],
    "settings": {
        "master_volume_db": 0.0,
        "mouse_sensitivity": 0.0022,
        "flashlight_enabled": true
    }
}

func _ready() -> void:
    load_game()

func load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        save_game()
        return

    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        push_warning("NIGHT_SHIFT.EXE: Could not open save file for reading.")
        return

    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        push_warning("NIGHT_SHIFT.EXE: Save data was invalid; using defaults.")
        save_game()
        return

    var loaded: Dictionary = parsed
    data["current_night"] = clampi(int(loaded.get("current_night", 1)), MIN_NIGHT, MAX_NIGHT)

    var logs: Variant = loaded.get("unlocked_lore_logs", [])
    data["unlocked_lore_logs"] = logs if typeof(logs) == TYPE_ARRAY else []

    var loaded_settings: Variant = loaded.get("settings", {})
    if typeof(loaded_settings) == TYPE_DICTIONARY:
        var defaults: Dictionary = data["settings"]
        for key in defaults.keys():
            defaults[key] = loaded_settings.get(key, defaults[key])
        data["settings"] = defaults

func save_game() -> void:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("NIGHT_SHIFT.EXE: Could not open save file for writing: %s" % FileAccess.get_open_error())
        return
    file.store_string(JSON.stringify(data, "\t"))
    file.close()

func get_current_night() -> int:
    return clampi(int(data.get("current_night", 1)), MIN_NIGHT, MAX_NIGHT)

func set_current_night(night: int) -> void:
    data["current_night"] = clampi(night, MIN_NIGHT, MAX_NIGHT)
    save_game()

func complete_night() -> int:
    var next_night := mini(get_current_night() + 1, MAX_NIGHT)
    set_current_night(next_night)
    return next_night

func unlock_lore_log(log_id: String) -> void:
    var logs: Array = data.get("unlocked_lore_logs", [])
    if not logs.has(log_id):
        logs.append(log_id)
        data["unlocked_lore_logs"] = logs
        save_game()

func is_lore_unlocked(log_id: String) -> bool:
    var logs: Array = data.get("unlocked_lore_logs", [])
    return logs.has(log_id)

func get_unlocked_lore_logs() -> Array:
    return data.get("unlocked_lore_logs", []).duplicate()

func get_setting(key: String, fallback: Variant = null) -> Variant:
    var settings: Dictionary = data.get("settings", {})
    return settings.get(key, fallback)

func set_setting(key: String, value: Variant) -> void:
    var settings: Dictionary = data.get("settings", {})
    settings[key] = value
    data["settings"] = settings
    save_game()
