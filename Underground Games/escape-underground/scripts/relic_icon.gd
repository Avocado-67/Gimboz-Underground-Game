class_name RelicIcon
extends Control

var kind := "midas"
var collected := false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(relic_kind: String, is_collected: bool) -> void:
    kind = relic_kind
    collected = is_collected
    queue_redraw()

func _draw() -> void:
    var c := size * 0.5
    var s := minf(size.x, size.y) * 0.5
    var base := Color(0.22, 0.30, 0.20, 0.88)
    var glow := Color(0.64, 1.0, 0.42, 1.0) if collected else Color(0.20, 0.42, 0.25, 0.9)
    var gold := Color(0.95, 0.73, 0.18, 1.0) if collected else Color(0.40, 0.37, 0.17, 0.9)
    draw_circle(c, s * 0.82, base)
    if collected:
        draw_circle(c, s * 0.72, Color(0.21, 0.62, 0.26, 0.28))
        draw_arc(c, s * 0.84, 0, TAU, 40, Color(0.55, 1.0, 0.45, 0.6), 1.2, true)
    match kind:
        "midas":
            var pts := PackedVector2Array([c + Vector2(0, -s * 0.50), c + Vector2(s * 0.38, s * 0.18), c + Vector2(-s * 0.38, s * 0.18)])
            draw_colored_polygon(pts, glow)
            draw_polyline(pts + PackedVector2Array([pts[0]]), gold, 1.4)
            draw_circle(c + Vector2(0, -s * 0.60), s * 0.13, gold)
            draw_arc(c + Vector2(0, -s * 0.42), s * 0.20, 0, TAU, 18, gold, 1.6, true)
        "runestone":
            draw_rect(Rect2(c + Vector2(-s * 0.31, -s * 0.48), Vector2(s * 0.62, s * 0.92)), Color(0.31, 0.35, 0.27))
            draw_line(c + Vector2(0, -s * 0.30), c + Vector2(0, s * 0.24), glow, 2.0)
            draw_line(c + Vector2(-s * 0.16, -s * 0.10), c + Vector2(s * 0.16, -s * 0.10), glow, 2.0)
            draw_line(c + Vector2(-s * 0.18, s * 0.30), c + Vector2(s * 0.18, s * 0.30), glow, 1.2)
        "token":
            draw_circle(c, s * 0.55, gold)
            draw_circle(c, s * 0.43, glow.darkened(0.08))
            draw_rect(Rect2(c + Vector2(-s * 0.11, -s * 0.03), Vector2(s * 0.22, s * 0.31)), gold)
            draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.17, -s * 0.02), c + Vector2(0, -s * 0.24), c + Vector2(s * 0.17, -s * 0.02)]), gold)
            draw_line(c + Vector2(0, -s * 0.24), c + Vector2(0, -s * 0.40), gold, 1.2)
    if collected:
        draw_circle(c + Vector2(s * 0.55, -s * 0.55), s * 0.16, Color(0.45, 1.0, 0.40))
        draw_polyline(PackedVector2Array([c + Vector2(s * 0.48, -s * 0.56), c + Vector2(s * 0.53, -s * 0.49), c + Vector2(s * 0.63, -s * 0.63)]), Color(0.03, 0.10, 0.03), 1.8)
