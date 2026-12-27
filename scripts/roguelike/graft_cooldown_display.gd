extends Node2D

const Grafts := preload("res://scripts/roguelike/expedition_grafts.gd")
const Visual := preload("res://scripts/roguelike/expedition_graft_visual.gd")
const FONT := preload("uid://dqb8lum530s2f")
const CHIP_SIZE := Vector2(24, 25)
const GAP := 2.0
const COLUMNS := 3
const INK := Color("#fff2c4")

var entries: Array[Dictionary] = []
var panel: StyleBoxFlat


func _ready() -> void:
	name = "GraftCooldownDisplay"
	z_as_relative = false
	z_index = 740
	position = Vector2(0, 6)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	panel = StyleBoxFlat.new()
	panel.bg_color = Color("#24221ee8")
	panel.border_color = Color("#a39768")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(3)


func refresh(grafts: Array[Dictionary], speed: float) -> void:
	var next: Array[Dictionary] = []
	for graft: Dictionary in grafts:
		var seconds := 0.0
		if Grafts.COOLDOWNS.has(graft.id):
			seconds = graft.cooldown
		elif graft.period > 0.0:
			seconds = (graft.period - graft.elapsed) / maxf(speed, 0.01)
		else:
			continue
		var text := "就绪"
		if seconds >= 10.0:
			text = "%d秒" % ceili(seconds)
		elif seconds > 0.0:
			text = "%.1f秒" % (ceilf(seconds * 10.0) / 10.0)
		next.append({"id": graft.id, "text": text})
	if next != entries:
		entries = next
		queue_redraw()


func _draw() -> void:
	for index in entries.size():
		var column := index % COLUMNS
		@warning_ignore("integer_division")
		var row := index / COLUMNS
		var row_size := mini(COLUMNS, entries.size() - row * COLUMNS)
		var width := row_size * CHIP_SIZE.x + (row_size - 1) * GAP
		var position_in_row := Vector2(column * (CHIP_SIZE.x + GAP) - width * 0.5, row * (CHIP_SIZE.y + GAP))
		draw_style_box(panel, Rect2(position_in_row, CHIP_SIZE))
		var entry := entries[index]
		var icon := Visual.texture_for(entry.id)
		if icon != null:
			var native_size := icon.get_size()
			var icon_size := native_size * (13.0 / maxf(native_size.x, native_size.y))
			draw_texture_rect(icon, Rect2(position_in_row + Vector2((CHIP_SIZE.x - icon_size.x) * 0.5, 1), icon_size), false)
		var text: String = entry.text
		var text_width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw_string(FONT, position_in_row + Vector2((CHIP_SIZE.x - text_width) * 0.5, 22), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, INK)
