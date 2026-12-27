
extends PanelContainer

const FONT := preload("uid://dqb8lum530s2f")
const COIN := preload("res://assets/reanim/coin_silver_dollar.png")
const TOOL_ICONS := {
	"map": preload("res://assets/image/zombie_note/ZombieNoteSmall.png"),
	"plants": preload("res://assets/image/ui/ui_start_menu/SelectorScreen_Almanac.png"),
	"grafts": preload("res://assets/image/ui/expedition/route_graft_book.png"),
}
const INK := Color("#4c3a2a")
const MUTED := Color("#7d6b54")
const BORDER := Color("#a68f68")
const HEALTH_RED := Color("#a32f29")

signal map_pressed
signal plants_pressed
signal grafts_pressed
signal menu_pressed

var time_text: Label
var clock: Callable
var elapsed_displayed := -1


func _ready() -> void:
	name = "ExpeditionHeader"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())


func populate(chapter: String, health: int, max_health: int, silver: int, terrain_forecast: String,
		plants: int, get_time: Callable, show_tools := true, show_grafts := false) -> void:
	clock = get_time
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 3)
	add_child(content)

	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.custom_minimum_size.y = 31
	content.add_child(title_row)
	var plank := PanelContainer.new()
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color("#93633f")
	rail.border_color = Color("#68452e")
	rail.set_border_width_all(1)
	rail.content_margin_left = 9
	rail.content_margin_right = 9
	plank.add_theme_stylebox_override("panel", rail)
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(plank)
	content.move_child(plank, 0)
	title_row.reparent(plank, false)
	caption(title_row, chapter, 21, Color("#fff3d9"))
	var forecast := caption(title_row, terrain_forecast, 15, Color("#f9e6c3"))
	forecast.name = "NextTerrain"
	forecast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	forecast.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var divider := ColorRect.new()
	divider.color = BORDER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.custom_minimum_size.y = 1
	content.add_child(divider)

	var status := HBoxContainer.new()
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_constant_override("separation", 10)
	content.add_child(status)
	var reserve := HBoxContainer.new()
	reserve.name = "ExpeditionHealth"
	reserve.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reserve.add_theme_constant_override("separation", 7)
	status.add_child(reserve)
	caption(reserve, "生命", 14, MUTED)
	var track := Control.new()
	track.name = "ExpeditionHealthBar"
	track.custom_minimum_size.x = 85.5
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reserve.add_child(track)
	track.draw.connect(draw_health.bind(track, health, max_health))
	caption(reserve, "%d/%d" % [health, max_health], 15)

	var silver_group := HBoxContainer.new()
	silver_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	silver_group.add_theme_constant_override("separation", 4)
	status.add_child(silver_group)
	var coin := TextureRect.new()
	coin.texture = COIN
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size.x = 17
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	silver_group.add_child(coin)
	caption(silver_group, str(silver), 15)

	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(space)
	time_text = caption(status, "00:00", 15, MUTED)
	time_text.name = "RunClock"
	time_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_text.tooltip_text = "本局游玩时间"
	time_text.mouse_filter = Control.MOUSE_FILTER_PASS
	if show_tools:
		tool(status, "RouteMapButton", "查看地图", "map", map_pressed.emit, true)
		tool(status, "RoutePlantsButton", "查看植物（%d 种）" % plants, "plants", plants_pressed.emit)
		if show_grafts:
			tool(status, "RouteGraftsButton", "嫁接", "grafts", grafts_pressed.emit)
		tool(status, "RouteMenuButton", "菜单", "menu", menu_pressed.emit)
	update_clock()

func _process(_delta: float) -> void:
	if is_instance_valid(time_text):
		update_clock()


func update_clock() -> void:
	var elapsed := int(clock.call()) if clock.is_valid() else 0
	if elapsed == elapsed_displayed:
		return
	elapsed_displayed = elapsed
	@warning_ignore("integer_division")
	time_text.text = "%02d:%02d" % [elapsed / 60, elapsed % 60]


func caption(parent: Control, words: String, point_size: int, color := INK) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func draw_health(track: Control, health: int, max_health: int) -> void:
	var y := track.size.y * 0.5 - 5.0
	var bed := Rect2(0, y, track.size.x, 10)
	track.draw_rect(bed, Color("#d9c49f"))
	track.draw_rect(bed, BORDER, false)
	var ratio := clampf(float(health) / maxi(1, max_health), 0.0, 1.0)
	if ratio > 0.0:
		track.draw_rect(Rect2(2, y + 2, (track.size.x - 4.0) * ratio, 6.0), HEALTH_RED)


func tool(parent: Control, id: String, label: String, glyph: String, action: Callable, highlighted := false) -> void:
	var button := Button.new()
	button.name = id
	button.accessibility_name = label
	button.tooltip_text = label
	button.custom_minimum_size = Vector2(34, 25)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", panel_skin(Color("#e7d3ad") if highlighted else Color("#f3e5c6"), BORDER))
	button.add_theme_stylebox_override("hover", panel_skin(Color("#f8edcf"), MUTED))
	button.add_theme_stylebox_override("pressed", panel_skin(Color("#dec79e"), BORDER))
	button.add_theme_stylebox_override("focus", panel_skin(Color.TRANSPARENT, Color("#406350")))
	if TOOL_ICONS.has(glyph):
		button.custom_minimum_size = Vector2(44, 31)
		button.icon = TOOL_ICONS[glyph]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", 43)
		var no_fill := StyleBoxEmpty.new()
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, no_fill)
		button.add_theme_color_override("icon_hover_color", Color("#fff0cd"))
		button.add_theme_color_override("icon_pressed_color", Color("#cdb98d"))
	else:
		button.draw.connect(draw_menu.bind(button))
	parent.add_child(button)
	button.pressed.connect(action)
	SoundManager.connect_ui_click(button, &"tap")


func panel_skin(fill: Color, rim: Color) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = fill
	skin.border_color = rim
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(4)

	return skin


func draw_menu(button: Button) -> void:
	var center := button.size * 0.5
	for y in [-6.0, 0.0, 6.0]:
		button.draw_line(center + Vector2(-10, y), center + Vector2(10, y), INK, 2.0, true)
