
extends "res://scripts/roguelike/expedition_paper.gd"


func _ready() -> void:
	name = "ActIntro"
	build_sheet()


func play(act_number: int, terrain_name: String, terrain_forecast: PackedStringArray) -> void:
	var shade := sheet.get_parent() as ColorRect
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(center)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	center.add_child(stack)
	var act_label := ink_label(stack, "第 %d 层" % act_number, 31)
	act_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var area := ink_label(stack, terrain_name, 49)
	area.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not terrain_forecast.is_empty():
		var preview := ink_label(stack, "\n".join(terrain_forecast), 21)
		preview.name = "TerrainForecast"
		preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	shade.modulate.a = 0.0
	var final_top := sheet.offset_top
	var final_bottom := sheet.offset_bottom
	sheet.offset_top = final_top + 22.0
	sheet.offset_bottom = final_bottom + 22.0
	var arrival := create_tween().set_ignore_time_scale(true)
	arrival.tween_property(shade, "modulate:a", 1.0, 0.25)
	arrival.parallel().tween_property(sheet, "offset_top", final_top, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	arrival.parallel().tween_property(sheet, "offset_bottom", final_bottom, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	arrival.tween_interval(1.60 if terrain_forecast.size() > 1 else 0.60)
	arrival.tween_property(shade, "modulate:a", 0.0, 0.23)
	await arrival.finished
	submitted.emit(null)
