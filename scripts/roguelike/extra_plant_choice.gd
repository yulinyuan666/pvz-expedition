extends "res://scripts/roguelike/run_panel.gd"

signal selection_changed

const UpgradeComparison := preload("res://scripts/roguelike/plant_upgrade_comparison.gd")

var selection: Array = []
var buttons: Dictionary = {}
var confirm: Button
var limit := 1


func offer(title: String, plants: Array, choice_count: int, removal: bool, keep_level := false,
		allow_back := false, upgrade_reward := false, specific_reward := false, level_delta := 0) -> void:
	limit = choice_count
	var heading_label := heading(title)
	var shelf := row()
	shelf.alignment = BoxContainer.ALIGNMENT_CENTER
	var grid := GridContainer.new()
	var compare := upgrade_reward or level_delta > 0 or (not removal and not keep_level and plants.any(
		func(id: int): return RoguelikeRun.can_upgrade_from_reward(id, specific_reward)))
	var columns := 4 if compare else 7
	grid.columns = clampi(plants.size(), 1, columns)
	grid.add_theme_constant_override("h_separation", 11 if compare else 12)
	grid.add_theme_constant_override("v_separation", 9 if compare else 10)
	if not compare and plants.size() > columns:
		var scroll := scroll_region(shelf, 330)
		scroll.custom_minimum_size.x = 700
		scroll.add_child(grid)
	else:
		shelf.add_child(grid)
	for id in plants:
		var before := RoguelikeRun.plant_level(id)
		var level := before if removal or keep_level else RoguelikeRun.reward_plant_level(id, specific_reward)
		if upgrade_reward or level_delta > 0:
			level = mini(Rules.MAX_PLANT_LEVEL, before + maxi(1, level_delta))
		var compare_this: bool = id in RoguelikeRun.run_data.collection and level > before
		var option := button(grid, "", toggle.bind(id), 113 if compare else 108)
		option.custom_minimum_size.x = UpgradeComparison.TILE_SIZE.x if compare else 90
		option.accessibility_name = Rules.plant_level_name(Rules.PLANTS[id], level)
		var prerequisite := RoguelikeRun.purple_plant_hint(id)
		if not prerequisite.is_empty():
			option.tooltip_text = prerequisite
		option.toggle_mode = true
		buttons[id] = option
		if compare_this:
			var panel := UpgradeComparison.attach(option, id, before, level)
			var measured := panel.get_combined_minimum_size() + Vector2(10, 8)
			option.custom_minimum_size = option.custom_minimum_size.max(measured)
			panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			panel.offset_left = 5
			panel.offset_top = 4
			panel.offset_right = -5
			panel.offset_bottom = -4
			continue
		var card: Card = AllCards.all_plant_card_prefabs[id].duplicate()
		option.add_child(card)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for visual in card.find_children("*", "Control", true, false):
			visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.button.hide()
		card.sun_cost = Rules.plant_level_price(card.sun_cost, level)
		card.position = Vector2((option.custom_minimum_size.x - 50) * 0.5, 8)
		var caption := line(option, Rules.PLANTS[id], 13, Rules.plant_level_color(level, false, Color("#fff0c6")))
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		caption.offset_top = -24
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if level > 1:
			var grade := line(option, "%d级" % level, 10, Rules.plant_level_color(level))
			caption.add_theme_color_override("font_outline_color", Rules.plant_level_outline_color(level))
			grade.add_theme_color_override("font_outline_color", Rules.plant_level_outline_color(level))
			grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grade.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			grade.offset_left = -24
			grade.offset_top = 8
			grade.offset_right = -3
			grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var footer := row()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	var confirm_title := "确认移除" if removal else ("确认强化" if upgrade_reward or level_delta > 0 else "确认选择")
	confirm = button(footer, confirm_title, func(): submitted.emit(selection.duplicate()))
	confirm.custom_minimum_size.x = 220
	confirm.disabled = true
	if allow_back:
		button(footer, "返回", func(): submitted.emit([]))
	if compare:
		var frame := box.get_parent() as PanelContainer
		var margin := frame.get_theme_stylebox("panel").get_minimum_size().y
		var available := get_viewport().get_visible_rect().size.y - margin - heading_label.get_combined_minimum_size().y \
			- footer.get_combined_minimum_size().y - box.get_theme_constant("separation") * 2 - 16.0
		if grid.get_combined_minimum_size().y > available:
			var width := grid.get_combined_minimum_size().x
			var scroll := scroll_region(shelf, maxf(120.0, available))
			scroll.custom_minimum_size.x = width + scroll.get_v_scroll_bar().get_combined_minimum_size().x
			grid.reparent(scroll, false)


func toggle(id: int) -> void:
	if id in selection:
		selection.erase(id)
	else:
		if selection.size() == limit:
			buttons[selection.pop_front()].set_pressed_no_signal(false)
		selection.append(id)
	confirm.disabled = selection.size() != limit
	selection_changed.emit()
