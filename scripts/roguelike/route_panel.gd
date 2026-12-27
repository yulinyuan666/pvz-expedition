
extends "res://scripts/roguelike/expedition_paper.gd"

const Route = preload("res://scripts/roguelike/expedition_route.gd")
const Settings = preload("res://scripts/roguelike/expedition_spawns.gd")
const Boxes = preload("res://scripts/roguelike/modifier_boxes.gd")
const Marker = preload("res://scripts/roguelike/route_marker.gd")
const RouteInk = preload("res://scripts/roguelike/route_ink.gd")
const Header = preload("res://scripts/roguelike/route_header.gd")
const BOUNTY_BUBBLE := preload("res://assets/image/ui/expedition/bounty_bubble.tres")
const UPGRADE_ICON := preload("res://assets/image/ui/expedition/reward_peashooter.png")
const INK_LAYOUT_VERSION := 1
const ABANDON_RUN := -2
const INK_HOLD_MSEC := 180
const INK_GESTURE_DISTANCE := 6.0

signal ink_committed(strokes: Array[PackedVector2Array])
signal plants_requested
signal grafts_requested
const WOOD := preload("res://scripts/roguelike/route_wood.gdshader")
const PAPER := Color("#f6e7c9")
const BORDER := Color("#805639")
const TRACK := Color("#ad8862")
const VISITED := Color("#805745")
const AVAILABLE := Color("#406350")
const VERTICAL_STEP := 84.0
const TOP := 61.0
const START_GAP := 94.0
const MARKER_SIZE := Vector2(56, 48)
const SIDEBAR_START := 0.75
const DETAILS_WIDTH := 452.0
const DESCRIPTIONS := {
	"battle": "普通战斗。植物和词条匣在战斗胜利后发放。",
	"elite": "全体僵尸共享一项强化，战斗中损失的推车无法补充。",
	"boss": "敌人更强、出怪更快，向日葵产出 50 阳光，阳光菇每次多产 25 阳光。获胜后恢复生命上限的 70%。",
	"shop": "使用银币购买卡槽、植物、词条或词条匣。",
	"camp": "免费强化一张 1 级植物或转换嫁接苗。",
}

var scroll: ScrollContainer
var board: Control
var board_margin: MarginContainer
var details: PanelContainer
var markers: Dictionary = {}
var comparison_source: Control
var bounty_badges: Dictionary = {}
var route_rows: Array[Array]
var layer_index := 0
var act_index := 0
var previous_column := -1
var history: Dictionary
var spawn_configs: Dictionary
var leaving := false
var jump_enabled := false
var jump_hint: Label
var drag_origin := 0.0
var scroll_origin := 0
var drag_armed := false
var dragging := false
var ink: RouteInk
var ink_started_at := -1
var ink_origin := Vector2.ZERO
var ink_travelled := false
var initial_scroll_pending := true
var focus_tween: Tween
var wheel_target := -1.0
var return_scroll := -1
var preview_only := false
var backdrop_only := false
var active_column := -1
var menu_popover: PanelContainer
var abandon_dialog: ConfirmationDialog


func _ready() -> void:
	layer = 70 if backdrop_only else 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	if backdrop_only:
		set_process_input(false)
		set_process_unhandled_input(false)

	var field := ColorRect.new()
	var grain := ShaderMaterial.new()
	grain.shader = WOOD
	field.material = grain
	add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	sheet = Panel.new()
	sheet.name = "RoutePaper"
	var style := paper_style(PAPER, BORDER, 0)
	style.set_corner_radius_all(4)
	style.set_border_width_all(3)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)
	style.shadow_color = Color("#452c1cb3")
	sheet.add_theme_stylebox_override("panel", style)
	field.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 36
	sheet.offset_right = -36
	sheet.offset_top = 20
	sheet.offset_bottom = -20

	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	sheet.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.anchor_right = SIDEBAR_START
	box.offset_left = 26
	box.offset_right = -10
	box.offset_top = 83
	box.offset_bottom = -18

func display(rows: Array[Array], index: int, terrain_forecast: PackedStringArray,
		previous: int, path: Dictionary, silver: int, health: int, configs: Dictionary,
		saved_ink: Array = [], read_only := false, selected_column := -1) -> void:
	route_rows = rows
	layer_index = Route.offset(index)
	act_index = Route.act(index)
	previous_column = previous
	history = path
	spawn_configs = configs
	preview_only = read_only
	active_column = selected_column
	build_header(terrain_forecast, silver, health)
	build_legend()
	scroll = ScrollContainer.new()
	scroll.name = "RouteScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	box.add_child(scroll)
	board = Control.new()
	board.name = "RouteBoard"
	board.custom_minimum_size.y = TOP * 2.0 + (rows.size() - 1) * VERTICAL_STEP + START_GAP
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_margin = MarginContainer.new()
	board_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(board_margin)
	board_margin.add_child(board)
	if not backdrop_only:
		scroll.resized.connect(update_focus_margins)
		update_focus_margins()
	board.draw.connect(draw_map)
	board.resized.connect(layout_markers)
	for depth in rows.size():
		for node: Dictionary in rows[depth]:
			add_marker(depth, node)
	ink = RouteInk.new()
	ink.name = "RouteInk"
	board.add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ink.restore(saved_ink)
	layout_markers()

	if preview_only and not backdrop_only:
		var footer := row()
		var space := Control.new()
		space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		footer.add_child(space)
		var back := button(footer, "返回暂停菜单", leave.bind(-1), 31, &"")
		back.size_flags_horizontal = Control.SIZE_FILL
		back.custom_minimum_size.x = 116
		style_paper_button(back)
	scroll.get_v_scroll_bar().changed.connect(place_current_layer)
	await get_tree().process_frame
	await get_tree().process_frame
	place_current_layer()


func update_focus_margins() -> void:
	var half := scroll.size.y * 0.5
	board_margin.add_theme_constant_override("margin_top", maxi(0, ceili(half - TOP)))
	board_margin.add_theme_constant_override("margin_bottom", maxi(0, ceili(half - TOP - START_GAP)))


func place_current_layer() -> void:
	var bar := scroll.get_v_scroll_bar()
	if not initial_scroll_pending or scroll.size.y <= 0.0 or bar.page <= 0.0 or bar.max_value <= bar.page:
		return
	initial_scroll_pending = false
	bar.changed.disconnect(place_current_layer)
	if return_scroll >= 0:
		scroll.scroll_vertical = return_scroll
	focus_current_layer()


func focus_current_layer() -> void:
	stop_auto_focus()
	var depth := layer_index if active_column >= 0 else layer_index - 1
	var lane := active_column if active_column >= 0 else previous_column
	var on_ring := markers.has(Vector2i(lane, depth))
	var focus_y := position_at(depth, lane).y if on_ring else position_at(layer_index, Route.CENTER).y
	var target := roundi(focus_y + board_margin.get_theme_constant("margin_top") - scroll.size.y * (0.5 if on_ring else 0.74))
	if not on_ring or backdrop_only:
		scroll.scroll_vertical = target
		return
	var bar := scroll.get_v_scroll_bar()
	target = clampi(target, 0, roundi(maxf(0.0, bar.max_value - bar.page)))
	focus_tween = create_tween().set_ignore_time_scale(true)
	focus_tween.tween_property(scroll, "scroll_vertical", target, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func stop_auto_focus() -> void:
	wheel_target = -1.0
	if focus_tween != null:
		focus_tween.kill()
		focus_tween = null


func build_header(terrain_forecast: PackedStringArray, silver: int, health: int) -> void:
	var header := Header.new()
	sheet.add_child(header)
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 27
	header.offset_right = -27
	header.offset_top = 10
	header.offset_bottom = 76
	var chapter := "第 %d 层　%s" % [act_index + 1, Route.terrain_label(act_index, Rules.BACKGROUNDS)]
	var forecast := "终层" if terrain_forecast.is_empty() else "　/　".join(terrain_forecast)
	var plant_count := RoguelikeRun.run_data.collection.size() if RoguelikeRun.run_data != null else 0
	var max_health := RoguelikeRun.run_data.max_health if RoguelikeRun.run_data != null else 100
	header.populate(chapter, health, max_health, silver, forecast, plant_count,
		RoguelikeRun.play_time_seconds, not backdrop_only, not preview_only and not backdrop_only)
	header.map_pressed.connect(focus_current_layer)
	header.plants_pressed.connect(plants_requested.emit)
	header.grafts_pressed.connect(grafts_requested.emit)
	header.menu_pressed.connect(toggle_map_menu)


func build_legend() -> void:
	var divider := ColorRect.new()
	divider.color = BORDER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(divider)
	divider.anchor_left = SIDEBAR_START
	divider.anchor_right = SIDEBAR_START
	divider.anchor_bottom = 1.0
	divider.offset_top = 86
	divider.offset_bottom = -19
	divider.offset_right = 1

	var side := CenterContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(side)
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side.anchor_left = SIDEBAR_START
	side.offset_left = 18
	side.offset_right = -22
	side.offset_top = 83
	side.offset_bottom = -18

	var legend := PanelContainer.new()
	legend.name = "RouteLegend"
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.custom_minimum_size.x = 174
	var skin := paper_style(Color("#f3e5c6"), BORDER, 12)
	skin.set_corner_radius_all(3)
	skin.set_border_width_all(3)
	skin.shadow_size = 2
	skin.shadow_offset = Vector2(1, 2)
	legend.add_theme_stylebox_override("panel", skin)
	side.add_child(legend)
	var entries := VBoxContainer.new()
	entries.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entries.add_theme_constant_override("separation", 4)
	legend.add_child(entries)
	ink_label(entries, "图例", 19)
	add_legend_divider(entries)
	for kind in ["battle", "elite", "shop", "camp", "mystery", "chest", "boss"]:
		var entry := legend_entry(entries)
		entry.name = "Legend_" + kind
		if not backdrop_only:
			entry.mouse_filter = Control.MOUSE_FILTER_STOP
			entry.mouse_entered.connect(compare_marker_kind.bind(entry, kind))
			entry.mouse_exited.connect(clear_marker_comparison.bind(entry))
		var sample := Marker.new()
		sample.kind = kind
		sample.decorative = true
		sample.art_scale = 0.38
		sample.custom_minimum_size = Vector2(30, 27)
		entry.add_child(sample)
		var label := ink_label(entry, Route.LABELS[kind], 15)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_legend_divider(entries)
	add_legend_key(entries, "当前位置", true)
	add_legend_key(entries, "可走路线", false)


func add_legend_divider(entries: VBoxContainer) -> void:
	var line := ColorRect.new()
	line.custom_minimum_size.y = 1
	line.color = BORDER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entries.add_child(line)


func legend_entry(entries: VBoxContainer) -> HBoxContainer:
	var entry := HBoxContainer.new()
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.add_theme_constant_override("separation", 7)
	entries.add_child(entry)
	return entry


func add_legend_key(entries: VBoxContainer, caption: String, is_position: bool) -> void:
	var entry := legend_entry(entries)
	var symbol := Control.new()
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	symbol.custom_minimum_size = Vector2(30, 25)
	entry.add_child(symbol)
	symbol.draw.connect(func():
		var at := symbol.size * 0.5
		if is_position:
			symbol.draw_arc(at, 6.4, 0, TAU, 24, Marker.POSITION_RING, 1.7, true)
		else:
			symbol.draw_dashed_line(at - Vector2(10, 0), at + Vector2(10, 0), AVAILABLE, 2.0, 4.0, true, true)
	)
	ink_label(entry, caption, 14).vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func toggle_map_menu() -> void:
	if is_instance_valid(menu_popover):
		close_map_menu()
		return
	menu_popover = PanelContainer.new()
	menu_popover.name = "ExpeditionMapMenu"
	menu_popover.add_theme_stylebox_override("panel", paper_style(Color("#efddb1"), INK, 8))
	sheet.add_child(menu_popover)
	menu_popover.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_popover.offset_left = -193
	menu_popover.offset_right = -20
	menu_popover.offset_top = 77
	menu_popover.z_index = 6
	var actions := VBoxContainer.new()
	menu_popover.add_child(actions)
	var keep := button(actions, "继续查看地图", close_map_menu, 32)
	style_paper_button(keep)
	var exit := button(actions, "返回暂停菜单" if preview_only else "返回主菜单", leave.bind(-1), 32, &"")
	style_paper_button(exit)
	var abandon := button(actions, "放弃游戏", confirm_abandon, 32)
	abandon.name = "AbandonExpedition"
	style_paper_button(abandon)


func confirm_abandon() -> void:
	if leaving or backdrop_only or is_instance_valid(abandon_dialog):
		return
	close_map_menu()
	abandon_dialog = ConfirmationDialog.new()
	abandon_dialog.name = "ConfirmAbandonExpedition"
	abandon_dialog.title = "放弃游戏"
	abandon_dialog.dialog_text = "放弃本局远征并返回主菜单？\n这局进度将被清除。"
	abandon_dialog.ok_button_text = "放弃本局"
	abandon_dialog.cancel_button_text = "继续本局"
	abandon_dialog.transient = true
	abandon_dialog.exclusive = true
	style_confirmation(abandon_dialog)
	add_child(abandon_dialog)
	abandon_dialog.confirmed.connect(func():
		close_abandon_dialog()
		leave(ABANDON_RUN))
	abandon_dialog.canceled.connect(close_abandon_dialog)
	abandon_dialog.popup_centered()
	abandon_dialog.get_cancel_button().grab_focus()


func close_abandon_dialog() -> void:
	abandon_dialog.hide()
	abandon_dialog.queue_free()
	abandon_dialog = null


func close_map_menu() -> void:
	menu_popover.hide()
	menu_popover.queue_free()
	menu_popover = null


func add_marker(depth: int, node: Dictionary) -> void:
	var column: int = node.lane
	var marker := Marker.new()
	marker.name = "RouteNode_%d_%d" % [depth + 1, column + 1]
	marker.kind = node.kind
	marker.caption = Route.LABELS[node.kind]
	marker.accessibility_name = marker.caption
	marker.available = can_enter_node(depth, column)
	marker.visited = (depth < layer_index and history.get(str(Route.ACT_STARTS[act_index] + depth), -1) == column) \
		or (depth == layer_index and column == active_column)
	marker.size = MARKER_SIZE
	board.add_child(marker)
	if not backdrop_only:
		marker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		marker.mouse_entered.connect(compare_marker_kind.bind(marker, marker.kind))
		marker.mouse_exited.connect(clear_marker_comparison.bind(marker))
	markers[Vector2i(column, depth)] = marker
	marker.pressed.connect(select_map_node.bind(depth, column))
	if node.has("bounty"):
		var badge := make_bounty_bubble()
		badge.pressed.connect(show_bounty.bind(depth, node))
		board.add_child(badge)
		bounty_badges[Vector2i(column, depth)] = badge
	if can_withdraw_at(depth, node):
		var bank := make_bank_bubble()
		marker.add_child(bank)
		bank.position = Vector2(34, -12)


func compare_marker_kind(source: Control, kind: String) -> void:
	comparison_source = source
	for marker: Marker in markers.values():
		var same_kind := marker.kind == kind or (kind == "mystery" and marker.kind == "event")
		marker.set_comparison_highlight(same_kind)


func clear_marker_comparison(source: Control) -> void:
	if comparison_source != source:
		return
	comparison_source = null
	for other: Marker in markers.values():
		other.set_comparison_highlight(false)


func make_bounty_bubble() -> TextureButton:
	var badge := TextureButton.new()
	badge.name = "BountyBubble"
	badge.accessibility_name = "悬赏"
	badge.texture_normal = BOUNTY_BUBBLE
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	badge.ignore_texture_size = true
	badge.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	badge.size = Vector2(47, 34)
	badge.z_index = 2
	badge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	badge.mouse_entered.connect(func(): badge.self_modulate = Color(1.08, 1.08, 1.08))
	badge.mouse_exited.connect(func(): badge.self_modulate = Color.WHITE)
	return badge


func make_bank_bubble() -> Button:
	var bubble := Button.new()
	bubble.name = "WithdrawalBubble"
	bubble.text = "取款"
	bubble.size = Vector2(45, 22)
	bubble.z_index = 2
	bubble.add_theme_font_override("font", EXPEDITION_FONT)
	bubble.add_theme_font_size_override("font_size", 13)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.focus_mode = Control.FOCUS_NONE
	style_paper_button(bubble)
	var face_fill := Color("#e4c582")
	var ink_color := Color("#694830")
	for state in [&"normal", &"hover", &"pressed"]:
		var tint := face_fill if state == &"normal" else face_fill.lightened(0.18)
		var frame := paper_style(tint, ink_color, 2)
		frame.set_corner_radius_all(7)
		bubble.add_theme_stylebox_override(state, frame)
	var tail := Control.new()
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tail.position.y = bubble.size.y
	bubble.add_child(tail)
	bubble.resized.connect(func(): tail.position.y = bubble.size.y)
	tail.draw.connect(func():
		var tip := Vector2(-3, 9)
		tail.draw_colored_polygon(PackedVector2Array([Vector2(10, -3), tip, Vector2(24, -3)]), face_fill)
		tail.draw_polyline(PackedVector2Array([Vector2(8, -1), tip, Vector2(20, -1)]), ink_color, 2.0, true))
	return bubble


func layout_markers() -> void:
	for cell: Vector2i in markers:
		markers[cell].position = position_at(cell.y, cell.x) - MARKER_SIZE * 0.5
		if bounty_badges.has(cell):
			bounty_badges[cell].position = markers[cell].position + Vector2(41, -14)
	board.queue_redraw()


func position_at(depth: int, column: int) -> Vector2:
	var lane_count := Route.COLUMNS
	var margin := board.size.x * 0.101
	var x := lerpf(margin, board.size.x - margin, float(column) / (lane_count - 1))
	var jitter := float((depth * 5 + column * 7 + 4) % 13 - 6) * 0.85
	return Vector2(x + jitter, TOP + (route_rows.size() - 1 - depth) * VERTICAL_STEP)


func draw_map() -> void:
	var act_start: int = Route.ACT_STARTS[act_index]
	var marked := []
	for depth in route_rows.size():
		var y := position_at(depth, 0).y
		var tag := PackedVector2Array([Vector2(0,y-9), Vector2(21,y-9), Vector2(27,y), Vector2(21,y+9), Vector2(0,y+9)])
		board.draw_colored_polygon(tag, Color("#dfbd8a"))
		board.draw_circle(Vector2(21, y), 1.3, BORDER)
		board.draw_string(EXPEDITION_FONT, Vector2(2, y + 4), "%02d" % (depth + 1),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 13, FIELD_INK)
		for node: Dictionary in route_rows[depth]:
			for next: int in node.next:
				var walked: bool = history.get(str(act_start + depth), -1) == node.lane \
					and history.get(str(act_start + depth + 1), -1) == next
				var reachable := depth == layer_index - 1 and int(node.lane) == previous_column \
					and can_enter_node(depth + 1, next)
				var start := position_at(depth, node.lane)
				var end := position_at(depth + 1, next)
				if walked or reachable:
					marked.append([start, end, VISITED if walked else AVAILABLE])
				else:
					draw_track(start, end, TRACK, 1.35, depth == route_rows.size() - 2)
	for segment: Array in marked:
		draw_track(segment[0], segment[1], segment[2], 2.4)
	var depth := layer_index if active_column >= 0 else layer_index - 1
	var lane := active_column if active_column >= 0 else previous_column
	var current := Vector2i(lane, depth)
	if markers.has(current):
		var radius := 25.0 if markers[current].kind == "boss" else 18.0
		board.draw_arc(position_at(depth, lane), radius, 0, TAU, 48, Marker.POSITION_RING, 2.35, true)


func draw_track(start: Vector2, end: Vector2, tint: Color, width: float, to_boss := false) -> void:
	var direction := start.direction_to(end)
	board.draw_dashed_line(start + direction * 16.0, end - direction * (23.0 if to_boss else 16.0),
		tint, width, 5.0, true, true)

func is_event_at(depth: int, node: Dictionary) -> bool:
	if node.kind == "event":
		return true
	if node.kind == "mystery":
		return Route.reveal_mystery(RoguelikeRun.run_data.run_seed, Route.ACT_STARTS[act_index] + depth, node.lane) == "event"
	return false


func can_withdraw_at(depth: int, node: Dictionary) -> bool:
	var data := RoguelikeRun.run_data
	if data == null or depth < layer_index or data.event_deposit.is_empty():
		return false
	if act_index < int(data.event_deposit.act) or not is_event_at(depth, node):
		return false
	var reachable := [previous_column]
	for step in range(layer_index, depth + 1):
		var next := []
		for candidate: Dictionary in route_rows[step]:
			if step == layer_index and active_column >= 0 and candidate.lane != active_column:
				continue
			if not reachable.any(func(from: int): return Route.is_reachable(route_rows, step, from, int(candidate.lane))):
				continue
			if step == depth and candidate.lane == node.lane:
				return true
			if not is_event_at(step, candidate):
				next.append(candidate.lane)
		reachable = next
	return false


func show_bounty(depth: int, node: Dictionary) -> void:
	show_details(depth, node)


func show_details(depth: int, node: Dictionary) -> void:
	close_details()
	SoundManager.play_ui_sfx(&"paper")
	details = PanelContainer.new()
	details.name = "RouteDetails"
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.custom_minimum_size.x = DETAILS_WIDTH
	details.add_theme_stylebox_override("panel", paper_style(Color("#f4e3bb"), INK, 13))
	sheet.add_child(details)
	details.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	details.anchor_left = 1.0
	details.anchor_right = 1.0
	details.offset_left = box.offset_right - DETAILS_WIDTH
	details.offset_right = box.offset_right
	details.offset_top = 70
	details.offset_bottom = 70
	details.z_index = 3
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_constant_override("separation", 7)
	details.add_child(info)
	var index: int = Route.ACT_STARTS[act_index] + depth
	var title := ink_label(info, "%s　%s" % [Route.address(index), Route.LABELS[node.kind]], 20)
	title.custom_minimum_size.x = 425
	var words: String = DESCRIPTIONS.get(node.kind, "")
	if node.kind == "chest":
		var count := RoguelikeRun.Characters.chest_graft_count(RoguelikeRun.run_data.difficulty)
		words = "获得 1～60 银币和 %d 株随机嫁接苗，并从 3 条随机词条中选择一条。" % count
	if node.kind == "camp":
		var amount := RoguelikeRun.camp_healing_amount()
		if amount > 0:
			words += "也可选择恢复最多 %d 点生命。三项只能选一项。" % amount
	if not words.is_empty():
		var description := ink_label(info, words, 15)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if node.kind == "elite" and RoguelikeRun.run_data != null:
		var run := RoguelikeRun.run_data
		var buff := Settings.elite_buff(run.run_seed, index, node.lane, run.difficulty > 0)
		var effect: String = Settings.ELITE_BUFF_LABELS[buff]
		if buff == Settings.EliteBuff.GRAVES:
			effect += "（每 %d 秒）" % roundi(RoguelikeRun.Characters.grave_interval(run.difficulty) / 1.5)
		var elite_rule := ink_label(info, effect, 16)
		elite_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if node.kind == "boss" and RoguelikeRun.run_data != null:
		var seed_value: int = RoguelikeRun.run_data.run_seed
		var buff := RoguelikeRun.BossRules.roll(seed_value, index, node.lane)
		var rule := ink_label(info, RoguelikeRun.BossRules.describe(buff, seed_value, index, node.lane, Route.terrain(index)), 15)
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not node.box.is_empty():
		ink_label(info, "保底词条匣　" + Boxes.BOXES[node.box].title, 15)
	if node.has("bounty"):
		var bounty := ink_label(info, RoguelikeRun.bounty_description(node.bounty, index, node.lane), 15)
		bounty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if can_withdraw_at(depth, node):
		ink_label(info, "首次到达这里可取款 %d 银币" % (2 * int(RoguelikeRun.run_data.event_deposit.amount)), 15)
	if node.kind in Route.BATTLE_KINDS:
		ink_label(info, "战斗场景　" + Rules.BACKGROUNDS[Route.terrain(index)], 14)
		add_battle_rewards(info, node.kind)
		var preview := Settings.preview(index, node.kind, Settings.data_at(spawn_configs, index))
		ink_label(info, preview, 14).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dismiss := button(info, "关闭", close_details, 26)
	dismiss.size_flags_horizontal = Control.SIZE_SHRINK_END
	dismiss.custom_minimum_size.x = 62
	style_paper_button(dismiss)


func add_battle_rewards(info: VBoxContainer, kind: String) -> void:
	var entries := VBoxContainer.new()
	entries.name = "BattleRewardDetails"
	entries.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entries.add_theme_constant_override("separation", 3)
	info.add_child(entries)
	var plant_label := "植物"
	var plant_value := "三选一，优先新植物"
	match kind:
		"elite":
			plant_label = "植物强化"
			plant_value = "最多 5 选 1（未满级）"
		"boss":
			plant_label = "植物强化"
			plant_value = "任选 1 株未满级植物"
		_:
			if RoguelikeRun.event_relic("event_delivered"):
				plant_value = "本场无植物奖励"
	var plant_icon := UPGRADE_ICON if kind in ["elite", "boss"] else null
	add_reward_entry(entries, plant_label, plant_value, plant_icon, Color("#c3c99c"))
	add_reward_entry(entries, "词条匣", "%d 选 1" % RoguelikeRun.victory_box_count(kind),
		preload("res://assets/image/garden/Present.png"), Color("#eedcb6"))
	var silver_range := "1–10"
	if kind == "elite":
		silver_range = "20–30"
	elif kind == "boss":
		silver_range = "30–50"
	add_reward_entry(entries, "额外银币", silver_range,
		preload("res://assets/reanim/coin_silver_dollar.png"), Color("#eedcb6"))
	if kind == "boss":
		add_reward_entry(entries, "出战卡槽", "+1（上限 12）",
			preload("res://assets/image/store/Store_PacketUpgrade.png"), Color("#eedcb6"))
		add_reward_entry(entries, "嫁接苗转换", "按所选植物等级获得苗",
			preload("res://assets/image/ui/expedition/grafts/sunflower.png"), Color("#c3c99c"))


func add_reward_entry(entries: VBoxContainer, caption: String, amount: String, artwork: Texture2D, fill: Color) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", paper_style(fill, Color("#9b7956"), 2))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entries.add_child(frame)
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 7)
	frame.add_child(content)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(21, 19)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = artwork
	content.add_child(icon)
	if artwork == null:
		icon.draw.connect(draw_plant_reward_stamp.bind(icon))
	ink_label(content, caption, 14)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(spacer)
	ink_label(content, amount, 14)


func draw_plant_reward_stamp(icon: Control) -> void:
	var at := icon.size * 0.5
	icon.draw_style_box(paper_style(Color("#edf2cd"), Color("#677451"), 0), Rect2(at - Vector2(6, 8), Vector2(12, 16)))
	icon.draw_line(at + Vector2(0, 4), at - Vector2(0, 3), Color("#566440"), 1.15, true)
	icon.draw_arc(at + Vector2(-2.1, -3.0), 2.6, 0.8, 3.6, 12, Color("#718957"), 1.2, true)
	icon.draw_arc(at + Vector2(2.0, -3.5), 2.6, 3.3, 6.0, 12, Color("#718957"), 1.2, true)


func close_details() -> void:
	if is_instance_valid(details):
		details.hide()
		details.queue_free()
	details = null


func _input(event: InputEvent) -> void:
	if not is_instance_valid(scroll):
		return
	if event is InputEventKey and event.pressed and not event.echo and not preview_only and not backdrop_only:
		if event.physical_keycode == KEY_QUOTELEFT or event.keycode == KEY_QUOTELEFT or event.unicode == 126:
			toggle_route_jump()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			handle_ink_button(event)
			return
		if ink_started_at >= 0:
			get_viewport().set_input_as_handled()
			return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			wheel_scroll(event)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and scroll.get_global_rect().has_point(event.position):
				stop_auto_focus()
				drag_origin = event.position.y
				scroll_origin = scroll.scroll_vertical
				drag_armed = true
			elif not event.pressed and drag_armed:
				drag_armed = false
				if dragging:
					finish_drag.call_deferred()
	elif event is InputEventMouseMotion and ink_started_at >= 0:
		sample_ink(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and drag_armed:
		var travel: float = event.position.y - drag_origin
		if dragging or absf(travel) >= 6.0:
			stop_auto_focus()
			dragging = true
			scroll.scroll_vertical = roundi(scroll_origin - travel)
			get_viewport().set_input_as_handled()


func wheel_scroll(event: InputEventMouseButton) -> void:
	if not scroll.get_global_rect().has_point(event.position):
		return
	get_viewport().set_input_as_handled()
	if drag_armed:
		return
	var direction := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
	var factor := event.factor if event.factor > 0.0 else 1.0
	var current := float(scroll.scroll_vertical)
	var origin := current
	# Accumulate same-direction ticks, but discard momentum on reversal.
	if wheel_target >= 0.0 and focus_tween.is_running() and (wheel_target - current) * direction > 0:
		origin = wheel_target
	var bar := scroll.get_v_scroll_bar()
	var target := clampf(origin + direction * factor * 58.0, 0.0, maxf(0.0, bar.max_value - bar.page))
	if target == wheel_target and focus_tween.is_running():
		return
	stop_auto_focus()
	if is_equal_approx(current, target):
		return
	wheel_target = target
	focus_tween = create_tween().set_ignore_time_scale(true)
	focus_tween.tween_property(scroll, "scroll_vertical", roundi(target), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func handle_ink_button(event: InputEventMouseButton) -> void:
	if event.pressed:
		if drag_armed or not scroll.get_global_rect().has_point(event.position):
			return
		stop_auto_focus()
		ink_started_at = Time.get_ticks_msec()
		ink_origin = event.position
		ink_travelled = false
		ink.start(event.position)
	elif ink_started_at >= 0:
		sample_ink(event.position)
		ink_started_at = -1
		if ink.finish():
			ink_committed.emit(ink.strokes.duplicate())
		elif not ink_travelled and scroll.get_global_rect().has_point(event.position):
			var target := marker_under(event.position)
			if target.x >= 0 and target == marker_under(ink_origin):
				show_details(target.y, Route.node_at(route_rows, target.y, target.x))
	else:
		return
	get_viewport().set_input_as_handled()


func sample_ink(at: Vector2) -> void:
	if not scroll.get_global_rect().has_point(at):
		ink_travelled = true
		return
	ink_travelled = ink_travelled or ink_origin.distance_squared_to(at) >= INK_GESTURE_DISTANCE * INK_GESTURE_DISTANCE
	ink.sample(at)
	if ink_travelled and not ink.drawing and Time.get_ticks_msec() - ink_started_at >= INK_HOLD_MSEC:
		ink.reveal()


func marker_under(at: Vector2) -> Vector2i:
	for cell: Vector2i in markers:
		if markers[cell].get_global_rect().has_point(at):
			return cell
	return Vector2i(-1, -1)


func finish_drag() -> void:
	dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or is_instance_valid(abandon_dialog):
		return
	if is_instance_valid(menu_popover):
		close_map_menu()
	elif is_instance_valid(details):
		close_details()
	elif preview_only:
		leave(-1)
	else:
		return
	get_viewport().set_input_as_handled()


func toggle_route_jump() -> void:
	jump_enabled = not jump_enabled
	if not is_instance_valid(jump_hint):
		jump_hint = ink_label(sheet, "测试跳转已开启", 15)
		jump_hint.position = Vector2(28, 78)
		jump_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jump_hint.visible = jump_enabled
	for position: Vector2i in markers:
		var marker := markers[position] as Marker
		marker.available = jump_enabled or can_enter_node(position.y, position.x)
		marker.queue_redraw()


func can_enter_node(depth: int, column: int) -> bool:
	if preview_only or depth != layer_index:
		return false
	if active_column >= 0:
		return column == active_column
	return Route.is_reachable(route_rows, depth, previous_column, column)


func select_map_node(depth: int, column: int) -> void:
	if backdrop_only or leaving or dragging or ink_started_at >= 0:
		return
	if jump_enabled and not preview_only:
		leaving = true
		close_details()
		if is_instance_valid(menu_popover):
			close_map_menu()
		SoundManager.play_ui_sfx(&"tap")
		submitted.emit(Vector2i(column, depth))
	elif can_enter_node(depth, column):
		leave(column)
	else:
		show_details(depth, Route.node_at(route_rows, depth, column))


func leave(column: int) -> void:
	if leaving or dragging or ink_started_at >= 0:
		return
	if column >= 0 and not can_enter_node(layer_index, column):
		return
	if is_instance_valid(details):
		close_details()
	if is_instance_valid(menu_popover):
		close_map_menu()
	if column >= 0:
		active_column = column
		preview_only = true
		board.queue_redraw()
	leaving = true
	SoundManager.play_ui_sfx(&"tap")
	submitted.emit(column)
