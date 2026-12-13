class_name CompassBar
extends Control

var yaw := 0.0
var target_world: Vector3 = Vector3.ZERO
var target_active := false
var target_label := "RELIC"

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_heading(new_yaw: float, target: Vector3, active: bool, label: String = "RELIC") -> void:
    yaw = new_yaw
    target_world = target
    target_active = active
    target_label = label
    queue_redraw()

func _draw() -> void:
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.01, 0.025, 0.014, 0.62)
    bg.border_color = Color(0.22, 0.55, 0.29, 0.42)
    bg.set_border_width_all(1)
    bg.set_corner_radius_all(4)
    draw_style_box(bg, Rect2(Vector2.ZERO, size))
    var center_x := size.x * 0.5
    draw_line(Vector2(center_x, 4), Vector2(center_x, size.y - 4), Color(0.55, 1.0, 0.58, 0.85), 1.0)
    var font := ThemeDB.fallback_font
    var headings := [["N", 0.0], ["NE", PI * 0.25], ["E", PI * 0.5], ["SE", PI * 0.75], ["S", PI], ["SW", -PI * 0.75], ["W", -PI * 0.5], ["NW", -PI * 0.25]]
    for entry in headings:
        var delta := wrapf(float(entry[1]) - yaw, -PI, PI)
        var x := center_x + delta / 1.35 * size.x * 0.46
        if x < 8.0 or x > size.x - 8.0:
            continue
        var alpha := 1.0 - clampf(absf(x - center_x) / (size.x * 0.5), 0.0, 1.0) * 0.55
        var col := Color(0.65, 1.0, 0.65, alpha)
        var fs := 15 if str(entry[0]).length() == 1 else 10
        draw_string(font, Vector2(x - 8, size.y * 0.62), str(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
    if target_active:
        var _forward := Vector3(-sin(yaw), 0, -cos(yaw))
        var to_target := target_world - Vector3(0, 0, 0)
        var angle := atan2(-to_target.x, -to_target.z)
        var delta2 := wrapf(angle - yaw, -PI, PI)
        var tx := clampf(center_x + delta2 / 1.35 * size.x * 0.46, 10, size.x - 10)
        draw_colored_polygon(PackedVector2Array([Vector2(tx, size.y - 7), Vector2(tx - 4, size.y - 2), Vector2(tx + 4, size.y - 2)]), Color(0.65, 1.0, 0.28))
