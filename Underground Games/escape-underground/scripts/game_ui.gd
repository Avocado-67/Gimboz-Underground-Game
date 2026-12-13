class_name GameUI
extends CanvasLayer

signal start_requested(config: Dictionary)
signal retry_requested
signal roster_requested
signal resume_requested

var theme_font: SystemFont
var title_font: SystemFont
var ui_theme: Theme
var menu_root: Control
var hud_root: Control
var end_root: Control
var pause_root: Control
var roster_grid: GridContainer
var cards: Array[Button] = []
var card_portraits: Array[GimbozPortrait] = []
var selected_index := -1
var selected_config: Dictionary = {}
var selected_label: Label
var start_button: Button
var id_input: LineEdit
var id_button: Button
var inventory_icons: Dictionary = {}
var inventory_labels: Dictionary = {}
var compass: CompassBar
var minimap: UndergroundMinimap
var prompt_panel: PanelContainer
var prompt_label: Label
var alert_label: Label
var alert_panel: PanelContainer
var objective_label: Label
var toast_label: Label
var toast_time := 0.0
var threat_overlay: ColorRect
var crouch_label: Label
var title_group: Control
var time_best_label: Label
var end_title: Label
var end_subtitle: Label
var end_stats: Label
var menu_tween: Tween
var shimmer_time := 0.0

func _ready() -> void:
    layer = 30
    process_mode = Node.PROCESS_MODE_ALWAYS
    _build_theme()
    _build_menu()
    _build_hud()
    _build_pause()
    _build_end()
    show_menu()

func _build_theme() -> void:
    theme_font = SystemFont.new()
    theme_font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
    title_font = SystemFont.new()
    title_font.font_names = PackedStringArray(["Impact", "Arial Black", "Bahnschrift"])
    title_font.font_weight = 800
    var theme := Theme.new()
    theme.default_font = theme_font
    theme.default_font_size = 16
    theme.set_color("font_color", "Label", Color(0.82, 0.92, 0.80))
    theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
    theme.set_constant("shadow_offset_x", "Label", 1)
    theme.set_constant("shadow_offset_y", "Label", 1)
    theme.set_stylebox("panel", "PanelContainer", _panel_style(Color(0.012, 0.034, 0.018, 0.90), Color(0.22, 0.60, 0.28, 0.45), 8, 1))
    theme.set_stylebox("normal", "Button", _button_style(false, false))
    theme.set_stylebox("hover", "Button", _button_style(false, true))
    theme.set_stylebox("pressed", "Button", _button_style(true, false))
    theme.set_stylebox("disabled", "Button", _disabled_style())
    theme.set_color("font_color", "Button", Color(0.80, 0.94, 0.78))
    theme.set_color("font_hover_color", "Button", Color(0.98, 1.0, 0.90))
    theme.set_color("font_pressed_color", "Button", Color(0.55, 1.0, 0.58))
    theme.set_color("font_disabled_color", "Button", Color(0.38, 0.48, 0.38))
    theme.set_font_size("font_size", "Button", 15)
    theme.set_stylebox("normal", "LineEdit", _line_style(Color(0.02, 0.045, 0.025, 0.92), Color(0.20, 0.58, 0.28, 0.6)))
    theme.set_stylebox("focus", "LineEdit", _line_style(Color(0.03, 0.07, 0.035, 0.95), Color(0.40, 1.0, 0.46, 0.9)))
    theme.set_color("font_color", "LineEdit", Color(0.86, 0.98, 0.82))
    theme.set_color("font_placeholder_color", "LineEdit", Color(0.42, 0.62, 0.43))
    theme.set_font_size("font_size", "LineEdit", 15)
    ui_theme = theme

func _panel_style(bg: Color, border: Color, radius: int = 8, width: int = 1) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(width)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    return style

func _button_style(pressed: bool, hover: bool) -> StyleBoxFlat:
    var bg := Color(0.035, 0.10, 0.048, 0.96)
    var border := Color(0.23, 0.65, 0.30, 0.7)
    if hover:
        bg = Color(0.05, 0.17, 0.07, 0.98)
        border = Color(0.52, 1.0, 0.49, 0.95)
    if pressed:
        bg = Color(0.07, 0.24, 0.09, 1.0)
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(5)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _disabled_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.025, 0.05, 0.03, 0.7)
    style.border_color = Color(0.14, 0.22, 0.15, 0.55)
    style.set_border_width_all(1)
    style.set_corner_radius_all(5)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _line_style(bg: Color, border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(5)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    return style

func _full_rect(control: Control) -> void:
    control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(text: String, size: int, color: Color = Color(0.82, 0.92, 0.80)) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    return label

func _build_menu() -> void:
    menu_root = Control.new()
    menu_root.name = "Menu"
    menu_root.theme = ui_theme
    _full_rect(menu_root)
    add_child(menu_root)

    var shade := ColorRect.new()
    shade.color = Color(0.0, 0.006, 0.002, 0.59)
    _full_rect(shade)
    menu_root.add_child(shade)

    var side_tint := ColorRect.new()
    side_tint.color = Color(0.0, 0.025, 0.008, 0.62)
    side_tint.anchor_left = 0.0
    side_tint.anchor_right = 0.42
    side_tint.anchor_bottom = 1.0
    menu_root.add_child(side_tint)

    var scan := ColorRect.new()
    scan.color = Color(0.0, 0.08, 0.025, 0.08)
    scan.anchor_top = 0.18
    scan.anchor_bottom = 0.185
    scan.anchor_right = 1.0
    menu_root.add_child(scan)

    var margin := MarginContainer.new()
    _full_rect(margin)
    margin.add_theme_constant_override("margin_left", 46)
    margin.add_theme_constant_override("margin_right", 46)
    margin.add_theme_constant_override("margin_top", 34)
    margin.add_theme_constant_override("margin_bottom", 30)
    menu_root.add_child(margin)

    var columns := HBoxContainer.new()
    columns.add_theme_constant_override("separation", 38)
    margin.add_child(columns)

    var left := VBoxContainer.new()
    left.custom_minimum_size = Vector2(420, 0)
    left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    left.add_theme_constant_override("separation", 8)
    columns.add_child(left)

    var kicker := _label("APE CHURCH // GIMBOZ UNDERGROUND", 12, Color(0.38, 0.92, 0.47))
    kicker.add_theme_constant_override("outline_size", 3)
    left.add_child(kicker)

    var title := Label.new()
    title.text = "ESCAPE\nTHE\nUNDERGROUND"
    title.add_theme_font_override("font", title_font)
    title.add_theme_font_size_override("font_size", 71)
    title.add_theme_color_override("font_color", Color(0.83, 1.0, 0.72))
    title.add_theme_color_override("font_outline_color", Color(0.0, 0.09, 0.025))
    title.add_theme_constant_override("outline_size", 10)
    title.add_theme_constant_override("line_spacing", -17)
    left.add_child(title)

    var sub := _label("THREE RELICS. ONE WAY OUT. DO NOT GET CAUGHT.", 14, Color(0.55, 0.78, 0.54))
    left.add_child(sub)

    var rule := ColorRect.new()
    rule.custom_minimum_size = Vector2(0, 2)
    rule.color = Color(0.22, 0.68, 0.29, 0.7)
    left.add_child(rule)

    var brief := _label("The church basement has become a maze of card tables, broken\nslots, and watchful guards. Slip through the dark. Find the\nMidas Pendant, the Missionary Runestone, and the Ape Church\nToken. Return to the Narthex gate and escape.", 14, Color(0.65, 0.80, 0.62))
    brief.add_theme_constant_override("line_spacing", 4)
    left.add_child(brief)

    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    left.add_child(spacer)

    selected_label = _label("NO GIMBOZ SELECTED", 13, Color(0.44, 0.76, 0.45))
    left.add_child(selected_label)

    start_button = Button.new()
    start_button.text = "ENTER THE UNDERGROUND"
    start_button.custom_minimum_size = Vector2(0, 48)
    start_button.disabled = true
    start_button.add_theme_font_size_override("font_size", 17)
    start_button.pressed.connect(_on_start_pressed)
    left.add_child(start_button)

    var id_row := HBoxContainer.new()
    id_row.add_theme_constant_override("separation", 8)
    left.add_child(id_row)
    id_input = LineEdit.new()
    id_input.placeholder_text = "OR ENTER GIMBOZ ID 1-4444"
    id_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    id_input.max_length = 4
    id_input.text_submitted.connect(_on_id_submitted)
    id_row.add_child(id_input)
    id_button = Button.new()
    id_button.text = "PLAY ID"
    id_button.custom_minimum_size = Vector2(94, 0)
    id_button.pressed.connect(_on_id_pressed)
    id_row.add_child(id_button)

    var controls := _label("WASD move   |   CTRL crouch   |   SHIFT sprint   |   SPACE jump   |   E collect   |   ESC pause", 11, Color(0.42, 0.61, 0.43))
    left.add_child(controls)

    var right_panel := PanelContainer.new()
    right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.008, 0.026, 0.013, 0.84), Color(0.18, 0.52, 0.23, 0.42), 10, 1))
    columns.add_child(right_panel)

    var right_v := VBoxContainer.new()
    right_v.add_theme_constant_override("separation", 10)
    right_panel.add_child(right_v)

    var roster_head := HBoxContainer.new()
    right_v.add_child(roster_head)
    var roster_title := _label("CHOOSE YOUR GIMBOZ", 17, Color(0.80, 1.0, 0.76))
    roster_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    roster_head.add_child(roster_title)
    var roster_count := _label("9 CORE MEMBERS", 11, Color(0.40, 0.74, 0.43))
    roster_head.add_child(roster_count)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    right_v.add_child(scroll)
    roster_grid = GridContainer.new()
    roster_grid.columns = 3
    roster_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    roster_grid.add_theme_constant_override("h_separation", 10)
    roster_grid.add_theme_constant_override("v_separation", 10)
    scroll.add_child(roster_grid)
    var members := GimbozData.preset_configs()
    for i in members.size():
        _make_roster_card(i, members[i])

    var note := _label("Every GIMBOZ ID creates a unique body, outfit, and face. Select a core member or type your own.", 11, Color(0.43, 0.65, 0.44))
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    right_v.add_child(note)

func _make_roster_card(index: int, config: Dictionary) -> void:
    var button := Button.new()
    button.custom_minimum_size = Vector2(196, 146)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.text = ""
    button.pressed.connect(_on_card_pressed.bind(index))
    roster_grid.add_child(button)
    cards.append(button)
    var portrait := GimbozPortrait.new()
    portrait.setup(config)
    portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
    portrait.anchor_right = 1.0
    portrait.anchor_bottom = 1.0
    portrait.offset_left = 4
    portrait.offset_top = 2
    portrait.offset_right = -4
    portrait.offset_bottom = -31
    button.add_child(portrait)
    card_portraits.append(portrait)

    var name_label := Label.new()
    name_label.text = str(config["name"])
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    name_label.add_theme_font_size_override("font_size", 13)
    name_label.add_theme_color_override("font_color", Color(0.88, 1.0, 0.79))
    name_label.anchor_left = 0.0
    name_label.anchor_right = 1.0
    name_label.anchor_top = 1.0
    name_label.anchor_bottom = 1.0
    name_label.offset_top = -29
    name_label.offset_bottom = -11
    name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(name_label)
    var title_label := Label.new()
    title_label.text = str(config["title"])
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 9)
    title_label.add_theme_color_override("font_color", Color(0.39, 0.70, 0.42))
    title_label.anchor_left = 0.0
    title_label.anchor_right = 1.0
    title_label.anchor_top = 1.0
    title_label.anchor_bottom = 1.0
    title_label.offset_top = -12
    title_label.offset_bottom = 0
    title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(title_label)
    var id_label := Label.new()
    id_label.text = "#%d" % int(config.get("id", 0))
    id_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    id_label.add_theme_font_size_override("font_size", 9)
    id_label.add_theme_color_override("font_color", Color(0.42, 0.76, 0.44))
    id_label.anchor_left = 0.0
    id_label.anchor_right = 1.0
    id_label.offset_left = 5
    id_label.offset_right = -7
    id_label.offset_top = 5
    id_label.offset_bottom = 20
    id_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.add_child(id_label)
    button.mouse_entered.connect(_on_card_hover.bind(index, true))
    button.mouse_exited.connect(_on_card_hover.bind(index, false))

func _on_card_hover(index: int, hovered: bool) -> void:
    if index < card_portraits.size():
        card_portraits[index].set_state(hovered, index == selected_index)

func _on_card_pressed(index: int) -> void:
    var configs := GimbozData.preset_configs()
    _select_config(configs[index], index)

func _select_config(config: Dictionary, index: int = -2) -> void:
    selected_config = config.duplicate(true)
    selected_index = index
    for i in cards.size():
        var is_selected := i == selected_index
        var style := _card_style(is_selected, i == selected_index)
        cards[i].add_theme_stylebox_override("normal", style)
        cards[i].add_theme_stylebox_override("hover", style if is_selected else _card_style(false, true))
        card_portraits[i].set_state(false, is_selected)
    selected_label.text = "%s  //  %s" % [str(config.get("name", "GIMBOZ")), str(config.get("title", "UNDERGROUND"))]
    selected_label.add_theme_color_override("font_color", Color(0.65, 1.0, 0.58))
    start_button.disabled = false
    start_button.text = "ENTER AS %s" % str(config.get("name", "GIMBOZ"))
    start_button.grab_focus()

func _card_style(selected: bool, hover: bool) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.016, 0.048, 0.023, 0.94)
    style.border_color = Color(0.17, 0.39, 0.20, 0.65)
    if hover:
        style.bg_color = Color(0.025, 0.075, 0.034, 0.98)
        style.border_color = Color(0.40, 0.88, 0.45, 0.85)
    if selected:
        style.bg_color = Color(0.03, 0.105, 0.044, 1.0)
        style.border_color = Color(0.66, 1.0, 0.45, 1.0)
    style.set_border_width_all(2 if selected else 1)
    style.set_corner_radius_all(6)
    style.content_margin_left = 2
    style.content_margin_right = 2
    style.content_margin_top = 2
    style.content_margin_bottom = 2
    return style

func _on_id_pressed() -> void:
    _on_id_submitted(id_input.text)

func _on_id_submitted(text: String) -> void:
    var cleaned := text.strip_edges()
    if not cleaned.is_valid_int():
        selected_label.text = "THAT IS NOT A VALID GIMBOZ ID"
        selected_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
        return
    var raw := int(cleaned)
    if raw < 1 or raw > 4444:
        selected_label.text = "ID MUST BE BETWEEN 1 AND 4444"
        selected_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
        return
    var config := GimbozData.config_for_id(raw)
    _select_config(config, -1)
    _on_start_pressed()

func _on_start_pressed() -> void:
    if selected_config.is_empty():
        return
    start_requested.emit(selected_config.duplicate(true))
    show_hud()

func _build_hud() -> void:
    hud_root = Control.new()
    hud_root.name = "HUD"
    hud_root.theme = ui_theme
    _full_rect(hud_root)
    hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(hud_root)

    threat_overlay = ColorRect.new()
    threat_overlay.color = Color(0.65, 0.02, 0.02, 0.0)
    threat_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _full_rect(threat_overlay)
    hud_root.add_child(threat_overlay)

    var crosshair := Control.new()
    crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
    crosshair.anchor_left = 0.5
    crosshair.anchor_top = 0.5
    crosshair.anchor_right = 0.5
    crosshair.anchor_bottom = 0.5
    crosshair.offset_left = -5
    crosshair.offset_top = -5
    crosshair.offset_right = 5
    crosshair.offset_bottom = 5
    hud_root.add_child(crosshair)
    var dot := ColorRect.new()
    dot.color = Color(0.72, 1.0, 0.64, 0.75)
    dot.position = Vector2(4, 4)
    dot.size = Vector2(2, 2)
    dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    crosshair.add_child(dot)

    var inventory := PanelContainer.new()
    inventory.anchor_left = 0.0
    inventory.anchor_top = 0.0
    inventory.offset_left = 22
    inventory.offset_top = 20
    inventory.offset_right = 300
    inventory.offset_bottom = 188
    inventory.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_root.add_child(inventory)
    var inv_v := VBoxContainer.new()
    inv_v.add_theme_constant_override("separation", 4)
    inventory.add_child(inv_v)
    var inv_head := HBoxContainer.new()
    inv_v.add_child(inv_head)
    var inv_title := _label("RELICS", 14, Color(0.36, 0.96, 0.46))
    inv_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inv_head.add_child(inv_title)
    objective_label = _label("0 / 3", 14, Color(0.76, 1.0, 0.66))
    inv_head.add_child(objective_label)
    for kind in ["midas", "runestone", "token"]:
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 8)
        inv_v.add_child(row)
        var icon := RelicIcon.new()
        icon.custom_minimum_size = Vector2(43, 43)
        icon.setup(kind, false)
        row.add_child(icon)
        inventory_icons[kind] = icon
        var label := _label(_relic_title(kind), 12, Color(0.50, 0.64, 0.50))
        label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        row.add_child(label)
        inventory_labels[kind] = label

    compass = CompassBar.new()
    compass.anchor_left = 0.5
    compass.anchor_right = 0.5
    compass.offset_left = -195
    compass.offset_right = 195
    compass.offset_top = 20
    compass.offset_bottom = 62
    hud_root.add_child(compass)

    alert_panel = PanelContainer.new()
    alert_panel.anchor_left = 1.0
    alert_panel.anchor_right = 1.0
    alert_panel.offset_left = -220
    alert_panel.offset_right = -20
    alert_panel.offset_top = 20
    alert_panel.offset_bottom = 76
    alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_root.add_child(alert_panel)
    var alert_v := VBoxContainer.new()
    alert_panel.add_child(alert_v)
    var status_small := _label("GUARD STATUS", 9, Color(0.40, 0.64, 0.40))
    alert_v.add_child(status_small)
    alert_label = _label("UNSEEN", 20, Color(0.45, 1.0, 0.50))
    alert_v.add_child(alert_label)

    prompt_panel = PanelContainer.new()
    prompt_panel.anchor_left = 0.5
    prompt_panel.anchor_right = 0.5
    prompt_panel.anchor_top = 1.0
    prompt_panel.anchor_bottom = 1.0
    prompt_panel.offset_left = -230
    prompt_panel.offset_right = 230
    prompt_panel.offset_top = -118
    prompt_panel.offset_bottom = -56
    prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_root.add_child(prompt_panel)
    prompt_label = _label("[E]  TAKE RELIC", 15, Color(0.82, 1.0, 0.70))
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    prompt_panel.add_child(prompt_label)
    prompt_panel.visible = false

    crouch_label = _label("CROUCHED", 11, Color(0.34, 0.92, 0.48))
    crouch_label.anchor_left = 0.0
    crouch_label.anchor_top = 1.0
    crouch_label.anchor_bottom = 1.0
    crouch_label.offset_left = 24
    crouch_label.offset_top = -88
    crouch_label.offset_bottom = -72
    crouch_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_root.add_child(crouch_label)
    crouch_label.visible = false

    var control_hint := _label("WASD  MOVE     CTRL  CROUCH     SHIFT  SPRINT     SPACE  JUMP     E  COLLECT     ESC  PAUSE", 10, Color(0.34, 0.50, 0.35))
    control_hint.anchor_left = 0.0
    control_hint.anchor_top = 1.0
    control_hint.anchor_bottom = 1.0
    control_hint.offset_left = 24
    control_hint.offset_top = -36
    control_hint.offset_bottom = -18
    control_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_root.add_child(control_hint)

    minimap = UndergroundMinimap.new()
    minimap.anchor_left = 1.0
    minimap.anchor_right = 1.0
    minimap.anchor_top = 1.0
    minimap.anchor_bottom = 1.0
    minimap.offset_left = -225
    minimap.offset_top = -225
    minimap.offset_right = -20
    minimap.offset_bottom = -20
    hud_root.add_child(minimap)

    toast_label = _label("", 19, Color(0.82, 1.0, 0.65))
    toast_label.anchor_left = 0.5
    toast_label.anchor_right = 0.5
    toast_label.offset_left = -390
    toast_label.offset_right = 390
    toast_label.offset_top = 78
    toast_label.offset_bottom = 110
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.add_theme_color_override("font_outline_color", Color(0.0, 0.05, 0.01, 0.9))
    toast_label.add_theme_constant_override("outline_size", 6)
    toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_root.add_child(toast_label)

func _build_pause() -> void:
    pause_root = Control.new()
    pause_root.name = "Pause"
    pause_root.theme = ui_theme
    _full_rect(pause_root)
    add_child(pause_root)
    var shade := ColorRect.new()
    shade.color = Color(0.0, 0.01, 0.004, 0.76)
    _full_rect(shade)
    pause_root.add_child(shade)
    var center := CenterContainer.new()
    _full_rect(center)
    pause_root.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(430, 0)
    center.add_child(panel)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 12)
    panel.add_child(v)
    var title := _label("PAUSED", 40, Color(0.76, 1.0, 0.66))
    title.add_theme_font_override("font", title_font)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(title)
    var desc := _label("The Underground waits.", 13, Color(0.48, 0.70, 0.48))
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(desc)
    var resume := Button.new()
    resume.text = "RETURN TO THE MAZE"
    resume.custom_minimum_size = Vector2(0, 44)
    resume.pressed.connect(func(): resume_requested.emit())
    v.add_child(resume)
    var roster := Button.new()
    roster.text = "ABANDON RUN / CHANGE GIMBOZ"
    roster.custom_minimum_size = Vector2(0, 42)
    roster.pressed.connect(func(): roster_requested.emit())
    v.add_child(roster)
    pause_root.visible = false

func _build_end() -> void:
    end_root = Control.new()
    end_root.name = "EndScreen"
    end_root.theme = ui_theme
    _full_rect(end_root)
    add_child(end_root)
    var shade := ColorRect.new()
    shade.color = Color(0.0, 0.008, 0.003, 0.77)
    _full_rect(shade)
    end_root.add_child(shade)
    var center := CenterContainer.new()
    _full_rect(center)
    end_root.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(560, 0)
    center.add_child(panel)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 12)
    panel.add_child(v)
    end_title = Label.new()
    end_title.text = "CAUGHT"
    end_title.add_theme_font_override("font", title_font)
    end_title.add_theme_font_size_override("font_size", 60)
    end_title.add_theme_color_override("font_color", Color(1.0, 0.30, 0.22))
    end_title.add_theme_constant_override("outline_size", 10)
    end_title.add_theme_color_override("font_outline_color", Color(0.08, 0.0, 0.0))
    end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(end_title)
    end_subtitle = _label("The guards found you beneath the church.", 15, Color(0.70, 0.80, 0.68))
    end_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(end_subtitle)
    end_stats = _label("RELICS 0 / 3     TIME 00:00", 13, Color(0.46, 0.68, 0.47))
    end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(end_stats)
    var retry := Button.new()
    retry.text = "RUN IT AGAIN"
    retry.custom_minimum_size = Vector2(0, 46)
    retry.pressed.connect(func(): retry_requested.emit())
    v.add_child(retry)
    var roster := Button.new()
    roster.text = "CHANGE GIMBOZ"
    roster.custom_minimum_size = Vector2(0, 42)
    roster.pressed.connect(func(): roster_requested.emit())
    v.add_child(roster)
    end_root.visible = false

func show_menu() -> void:
    menu_root.visible = true
    hud_root.visible = false
    pause_root.visible = false
    end_root.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    get_tree().paused = false

func show_hud() -> void:
    menu_root.visible = false
    end_root.visible = false
    pause_root.visible = false
    hud_root.visible = true
    if minimap:
        minimap.queue_redraw()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_pause() -> void:
    pause_root.visible = true
    hud_root.visible = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    get_tree().paused = true

func hide_pause() -> void:
    pause_root.visible = false
    hud_root.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    get_tree().paused = false

func show_end(won: bool, stats: Dictionary) -> void:
    hud_root.visible = false
    pause_root.visible = false
    end_root.visible = true
    end_title.text = "ESCAPE SUCCESSFUL" if won else "CAUGHT"
    end_title.add_theme_font_size_override("font_size", 48 if won else 64)
    end_title.add_theme_color_override("font_color", Color(0.58, 1.0, 0.48) if won else Color(1.0, 0.30, 0.22))
    end_subtitle.text = "You surfaced beneath Ape Church with all three relics." if won else "The Underground keeps another Gimboz."
    end_stats.text = "RELICS %d / 3     TIME %s" % [int(stats.get("relics", 0)), str(stats.get("time", "00:00"))]
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    get_tree().paused = false

func set_inventory(collected: Dictionary) -> void:
    var count := 0
    for kind in ["midas", "runestone", "token"]:
        var is_collected := bool(collected.get(kind, false))
        if is_collected:
            count += 1
        if inventory_icons.has(kind):
            inventory_icons[kind].setup(kind, is_collected)
            inventory_labels[kind].add_theme_color_override("font_color", Color(0.75, 1.0, 0.62) if is_collected else Color(0.44, 0.56, 0.44))
            inventory_labels[kind].text = _relic_title(kind) + ("  FOUND" if is_collected else "  MISSING")
    objective_label.text = "%d / 3" % count

func _relic_title(kind: String) -> String:
    match kind:
        "midas":
            return "MIDAS PENDANT"
        "runestone":
            return "MISSIONARY STONE"
        "token":
            return "APE CHURCH TOKEN"
    return kind.to_upper()

func set_alert(level: float) -> void:
    if level >= 0.99:
        alert_label.text = "HUNTED"
        alert_label.add_theme_color_override("font_color", Color(1.0, 0.26, 0.18))
    elif level > 0.04:
        alert_label.text = "SUSPICIOUS"
        alert_label.add_theme_color_override("font_color", Color(0.96, 0.80, 0.25))
    else:
        alert_label.text = "UNSEEN"
        alert_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.50))
    threat_overlay.color.a = clampf((level - 0.32) * 0.16, 0.0, 0.13)

func set_prompt(text: String) -> void:
    prompt_panel.visible = not text.is_empty()
    prompt_label.text = text

func set_crouched(value: bool) -> void:
    crouch_label.visible = value

func show_toast(text: String, duration: float = 2.8) -> void:
    toast_label.text = text
    toast_time = duration

func set_objective(text: String) -> void:
    if objective_label:
        objective_label.text = text

func _process(delta: float) -> void:
    if hud_root and hud_root.visible:
        if toast_time > 0.0:
            toast_time -= delta
            toast_label.modulate.a = clampf(toast_time * 2.0, 0.0, 1.0)
        else:
            toast_label.modulate.a = 0.0
    shimmer_time += delta
