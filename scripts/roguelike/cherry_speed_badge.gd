extends PanelContainer

const RunPanel = preload("res://scripts/roguelike/run_panel.gd")
const CHERRY_ICON := preload("res://assets/reanim/CherryBomb_left1.png")
var timer: Timer
var countdown: Label
var displayed_seconds := -1


func _ready() -> void:
	name = "CherrySpeedBadge"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := RunPanel.ORIGINAL_THEME.get_stylebox("panel", "PanelContainerButtonBG").duplicate() as StyleBoxTexture
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		frame.set_content_margin(side, 5)
	add_theme_stylebox_override("panel", frame)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var icon := TextureRect.new()
	icon.texture = CHERRY_ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(20, 18)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	countdown = Label.new()
	countdown.add_theme_font_override("font", RunPanel.EXPEDITION_FONT)
	countdown.add_theme_font_size_override("font_size", 15)
	countdown.add_theme_color_override("font_color", Color("#ffedc4"))
	countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(countdown)


func _process(_delta: float) -> void:
	visible = is_instance_valid(timer) and not timer.is_stopped()
	if visible:
		var seconds := ceili(timer.time_left)
		if seconds != displayed_seconds:
			displayed_seconds = seconds
			countdown.text = "%d 秒" % seconds
