extends Label
## Draws navigation arrows with vector lines so Web builds never depend on arrow font glyphs.

var direction: String = "forward"
var status: String = "normal"

func set_direction(value: String) -> void:
    direction = value
    queue_redraw()

func set_status(value: String) -> void:
    status = value
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    var color := Color(0.28, 0.88, 1.0, 0.98)
    if status == "blocked":
        color = Color(1.0, 0.25, 0.20, 1.0)
    elif status == "complete":
        color = Color(0.35, 1.0, 0.58, 1.0)
    var width := 4.0
    var points: PackedVector2Array
    match direction:
        "left":
            points = PackedVector2Array([center + Vector2(12, -13), center + Vector2(-3, 0), center + Vector2(12, 13)])
            draw_line(center + Vector2(15, 0), center + Vector2(-5, 0), color, width, true)
        "right":
            points = PackedVector2Array([center + Vector2(-12, -13), center + Vector2(3, 0), center + Vector2(-12, 13)])
            draw_line(center + Vector2(-15, 0), center + Vector2(5, 0), color, width, true)
        "back":
            points = PackedVector2Array([center + Vector2(-13, -7), center + Vector2(0, 9), center + Vector2(13, -7)])
            draw_line(center + Vector2(0, -16), center + Vector2(0, 7), color, width, true)
        "arrived":
            draw_arc(center, 10.0, 0.0, TAU, 32, color, width, true)
            draw_circle(center, 3.0, color)
            return
        _:
            points = PackedVector2Array([center + Vector2(-13, 7), center + Vector2(0, -9), center + Vector2(13, 7)])
            draw_line(center + Vector2(0, 15), center + Vector2(0, -10), color, width, true)
    draw_polyline(points, color, width, true)
