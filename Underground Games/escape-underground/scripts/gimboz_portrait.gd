class_name GimbozPortrait
extends Control

var config: Dictionary = {}
var hovered := false
var selected := false

func setup(character_config: Dictionary) -> void:
    config = character_config.duplicate(true)
    queue_redraw()

func set_state(is_hovered: bool, is_selected: bool) -> void:
    hovered = is_hovered
    selected = is_selected
    queue_redraw()

func _draw() -> void:
    if config.is_empty():
        return
    var w := size.x
    var h := size.y
    var body: Color = config.get("body", Color(0.3, 0.7, 0.35))
    var belly: Color = config.get("belly", Color(0.85, 0.92, 0.62))
    var accent: Color = config.get("accent", Color(0.9, 0.75, 0.2))
    var outfit := str(config.get("outfit", "none"))
    draw_circle(Vector2(w * 0.5, h * 0.52), minf(w, h) * 0.39, Color(0.02, 0.06, 0.03, 0.86))
    draw_circle(Vector2(w * 0.5, h * 0.52), minf(w, h) * 0.37, Color(0.06, 0.16, 0.085, 0.55))
    for i in 6:
        var a := TAU * float(i) / 6.0
        draw_circle(Vector2(w * 0.5 + cos(a) * w * 0.29, h * 0.52 + sin(a) * h * 0.28), 1.2, Color(accent.r, accent.g, accent.b, 0.32))
    if hovered:
        draw_circle(Vector2(w * 0.5, h * 0.52), minf(w, h) * 0.37, Color(accent.r, accent.g, accent.b, 0.08))

    var center := Vector2(w * 0.5, h * 0.55)
    _ellipse(center + Vector2(0, h * 0.16), Vector2(w * 0.30, h * 0.25), body.darkened(0.08))
    _ellipse(center + Vector2(0, 0), Vector2(w * 0.34, h * 0.32), body)
    _ellipse(center + Vector2(0, h * 0.085), Vector2(w * 0.20, h * 0.18), belly)

    var eye_y := center.y - h * 0.13
    var eye_r := Vector2(w * 0.13, h * 0.15)
    _ellipse(Vector2(center.x - w * 0.145, eye_y), eye_r, Color(0.97, 0.96, 0.84))
    _ellipse(Vector2(center.x + w * 0.145, eye_y), eye_r, Color(0.97, 0.96, 0.84))
    _ellipse(Vector2(center.x - w * 0.145, eye_y + h * 0.018), Vector2(w * 0.055, h * 0.08), Color(0.025, 0.035, 0.025))
    _ellipse(Vector2(center.x + w * 0.145, eye_y + h * 0.018), Vector2(w * 0.055, h * 0.08), Color(0.025, 0.035, 0.025))
    draw_circle(Vector2(center.x - w * 0.128, eye_y - h * 0.012), w * 0.015, Color(0.95, 1.0, 0.94, 0.9))
    draw_circle(Vector2(center.x + w * 0.162, eye_y - h * 0.012), w * 0.015, Color(0.95, 1.0, 0.94, 0.9))

    _ellipse(center + Vector2(0, h * 0.08), Vector2(w * 0.205, h * 0.052), Color(0.06, 0.10, 0.055))
    _ellipse(center + Vector2(0, h * 0.096), Vector2(w * 0.095, h * 0.019), Color(0.72, 0.35, 0.34))
    draw_circle(center + Vector2(-w * 0.065, h * 0.078), w * 0.008, Color(0.07, 0.11, 0.055))
    draw_circle(center + Vector2(w * 0.065, h * 0.078), w * 0.008, Color(0.07, 0.11, 0.055))
    draw_circle(center + Vector2(-w * 0.02, h * 0.13), w * 0.011, Color(0.10, 0.15, 0.08, 0.8))
    draw_circle(center + Vector2(w * 0.02, h * 0.13), w * 0.011, Color(0.10, 0.15, 0.08, 0.8))

    _draw_outfit(outfit, center, w, h, accent, body, belly)
    if selected:
        draw_arc(Vector2(w * 0.5, h * 0.52), minf(w, h) * 0.40, 0, TAU, 64, accent.lightened(0.2), 2.0, true)

func _draw_outfit(outfit: String, center: Vector2, w: float, h: float, accent: Color, _body: Color, _belly: Color) -> void:
    match outfit:
        "crown":
            var pts := PackedVector2Array([
                Vector2(center.x - w * 0.18, center.y - h * 0.35),
                Vector2(center.x - w * 0.12, center.y - h * 0.49),
                Vector2(center.x - w * 0.03, center.y - h * 0.37),
                Vector2(center.x + w * 0.06, center.y - h * 0.51),
                Vector2(center.x + w * 0.16, center.y - h * 0.35),
                Vector2(center.x - w * 0.18, center.y - h * 0.35)
            ])
            draw_colored_polygon(pts, accent)
            draw_polyline(pts, accent.lightened(0.25), 1.4)
        "tophat":
            var hat_brim := Rect2(center.x - w * 0.26, center.y - h * 0.355, w * 0.52, h * 0.035)
            var hat_crown := Rect2(center.x - w * 0.13, center.y - h * 0.52, w * 0.26, h * 0.19)
            draw_rect(hat_brim, Color(0.085, 0.095, 0.08))
            draw_rect(hat_crown, Color(0.105, 0.115, 0.10))
            draw_rect(hat_crown, Color(0.30, 0.38, 0.28, 0.8), false, 1.0)
            draw_rect(hat_brim, Color(0.30, 0.38, 0.28, 0.8), false, 1.0)
            draw_rect(Rect2(center.x - w * 0.135, center.y - h * 0.40, w * 0.27, h * 0.032), accent)
        "beanie":
            _ellipse(center + Vector2(0, -h * 0.25), Vector2(w * 0.235, h * 0.115), accent.darkened(0.25))
            draw_rect(Rect2(center.x - w * 0.24, center.y - h * 0.27, w * 0.48, h * 0.055), accent.darkened(0.42))
            draw_circle(center + Vector2(0, -h * 0.39), w * 0.035, accent.lightened(0.2))
        "headphones":
            draw_arc(center + Vector2(0, -h * 0.12), w * 0.29, PI, TAU, 32, Color(0.045, 0.055, 0.05), 5.0, true)
            draw_circle(center + Vector2(-w * 0.29, -h * 0.10), w * 0.06, accent)
            draw_circle(center + Vector2(w * 0.29, -h * 0.10), w * 0.06, accent)
        "visor":
            draw_rect(Rect2(center.x - w * 0.23, center.y - h * 0.20, w * 0.46, h * 0.062), Color(0.10, 0.45, 0.43, 0.75))
            draw_rect(Rect2(center.x - w * 0.19, center.y - h * 0.192, w * 0.38, h * 0.014), Color(0.65, 1.0, 0.86, 0.85))
        "hood":
            draw_arc(center + Vector2(0, -h * 0.12), w * 0.30, PI * 0.80, PI * 2.20, 48, accent.darkened(0.58), w * 0.095, true)
            draw_colored_polygon(PackedVector2Array([
                Vector2(center.x - w * 0.10, center.y - h * 0.34),
                Vector2(center.x, center.y - h * 0.46),
                Vector2(center.x + w * 0.10, center.y - h * 0.34)
            ]), accent.darkened(0.58))
        "suit":
            draw_rect(Rect2(center.x - w * 0.19, center.y + h * 0.02, w * 0.38, h * 0.16), Color(0.055, 0.07, 0.055))
            draw_colored_polygon(PackedVector2Array([Vector2(center.x, center.y + h * 0.02), Vector2(center.x - w * 0.06, center.y + h * 0.15), Vector2(center.x + w * 0.06, center.y + h * 0.15)]), Color(0.86, 0.87, 0.78))
            draw_rect(Rect2(center.x - w * 0.018, center.y + h * 0.06, w * 0.036, h * 0.10), accent)
        "chain":
            for i in 7:
                var a := lerpf(-1.0, 1.0, float(i) / 6.0)
                draw_circle(center + Vector2(sin(a) * w * 0.22, h * 0.07 - cos(a) * h * 0.02), w * 0.014, accent)
            draw_arc(center + Vector2(0, h * 0.13), w * 0.09, 0, TAU, 24, accent, 2.0, true)
        "warden":
            draw_rect(Rect2(center.x - w * 0.24, center.y - h * 0.33, w * 0.48, h * 0.06), Color(0.04, 0.08, 0.05))
            draw_rect(Rect2(center.x - w * 0.13, center.y - h * 0.37, w * 0.26, h * 0.06), Color(0.04, 0.08, 0.05))
            draw_circle(center + Vector2(0, h * 0.08), w * 0.025, accent)
        "bandana":
            draw_rect(Rect2(center.x - w * 0.27, center.y - h * 0.255, w * 0.54, h * 0.045), accent.darkened(0.2))
            draw_colored_polygon(PackedVector2Array([Vector2(center.x + w * 0.22, center.y - h * 0.22), Vector2(center.x + w * 0.34, center.y - h * 0.12), Vector2(center.x + w * 0.23, center.y - h * 0.08)]), accent.darkened(0.32))
        "medal":
            draw_line(Vector2(center.x - w * 0.04, center.y + h * 0.02), Vector2(center.x - w * 0.08, center.y + h * 0.17), accent, 2.0)
            draw_circle(center + Vector2(-w * 0.08, h * 0.18), w * 0.035, accent)

func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
    var points := PackedVector2Array()
    for i in 32:
        var a := TAU * float(i) / 32.0
        points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
    draw_colored_polygon(points, color)
