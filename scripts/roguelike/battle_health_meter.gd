extends Control

var health := -1
var max_health := 1
var loss_edge := 0.0
var loss: Tween
var readout: Label
var damage_readout: Label


func _ready() -> void:
	custom_minimum_size = Vector2(168, 26)
	mouse_filter = MOUSE_FILTER_IGNORE
	readout = Label.new()
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	readout.mouse_filter = MOUSE_FILTER_IGNORE
	readout.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	readout.add_theme_font_size_override("font_size", 14)
	readout.add_theme_color_override("font_outline_color", Color("#291a17"))
	readout.add_theme_constant_override("outline_size", 5)
	add_child(readout)
	readout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	damage_readout = Label.new()
	damage_readout.mouse_filter = MOUSE_FILTER_IGNORE
	damage_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_readout.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	damage_readout.add_theme_font_size_override("font_size", 14)
	damage_readout.add_theme_color_override("font_color", Color("#ffc396"))
	damage_readout.add_theme_color_override("font_outline_color", Color("#291a17"))
	damage_readout.add_theme_constant_override("outline_size", 5)
	add_child(damage_readout)
	damage_readout.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	damage_readout.hide()


func set_health(value: int, maximum: int) -> void:
	if loss != null:
		loss.kill()
	if health >= 0 and value < health:
		loss_edge = maxf(loss_edge, health)
		damage_readout.text = "-%d" % (health - value)
		damage_readout.modulate.a = 1.0
		damage_readout.show()
		loss = create_tween().set_ignore_time_scale(true)
		loss.tween_interval(0.17)
		loss.tween_method(update_loss_edge, loss_edge, float(value), 0.35)
		loss.parallel().tween_property(damage_readout, "modulate:a", 0.0, 0.35)
		loss.tween_callback(damage_readout.hide)
	else:
		loss_edge = value
		damage_readout.hide()
	health = value
	max_health = maxi(1, maximum)
	readout.text = "生命 %d / %d" % [health, max_health]
	queue_redraw()


func update_loss_edge(value: float) -> void:
	loss_edge = value
	queue_redraw()


func _draw() -> void:
	var track := Rect2(Vector2(5, 4), Vector2(size.x - 10, size.y - 8))
	draw_style_box(capsule(Color("#423538"), Color("#655045"), 2, 14), track.grow(3))
	draw_style_box(capsule(Color("#34262c"), Color("#21171c"), 1, 12), track)
	var inner := track.grow(-2)
	var fill := inner.size.x * clampf(float(health) / max_health, 0.0, 1.0)
	var trailing := inner.size.x * clampf(loss_edge / max_health, 0.0, 1.0)
	if trailing > fill:
		draw_fill(inner, trailing, Color("#ff835a"))
	if fill > 0.0:
		draw_fill(inner, fill, Color("#a64849"))
		var highlight := Rect2(inner.position + Vector2(1, 1), Vector2(maxf(0, fill - 2), 7))
		draw_fill(highlight, highlight.size.x, Color("#c65d52"))
	for point in range(5, max_health, 5):
		var x := inner.position.x + inner.size.x * float(point) / max_health
		var major := point % 25 == 0
		draw_line(Vector2(x, inner.position.y + 1), Vector2(x, inner.position.y + (6 if major else 3)),
			Color("#e8d3a6") if major else Color("#e1cbb275"), 1)


func draw_fill(area: Rect2, width: float, tint: Color) -> void:
	if width <= 0:
		return
	var shape := capsule(tint, Color.TRANSPARENT, 0, 0)
	var radius := floori(minf(area.size.y * 0.5, width * 0.5))
	shape.corner_radius_top_left = radius
	shape.corner_radius_bottom_left = radius
	if width >= area.size.x - 0.5:
		shape.corner_radius_top_right = radius
		shape.corner_radius_bottom_right = radius
	draw_style_box(shape, Rect2(area.position, Vector2(width, area.size.y)))


func capsule(fill: Color, edge: Color, border: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	return style
