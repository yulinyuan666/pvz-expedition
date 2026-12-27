extends "res://scripts/roguelike/run_panel.gd"

const PARCHMENT := preload("res://scripts/roguelike/route_parchment.gdshader")
const INK := Color("#503927")
const ROUTE_INK := Color("#3e7564")
const FIELD_INK := Color("#8a7054")

var sheet: Panel


func build_sheet(content_ratio := 1.0) -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color("#2d251e")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet = Panel.new()
	sheet.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	shade.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 49
	sheet.offset_top = 15
	sheet.offset_right = -49
	sheet.offset_bottom = -15

	var paper := ColorRect.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := ShaderMaterial.new()
	surface.shader = PARCHMENT
	paper.material = surface
	sheet.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outline := Control.new()
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(outline)
	outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outline.draw.connect(draw_frame.bind(outline))

	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	sheet.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.anchor_right = content_ratio
	box.offset_left = 38
	box.offset_right = -38
	box.offset_top = 18
	box.offset_bottom = -17


func build_route_sheet() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var wood := ColorRect.new()
	var grain := ShaderMaterial.new()
	grain.shader = preload("res://scripts/roguelike/route_wood.gdshader")
	wood.material = grain
	add_child(wood)
	wood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet = Panel.new()
	var paper := paper_style(Color("#f6e7c9"), Color("#805639"), 0)
	paper.set_border_width_all(3)
	paper.shadow_size = 4
	paper.shadow_offset = Vector2(0, 2)
	sheet.add_theme_stylebox_override("panel", paper)
	wood.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 36
	sheet.offset_right = -36
	sheet.offset_top = 20
	sheet.offset_bottom = -20
	box = VBoxContainer.new()
	sheet.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 26
	box.offset_right = -26
	box.offset_top = 11
	box.offset_bottom = -18
	box.add_theme_constant_override("separation", 12)


func route_title(parent: Control, caption: String) -> HBoxContainer:
	var band := PanelContainer.new()
	var brown := paper_style(Color("#92633e"), Color("#805639"), 7)
	brown.set_corner_radius_all(0)
	band.add_theme_stylebox_override("panel", brown)
	parent.add_child(band)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 15)
	band.add_child(row)
	var heading_label := ink_label(row, caption, 23)
	heading_label.add_theme_color_override("font_color", Color("#fff2d9"))
	heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


func ink_label(parent: Control, value: String, font_size: int) -> Label:
	var label := line(parent, value, font_size, INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func style_scrollbar(bar: VScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", paper_style(Color("#d3ba8f"), Color("#a3855c"), 4))
	for state in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		bar.add_theme_stylebox_override(state, paper_style(Color("#987551"), INK, 4))


func style_paper_button(target: Button) -> void:
	target.add_theme_color_override("font_color", INK)
	target.add_theme_color_override("font_disabled_color", Color("#624831"))
	target.add_theme_color_override("font_hover_color", INK)
	target.add_theme_color_override("font_focus_color", INK)
	target.add_theme_color_override("font_pressed_color", INK)
	target.add_theme_stylebox_override("normal", paper_style(Color("#e5cfa5"), FIELD_INK, 4))
	target.add_theme_stylebox_override("hover", paper_style(Color("#f0dab1"), INK, 4))
	target.add_theme_stylebox_override("pressed", paper_style(Color("#d4b184"), INK, 4))
	target.add_theme_stylebox_override("focus", paper_style(Color.TRANSPARENT, ROUTE_INK, 4))


func paper_style(fill: Color, edge: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, margin)
	return style


func draw_frame(frame: Control) -> void:
	var w := frame.size.x
	var h := frame.size.y
	frame.draw_polyline(PackedVector2Array([
		Vector2(9, 13), Vector2(14, 8), Vector2(w * 0.4, 9), Vector2(w - 12, 7), Vector2(w - 8, 13),
		Vector2(w - 10, h * 0.55), Vector2(w - 8, h - 13), Vector2(w - 14, h - 8),
		Vector2(w * 0.63, h - 10), Vector2(14, h - 7), Vector2(8, h - 13), Vector2(10, h * 0.51), Vector2(9, 13),
	]), FIELD_INK, 1.65, true)

func route_back(header: HBoxContainer, action: Callable) -> Button:
	var back := button(header, "← 返回", action, 29)
	style_paper_button(back)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	back.custom_minimum_size.x = 88
	return back


func route_resources(header: HBoxContainer) -> Label:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(92, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", paper_style(Color("#e3cda5"), INK, 1))
	bar.add_theme_stylebox_override("fill", paper_style(Color("#ac392d"), Color("#ac392d"), 0))
	header.add_child(bar)
	var hp := ink_label(header, "", 15)
	hp.custom_minimum_size.x = 86
	hp.add_theme_color_override("font_color", Color("#fff2d9"))
	var coin := TextureRect.new()
	coin.texture = preload("res://assets/reanim/coin_silver_dollar.png")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.custom_minimum_size = Vector2(19, 19)
	header.add_child(coin)
	var silver := ink_label(header, "", 15)
	silver.custom_minimum_size.x = 46
	silver.add_theme_color_override("font_color", Color("#fff2d9"))
	silver.set_meta("health_bar", bar)
	silver.set_meta("health_text", hp)
	update_resources(silver)
	return silver


func reserve_back_space(header: HBoxContainer) -> void:
	var margin := Control.new()
	margin.custom_minimum_size.x = 88
	header.add_child(margin)


func update_resources(silver: Label) -> void:
	var data := RoguelikeRun.run_data
	if data == null:
		return
	var bar: ProgressBar = silver.get_meta("health_bar")
	var hp: Label = silver.get_meta("health_text")
	bar.max_value = data.max_health
	bar.value = data.health
	hp.text = "生命 %d/%d" % [data.health, data.max_health]
	silver.text = str(data.silver)
