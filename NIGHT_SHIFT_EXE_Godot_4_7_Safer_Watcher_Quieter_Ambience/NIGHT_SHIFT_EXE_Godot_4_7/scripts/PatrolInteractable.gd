extends StaticBody3D
## action 0 = side bypass door, action 1 = keycard terminal.

@export_enum("Open Bypass", "Scan Keycard") var action: int = 0

func get_interaction_prompt() -> String:
    var route := get_tree().get_first_node_in_group("looping_corridor")
    if route == null:
        return ""
    if route.has_method("get_interaction_prompt"):
        return String(route.call("get_interaction_prompt", action))
    return "RIGHT CLICK TO INTERACT"

func interact(actor: Node) -> void:
    var route := get_tree().get_first_node_in_group("looping_corridor")
    if route == null:
        return
    if action == 0:
        route.call("try_use_bypass", actor)
    else:
        route.call("scan_terminal", actor)
