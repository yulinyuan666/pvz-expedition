extends Label

const CUE := &"buzzer"
const DISPLAY_TIME := 0.7

var hide_tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_override("font", preload("uid://dqb8lum530s2f"))
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_color", Color("#fff2bd"))
	add_theme_color_override("font_outline_color", Color("#251a10"))
	add_theme_constant_override("outline_size", 5)


func reveal(duration := DISPLAY_TIME) -> void:
	if hide_tween != null:
		hide_tween.kill()
	show()
	hide_tween = create_tween().set_ignore_time_scale(true)
	hide_tween.tween_interval(duration)
	hide_tween.tween_callback(hide)
