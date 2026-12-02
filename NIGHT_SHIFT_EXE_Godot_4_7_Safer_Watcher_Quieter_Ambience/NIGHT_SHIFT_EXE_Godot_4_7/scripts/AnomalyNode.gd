extends Node3D
## Reusable office prop that can switch between a normal and anomalous visual state.

@export_enum("PC Monitor", "Floating Chair", "Printer") var prop_kind: int = 0
@export var zone_id: String = "cubicle_farm"
@export var severity: int = 1
@export var blocks_patrol: bool = false

var is_active: bool = false
var _normal_visual: Node3D
var _anomaly_visual: Node3D
var _animation_time: float = 0.0
var _interaction_body: StaticBody3D

func _ready() -> void:
    add_to_group("anomaly_candidates")
    add_to_group("reportable_anomalies")
    if blocks_patrol:
        add_to_group("patrol_blocker")
    _build_visuals()
    _build_interaction_body()
    deactivate_anomaly()

func _build_visuals() -> void:
    _normal_visual = Node3D.new()
    _normal_visual.name = "NormalVisual"
    add_child(_normal_visual)
    _anomaly_visual = Node3D.new()
    _anomaly_visual.name = "AnomalyVisual"
    add_child(_anomaly_visual)

    var dark := _material(Color(0.09, 0.12, 0.16))
    var trim := _material(Color(0.24, 0.28, 0.33))
    var screen := _material(Color(0.025, 0.07, 0.09))
    var strange := _material(Color(0.95, 0.08, 0.42), true)
    var strange_white := _material(Color(0.88, 0.93, 1.0), true)

    if prop_kind == 0:
        _add_box(_normal_visual, Vector3(0.12, 0.48, 0.10), Vector3(0, 0.25, 0), trim)
        _add_box(_normal_visual, Vector3(0.78, 0.50, 0.10), Vector3(0, 0.62, 0), dark)
        _add_box(_normal_visual, Vector3(0.68, 0.39, 0.025), Vector3(0, 0.63, 0.06), screen)
        _add_box(_anomaly_visual, Vector3(0.82, 0.54, 0.10), Vector3(0, 1.05, 0), dark)
        _add_box(_anomaly_visual, Vector3(0.70, 0.42, 0.03), Vector3(0, 1.06, 0.06), strange)
        _add_box(_anomaly_visual, Vector3(0.06, 0.70, 0.03), Vector3(0.0, 1.06, 0.09), strange_white)
    elif prop_kind == 1:
        _add_box(_normal_visual, Vector3(0.68, 0.14, 0.62), Vector3(0, 0.55, 0), trim)
        _add_box(_normal_visual, Vector3(0.62, 0.68, 0.12), Vector3(0, 0.92, -0.22), dark)
        for x in [-0.24, 0.24]:
            for z in [-0.22, 0.22]:
                _add_box(_normal_visual, Vector3(0.07, 0.52, 0.07), Vector3(x, 0.28, z), trim)
        _add_box(_anomaly_visual, Vector3(0.70, 0.14, 0.62), Vector3(0, 1.10, 0), strange)
        _add_box(_anomaly_visual, Vector3(0.62, 0.68, 0.12), Vector3(0, 1.45, -0.22), dark)
        _add_box(_anomaly_visual, Vector3(0.05, 0.9, 0.05), Vector3(0.0, 0.70, 0.0), strange_white)
    else:
        _add_box(_normal_visual, Vector3(0.72, 0.72, 0.62), Vector3(0, 0.42, 0), trim)
        _add_box(_normal_visual, Vector3(0.54, 0.08, 0.45), Vector3(0, 0.79, 0), dark)
        _add_box(_anomaly_visual, Vector3(0.72, 0.72, 0.62), Vector3(0, 0.95, 0), strange)
        _add_box(_anomaly_visual, Vector3(0.54, 0.08, 0.45), Vector3(0, 1.32, 0), strange_white)
        _add_box(_anomaly_visual, Vector3(0.08, 1.0, 0.08), Vector3(0.0, 0.45, 0.0), strange)

    _normal_visual.visible = true
    _anomaly_visual.visible = false

func _material(color: Color, emissive: bool = false) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.78
    if emissive:
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = 1.4
    return material

func _add_box(parent: Node3D, size: Vector3, position: Vector3, material: Material) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)


func _build_interaction_body() -> void:
    # A separate layer-2 body is visible to the interaction ray but does not block player movement.
    _interaction_body = StaticBody3D.new()
    _interaction_body.name = "AnomalyInteractionBody"
    _interaction_body.collision_layer = 0
    _interaction_body.collision_mask = 0
    _interaction_body.position = Vector3(0.0, 0.85, 0.0)
    add_child(_interaction_body)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.55, 1.9, 1.45)
    collision.shape = shape
    _interaction_body.add_child(collision)

func get_interaction_prompt() -> String:
    if is_active:
        return "LEFT CLICK TO PURGE ANOMALY"
    return ""

func interact(_actor: Node) -> void:
    if purge():
        var hud := get_tree().get_first_node_in_group("game_hud")
        if hud != null:
            hud.call("show_message", "ANOMALY PURGED — REALITY STABILIZED.")
    else:
        var hud := get_tree().get_first_node_in_group("game_hud")
        if hud != null:
            hud.call("show_message", "This office object appears normal.")

func activate_anomaly() -> void:
    if is_active:
        return
    is_active = true
    _animation_time = 0.0
    _normal_visual.visible = false
    _anomaly_visual.visible = true
    if is_instance_valid(_interaction_body):
        _interaction_body.collision_layer = 2

func deactivate_anomaly() -> void:
    is_active = false
    if is_instance_valid(_interaction_body):
        _interaction_body.collision_layer = 0
    if is_instance_valid(_normal_visual):
        _normal_visual.visible = true
    if is_instance_valid(_anomaly_visual):
        _anomaly_visual.visible = false
    _animation_time = 0.0
    if is_instance_valid(_anomaly_visual):
        _anomaly_visual.position = Vector3.ZERO
        _anomaly_visual.rotation = Vector3.ZERO

func purge() -> bool:
    if not is_active:
        return false
    deactivate_anomaly()
    return true

func _process(delta: float) -> void:
    if not is_active or not is_instance_valid(_anomaly_visual):
        return
    _animation_time += delta
    _anomaly_visual.position.y = 0.12 + sin(_animation_time * 2.7) * 0.08
    _anomaly_visual.rotation.y = sin(_animation_time * 0.8) * 0.16
