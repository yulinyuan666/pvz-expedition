extends "res://scripts/roguelike/run_panel.gd"

const Boxes = preload("res://scripts/roguelike/modifier_boxes.gd")
const GIFT := preload("res://assets/image/garden/Present.png")

signal close_requested

var current_box := ""
var claim_buttons: Dictionary[String, Button] = {}


func _ready() -> void:
	use_original_style = true
	minimum_width = 880
	super()
	show_boxes()


func clear_page() -> void:
	claim_buttons.clear()
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func show_boxes() -> void:
	current_box = ""
	clear_page()
	heading("词条库")
	var shelf := GridContainer.new()
	shelf.columns = 5
	shelf.add_theme_constant_override("h_separation", 11)
	shelf.add_theme_constant_override("v_separation", 9)
	box.add_child(shelf)
	for id: String in Boxes.BOXES:
		var data: Dictionary = Boxes.BOXES[id]
		var tile := button(shelf, "", show_category.bind(id), 79, &"ceramic")
		tile.name = "LibraryBox_" + id
		tile.accessibility_name = data.title
		var art := TextureRect.new()
		art.texture = GIFT
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		art.offset_left = -22
		art.offset_right = 22
		art.offset_top = 4
		art.offset_bottom = 50
		var color: Color = data.color
		art.modulate = color.lerp(Color.WHITE, 0.55)
		var tag := line(tile, data.title, 16, color)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		tag.offset_top = -29
		tag.offset_bottom = -8
		if id == "rainbow":
			style_rainbow(tag)
		elif id == "dream":
			style_dream_box(tag, art)
	var footer := row()
	if RoguelikeRun.run_data != null and not RoguelikeRun.run_data.curses.is_empty():
		button(footer, "本局诅咒", show_curses, 35)
	button(footer, "返回战场", func(): close_requested.emit(), 35).name = "LibraryClose"


func show_curses() -> void:
	clear_page()
	heading("本局诅咒")
	var scroll := scroll_region(box, 235)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for id: String in RoguelikeRun.run_data.curses:
		var curse: Array = RoguelikeRun.Curses.ENTRIES[id]
		var card := relic_frame(list, 630)
		line(card, curse[0], 19, Color("#f2a5a1"))
		add_modifier_description(card, curse[1], 16)
	button(row(), "返回词条匣", show_boxes, 35)


func show_category(id: String) -> void:
	current_box = id
	clear_page()
	var data: Dictionary = Boxes.BOXES[id]
	var title := heading(data.title)
	title.add_theme_color_override("font_color", data.color)
	if id == "rainbow":
		style_rainbow(title)
	elif id == "dream":
		title.add_theme_color_override("font_color", Color("#f7dcc2"))
	var ids := Boxes.category_ids(id)
	if id == "dream":
		ids = ids.filter(func(key): return Rules.RELICS[key].rarity < Rules.RAINBOW_RARITY)
	if ids.is_empty():
		var empty := line(box, "该词条匣暂无专属词条", 19, Color("#d7d9c7"))
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.custom_minimum_size.y = 110
	else:
		var scroll := scroll_region(box, 305)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		scroll.add_child(grid)
		for modifier: String in ids:
			add_modifier_card(grid, modifier)
	button(row(), "返回词条匣", show_boxes, 35).name = "LibraryBack"
	refresh_claim_buttons()


func add_modifier_card(grid: GridContainer, id: String) -> void:
	var data: Dictionary = Rules.RELICS[id]
	var effect: String = data.description
	if id == "sun":
		effect = "立即获得 150 阳光。"
	elif id == "slot":
		effect += " 下次选卡生效。"
	var tile := modifier_display(grid, data.rarity, effect, 226)
	var column := tile.get_child(0) as VBoxContainer
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	var claim := button(column, "", claim_modifier.bind(id), 30, &"")
	claim.name = id
	add_modifier_tag_help(column, effect)
	claim_buttons[id] = claim


func claim_modifier(id: String) -> void:
	if RoguelikeRun.reward_modal_open():
		return
	var grants := RoguelikeRun.add_experiment_relic(id)
	SoundManager.play_pickup_sfx()
	refresh_claim_buttons()
	await RoguelikeRun.show_bonus_rewards(grants)
	refresh_claim_buttons()


func refresh_claim_buttons() -> void:
	for id in claim_buttons:
		var claim: Button = claim_buttons[id]
		var limit: int = Rules.RELICS[id].max_stack
		if limit > 0:
			var owned := RoguelikeRun.layer_count(id)
			claim.disabled = owned >= limit
			claim.text = ("已满层 %d/%d" if claim.disabled else "领取 %d/%d") % [owned, limit]
		else:
			claim.disabled = id == "slot" and RoguelikeRun.capacity() >= 12
			claim.text = "已满" if claim.disabled else "领取"


func go_back() -> void:
	if current_box.is_empty():
		close_requested.emit()
	else:
		show_boxes()
