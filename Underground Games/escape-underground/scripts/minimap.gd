class_name UndergroundMinimap
extends Control

var world: UndergroundWorld
var player: PlayerController
var relics: Array = []
var guards: Array = []
var exit_active := false
var exit_position := Vector3.ZERO
var explored: Dictionary = {}
var time := 0.0

const CELL_PX := 6.0
const RADIUS := 15

func _ready() -> void:
    clip_contents = true
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_context(underground: UndergroundWorld, player_ref: PlayerController, relic_list: Array, guard_list: Array) -> void:
    world = underground
    player = player_ref
    relics = relic_list
    guards = guard_list

func set_exit(active: bool, pos: Vector3) -> void:
    exit_active = active
    exit_position = pos

func _process(delta: float) -> void:
    time += delta
    if world and player:
        var pc := world.world_to_cell(player.global_position)
        for z in range(pc.y - 4, pc.y + 5):
            for x in range(pc.x - 4, pc.x + 5):
                var cell := Vector2i(x, z)
                if world.is_open_cell(cell):
                    explored[cell] = true
    queue_redraw()

func _draw() -> void:
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.008, 0.028, 0.013, 0.92)
    bg.border_color = Color(0.30, 0.78, 0.36, 0.75)
    bg.set_border_width_all(1)
    bg.set_corner_radius_all(10)
    draw_style_box(bg, Rect2(Vector2.ZERO, size))
    var font := ThemeDB.fallback_font
    draw_string(font, Vector2(8, 16), "UNDERGROUND MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.60, 1.0, 0.64, 0.95))
    draw_string(font, Vector2(size.x - 17, 16), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 1.0, 0.70, 0.98))
    if world == null or player == null:
        return
    var center := size * 0.5
    var player_cell := world.world_to_cell(player.global_position)
    for z in range(player_cell.y - RADIUS, player_cell.y + RADIUS + 1):
        for x in range(player_cell.x - RADIUS, player_cell.x + RADIUS + 1):
            var cell := Vector2i(x, z)
            if not world.is_open_cell(cell):
                continue
            var p := center + Vector2((x - player_cell.x) * CELL_PX, (z - player_cell.y) * CELL_PX)
            if p.x < -CELL_PX or p.y < -CELL_PX or p.x > size.x + CELL_PX or p.y > size.y + CELL_PX:
                continue
            var room_name := str(world.room_at.get(cell, "CORRIDOR"))
            var col := Color(0.13, 0.31, 0.17, 0.90)
            if room_name != "CORRIDOR":
                col = _room_color(room_name)
            draw_rect(Rect2(p - Vector2(CELL_PX * 0.43, CELL_PX * 0.43), Vector2(CELL_PX * 0.86, CELL_PX * 0.86)), col)
            if explored.has(cell):
                draw_rect(Rect2(p - Vector2(CELL_PX * 0.32, CELL_PX * 0.32), Vector2(CELL_PX * 0.64, CELL_PX * 0.64)), col.lightened(0.28))

    for relic in relics:
        if relic == null or not is_instance_valid(relic):
            continue
        var rel := _map_offset(relic.global_position, player.global_position)
        if rel.length() < size.x * 0.45:
            var pulse := 0.7 + sin(time * 4.0) * 0.3
            draw_circle(center + rel, 4.2, Color(0.55, 1.0, 0.38, pulse))
            draw_circle(center + rel, 2.0, Color(0.95, 0.85, 0.26, 1.0))
    for guard in guards:
        if guard == null or not is_instance_valid(guard):
            continue
        if not guard.active:
            continue
        var rel := _map_offset(guard.global_position, player.global_position)
        var dist: float = guard.global_position.distance_to(player.global_position)
        if rel.length() < size.x * 0.45 and (dist < 13.0 or guard.suspicion > 0.55):
            draw_circle(center + rel, 3.5, Color(1.0, 0.18, 0.13, 0.9))
    if exit_active:
        var rel := _map_offset(exit_position, player.global_position)
        if rel.length() > size.x * 0.44:
            rel = rel.normalized() * size.x * 0.43
        draw_circle(center + rel, 5.5 + sin(time * 3.0) * 1.1, Color(0.45, 1.0, 0.34, 0.45))
        draw_circle(center + rel, 3.0, Color(0.78, 1.0, 0.45, 1.0))

    var yaw := player.yaw
    var forward := Vector2(-sin(yaw), -cos(yaw))
    var side := Vector2(-forward.y, forward.x)
    var tip := center + forward * 11.0
    var left := center - forward * 5.0 - side * 6.0
    var right := center - forward * 5.0 + side * 6.0
    draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(0.84, 1.0, 0.55))
    draw_circle(center, 2.1, Color(0.03, 0.07, 0.035))


func _map_offset(world_pos: Vector3, player_pos: Vector3) -> Vector2:
    return Vector2((world_pos.x - player_pos.x) / UndergroundWorld.TILE * CELL_PX, (world_pos.z - player_pos.z) / UndergroundWorld.TILE * CELL_PX)

func _room_color(room_name: String) -> Color:
    match room_name:
        "POKER PIT":
            return Color(0.18, 0.58, 0.26, 0.95)
        "ONE-ARMED CHOIR":
            return Color(0.16, 0.52, 0.36, 0.95)
        "APE CHAPEL":
            return Color(0.56, 0.48, 0.14, 0.95)
        "RELIQUARY STORAGE":
            return Color(0.38, 0.42, 0.20, 0.95)
        "VELVET LOUNGE":
            return Color(0.50, 0.18, 0.24, 0.95)
        "MIDAS VAULT":
            return Color(0.60, 0.44, 0.13, 0.95)
        "UNDERGROUND CROSSING":
            return Color(0.21, 0.55, 0.34, 0.95)
        _:
            return Color(0.19, 0.46, 0.27, 0.95)
