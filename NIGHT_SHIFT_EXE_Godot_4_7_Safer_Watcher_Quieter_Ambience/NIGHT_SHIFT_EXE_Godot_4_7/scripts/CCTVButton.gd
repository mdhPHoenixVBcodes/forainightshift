extends StaticBody3D
## Right-clickable physical controls belonging to one specific CCTV monitor.

@export_enum("Cycle Feed", "Report Anomaly") var action: int = 0

func get_interaction_prompt() -> String:
    var cctv := get_parent()
    if cctv != null and cctv.has_method("get_button_prompt"):
        return String(cctv.call("get_button_prompt", action))
    return "RIGHT CLICK TO USE CCTV CONTROL"

func interact(_actor: Node) -> void:
    var cctv := get_parent()
    if cctv == null:
        return
    if action == 0:
        cctv.call("cycle_feed")
    else:
        cctv.call("report_current_anomaly")
