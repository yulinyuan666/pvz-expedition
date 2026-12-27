
extends "res://scripts/roguelike/expedition_paper.gd"

const UpgradeComparison := preload("res://scripts/roguelike/plant_upgrade_comparison.gd")
const UpgradeAnimation := preload("res://scripts/roguelike/plant_upgrade_animation.gd")
const Vignette = preload("res://scripts/roguelike/camp_vignette.gd")
const CARD_SCALE := 1.23

var camp_page: VBoxContainer
var upgrade_page: VBoxContainer
var silver_label: Label
var upgrade_silver: Label
var price_label: Label
var confirm_upgrade: Button
var replenish: Button
var upgrade: Button
var convert_graft: Button
var result: Label
var comparison_slot: CenterContainer
var comparison_source := -1
var camp_notice: Label
var plant_tiles := {}


func _ready() -> void:
	name = "CampfirePanel"
	build_route_sheet()
	build_camp()
	build_upgrade()
	update_balances()


func build_camp() -> void:
	camp_page = VBoxContainer.new()
	camp_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	camp_page.add_theme_constant_override("separation", 11)
	box.add_child(camp_page)
	var header := route_title(camp_page, "营地火堆")
	silver_label = route_resources(header)
	var back := route_back(header, func(): submitted.emit(false))
	back.name = "LeaveCampfire"

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	camp_page.add_child(actions)
	upgrade = service_board(actions, "免费强化", "1 → 2 级", show_upgrade, "upgrade")
	upgrade.name = "ShowCampUpgrades"
	convert_graft = service_board(actions, "转换嫁接苗", "", choose_conversion, "graft")
	convert_graft.name = "CampGraftConversion"
	replenish = service_board(actions, "恢复生命", "", restore_health, "heal")
	replenish.name = "CampReplenish"

	var artwork := Vignette.new()
	artwork.size_flags_vertical = Control.SIZE_EXPAND_FILL
	camp_page.add_child(artwork)
	artwork.bind_actions([upgrade, convert_graft, replenish])
	camp_page.move_child(artwork, actions.get_index())
	var footer := HBoxContainer.new()
	camp_page.add_child(footer)
	camp_notice = ink_label(footer, "", 16)
	camp_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	camp_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var proceed := button(footer, "继续远征", func(): submitted.emit(true), 30)
	proceed.name = "ContinueFromCampfire"
	proceed.custom_minimum_size.x = 120
	proceed.size_flags_horizontal = Control.SIZE_SHRINK_END
	style_paper_button(proceed)
	camp_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camp_notice.custom_minimum_size.y = 22


func service_board(parent: Control, title: String, value: String, action: Callable, glyph: String) -> Button:
	var target := button(parent, "", action, 68)
	target.accessibility_name = title
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target.custom_minimum_size.x = 154
	var warm := Color("#efd9ad")
	var edge := Color("#705039")
	target.add_theme_stylebox_override("normal", paper_style(warm, edge, 5))
	target.add_theme_stylebox_override("hover", paper_style(warm.lightened(0.16), edge, 5))
	target.add_theme_stylebox_override("pressed", paper_style(warm.darkened(0.15), edge, 5))
	target.add_theme_stylebox_override("disabled", paper_style(Color("#b9a085"), Color("#8c775d"), 5))
	target.add_theme_stylebox_override("focus", paper_style(Color.TRANSPARENT, ROUTE_INK, 4))
	var plank := Control.new()
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(plank)
	plank.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plank.draw.connect(draw_wood_plank.bind(plank))
	var mark := Control.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = Vector2(13, 20)
	mark.size = Vector2(29, 27)
	target.add_child(mark)
	mark.draw.connect(draw_glyph.bind(mark, glyph))
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	target.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = 39
	words.offset_right = -11
	words.add_theme_constant_override("separation", 1)
	var heading := ink_label(words, title, 15)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", INK)
	heading.add_theme_color_override("font_outline_color", edge)
	heading.add_theme_constant_override("outline_size", 0)
	var amount := ink_label(words, value, 19)
	amount.name = "ServiceValue"
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.add_theme_color_override("font_color", INK)
	amount.add_theme_color_override("font_outline_color", edge)
	amount.add_theme_constant_override("outline_size", 0)
	return target


func draw_wood_plank(plank: Control) -> void:
	var width := plank.size.x
	plank.draw_polyline(PackedVector2Array([Vector2(7, 9), Vector2(width * 0.35, 7), Vector2(width - 7, 9)]), Color("#f7d2a052"), 1.2, true)
	plank.draw_polyline(PackedVector2Array([Vector2(7, 59), Vector2(width * 0.60, 61), Vector2(width - 7, 60)]), Color("#603a2c6b"), 1.2, true)
	for x in [7.0, width - 7.0]:
		plank.draw_circle(Vector2(x, 34), 2.1, Color("#694832"), true, -1.0, true)


func build_upgrade() -> void:
	upgrade_page = VBoxContainer.new()
	upgrade_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_page.add_theme_constant_override("separation", 10)
	box.add_child(upgrade_page)
	upgrade_page.hide()

	var header := route_title(upgrade_page, "升级植物")
	price_label = ink_label(header, "", 15)
	price_label.add_theme_color_override("font_color", Color("#fff2d9"))
	upgrade_silver = route_resources(header)
	var back := route_back(header, show_camp)
	back.name = "BackToCampfire"

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_page.add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.name = "CampPlantScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(scroll)
	style_scrollbar(scroll.get_v_scroll_bar())
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 9)
	grid.add_theme_constant_override("v_separation", 9)
	scroll.add_child(grid)
	for id: int in RoguelikeRun.run_data.collection:
		if RoguelikeRun.camp_can_upgrade(id) and AllCards.all_plant_card_prefabs.has(id):
			add_plant_card(grid, id)
	var preview := VBoxContainer.new()
	preview.custom_minimum_size.x = 315
	preview.alignment = BoxContainer.ALIGNMENT_CENTER
	preview.add_theme_constant_override("separation", 14)
	columns.add_child(preview)
	result = ink_label(preview, "选择左侧植物查看强化效果", 16)
	result.name = "CampUpgradeEffect"
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	comparison_slot = CenterContainer.new()
	comparison_slot.name = "CampUpgradeComparison"
	comparison_slot.custom_minimum_size.y = 320
	preview.add_child(comparison_slot)
	confirm_upgrade = button(preview, "确认强化", func(): upgrade_plant(comparison_source), 42)
	style_paper_button(confirm_upgrade)
	confirm_upgrade.disabled = true


func add_plant_card(grid: GridContainer, id: int) -> void:
	var tile := Button.new()
	tile.name = "CampPlant_%d" % id
	tile.accessibility_name = Rules.PLANTS[id]
	tile.custom_minimum_size = Vector2(104, 139)
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style_paper_button(tile)
	tile.add_theme_stylebox_override("disabled", paper_style(Color("#d7c7aa"), FIELD_INK, 4))
	grid.add_child(tile)
	var card: Card = AllCards.all_plant_card_prefabs[id].duplicate()
	tile.add_child(card)
	card.position = Vector2(21, 7)
	card.scale = Vector2.ONE * CARD_SCALE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Control in card.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.button.hide()

	var caption := ink_label(tile, "", 13)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -39
	caption.offset_bottom = -5
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plant_tiles[id] = {"button": tile, "card": card, "caption": caption, "base_cost": card.sun_cost, "base_cooldown": card.cool_time}
	tile.pressed.connect(preview_plant.bind(id))



func draw_glyph(mark: Control, glyph: String) -> void:
	match glyph:
		"upgrade":
			mark.draw_rect(Rect2(3, 5, 16, 20), Color("#9caa77"))
			mark.draw_rect(Rect2(3, 5, 16, 20), INK, false, 2.0)
			mark.draw_line(Vector2(23, 23), Vector2(23, 5), INK, 2.3, true)
			mark.draw_polyline(PackedVector2Array([Vector2(18, 10), Vector2(23, 5), Vector2(28, 10)]), INK, 2.0, true)
		"heal":
			mark.draw_circle(Vector2(14, 13), 10, Color("#ad684f"), true, -1, true)
			mark.draw_line(Vector2(9, 13), Vector2(19, 13), Color("#f2deb5"), 3.0, true)
			mark.draw_line(Vector2(14, 8), Vector2(14, 18), Color("#f2deb5"), 3.0, true)
		"graft":
			mark.draw_line(Vector2(14, 23), Vector2(14, 11), Color("#e4d6a5"), 3.0, true)
			mark.draw_set_transform(Vector2(9, 9), 0.55, Vector2(1.22, 0.72))
			mark.draw_circle(Vector2.ZERO, 6.0, Color("#b9c790"), true, -1.0, true)
			mark.draw_set_transform(Vector2(19, 7), -0.55, Vector2(1.22, 0.72))
			mark.draw_circle(Vector2.ZERO, 6.0, Color("#9caa77"), true, -1.0, true)
			mark.draw_set_transform(Vector2.ZERO)


func restore_health() -> void:
	var added := RoguelikeRun.claim_camp_healing()
	if added > 0:
		SoundManager.play_pickup_sfx()
		camp_notice.text = "已恢复 %d 点生命" % added
	update_balances()


func choose_conversion() -> void:
	var options := RoguelikeRun.camp_graft_options()
	if RoguelikeRun.camp_service_used() or options.is_empty():
		return
	convert_graft.disabled = true
	set_process_unhandled_input(false)
	var plant := await RoguelikeRun.choose_graft_conversion("转换嫁接苗　%d 选 1" % options.size(), options)
	set_process_unhandled_input(true)
	var count := RoguelikeRun.claim_camp_graft(plant)
	if count > 0:
		SoundManager.play_pickup_sfx()
		camp_notice.text = "已获得 %d 株%s嫁接苗" % [count, Rules.PLANTS[plant]]
	update_balances()


func show_upgrade() -> void:
	camp_page.hide()
	upgrade_page.show()


func show_camp() -> void:
	upgrade_page.hide()
	camp_page.show()


func preview_plant(id: int) -> void:
	result.add_theme_color_override("font_color", INK)
	var level := RoguelikeRun.plant_level(id)
	if RoguelikeRun.camp_service_used():
		return
	if not RoguelikeRun.camp_can_upgrade(id):
		clear_comparison()
		result.text = "%s已有 %d 级。火堆仅可强化 1 级植物。" % [Rules.PLANTS[id], level]
		return
	for plant in plant_tiles:
		plant_tiles[plant].button.self_modulate = Color("#c6e5aa") if plant == id else Color.WHITE
	result.text = "强化预览"
	confirm_upgrade.disabled = false
	display_comparison(id, level, level + 1)


func upgrade_plant(id: int) -> void:
	if not RoguelikeRun.camp_can_upgrade(id) or RoguelikeRun.camp_service_used():
		return
	var before := RoguelikeRun.plant_level(id)
	if not RoguelikeRun.buy_camp_upgrade(id):
		return
	update_balances()
	var after := RoguelikeRun.plant_level(id)
	result.add_theme_color_override("font_color", INK)
	result.text = "已强化"
	var comparison := display_comparison(id, before, after)
	UpgradeAnimation.play(comparison, before, after)


func clear_comparison() -> void:
	for child in comparison_slot.get_children():
		comparison_slot.remove_child(child)
		child.queue_free()
	comparison_source = -1


func display_comparison(id: int, before: int, after: int) -> Control:
	if comparison_source == id and comparison_slot.get_child_count() > 0:
		return comparison_slot.get_child(0) as Control
	clear_comparison()
	comparison_source = id
	return UpgradeComparison.attach(comparison_slot, id, before, after)


func update_balances() -> void:
	var data := RoguelikeRun.run_data
	var amount := RoguelikeRun.camp_healing_amount()
	update_resources(silver_label)
	update_resources(upgrade_silver)
	var used := RoguelikeRun.camp_service_used()
	confirm_upgrade.disabled = used or comparison_source < 0
	price_label.text = "本次火堆机会已使用" if used else "本次强化免费"
	upgrade.disabled = used or not data.collection.any(RoguelikeRun.camp_can_upgrade)
	var choices := RoguelikeRun.camp_graft_options().size()
	convert_graft.disabled = used or choices == 0
	var convert_value := convert_graft.find_child("ServiceValue", true, false) as Label
	convert_value.text = "%d 选 1" % choices if choices > 0 else "暂无可转换植物"
	var healing := mini(amount, data.max_health - data.health)
	var healing_value := replenish.find_child("ServiceValue", true, false) as Label
	healing_value.text = "生命已满" if data.health == data.max_health else "+%d" % healing
	replenish.disabled = used or healing == 0
	replenish.tooltip_text = "当前难度的火堆无法恢复生命" if amount == 0 else "本次最多恢复 %d 点生命" % amount
	for id: int in plant_tiles:
		var seed: Dictionary = plant_tiles[id]
		var level := RoguelikeRun.plant_level(id)
		seed.card.sun_cost = Rules.plant_level_price(seed.base_cost, level)
		seed.caption.text = "%s\n%d 级" % [Rules.PLANTS[id], level]
		seed.caption.add_theme_color_override("font_color", Rules.plant_level_color(level, true, INK))
		seed.button.disabled = used
		seed.button.self_modulate = Color("#d7c7aa") if level > 1 else Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if upgrade_page.visible:
			show_camp()
		else:
			submitted.emit(false)
		get_viewport().set_input_as_handled()
