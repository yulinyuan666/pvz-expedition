extends PanelContainer

const COIN_ICON := preload("res://assets/reanim/coin_silver_dollar.png")
const UI_THEME := preload("res://data/PVZ_theme.tres")
var caption := "银币"
var use_frame := true
var icon_texture: Texture2D = COIN_ICON
var amount_label: Label
var coin_icon: TextureRect
var amount_tween: Tween
var displayed := 0

func _ready() -> void:
	theme = UI_THEME
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame: StyleBox = StyleBoxEmpty.new()
	if use_frame:
		frame = UI_THEME.get_stylebox("panel", "PanelContainerButtonBG").duplicate()
		for side in [SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT]:
			frame.set_content_margin(side, 7)
	add_theme_stylebox_override("panel", frame)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	if icon_texture != null:
		coin_icon = TextureRect.new()
		coin_icon.texture = icon_texture
		coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin_icon.custom_minimum_size = Vector2(23, 24)
		coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(coin_icon)
	amount_label = Label.new()
	amount_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	amount_label.add_theme_color_override("font_color", Color("#f1f6ff"))
	amount_label.add_theme_color_override("font_outline_color", Color("#18151e"))
	amount_label.add_theme_constant_override("outline_size", 4)
	amount_label.add_theme_font_size_override("font_size", 19)
	amount_label.add_theme_font_override("font", preload("uid://dqb8lum530s2f"))
	row.add_child(amount_label)

func set_amount(amount: int, animate := false) -> void:
	if amount_tween != null:
		amount_tween.kill()
	if animate and amount > displayed:
		amount_tween = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		amount_tween.tween_method(update_display, float(displayed), float(amount), 0.32)
	else:
		update_display(amount)


func update_display(amount: float) -> void:
	displayed = roundi(amount)
	amount_label.text = "%s %d" % [caption, displayed]


func set_unlimited() -> void:
	if amount_tween != null:
		amount_tween.kill()
	amount_label.text = "无限银币"


func set_health(current: int, maximum: int) -> void:
	amount_label.text = "生命 %d/%d" % [current, maximum]
	amount_label.add_theme_color_override("font_color", Color("#ffd5c4") if current * 4 > maximum else Color("#ff9c82"))


func target() -> Vector2:
	return coin_icon.get_global_rect().get_center()
