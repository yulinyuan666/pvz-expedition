extends "res://scripts/roguelike/expedition_paper.gd"

const Characters := preload("res://scripts/roguelike/expedition_characters.gd")
const PORTRAITS := preload("res://assets/image/ui/expedition/character_portraits.png")
const ROBOT_PORTRAIT := preload("res://assets/image/ui/expedition/robot_dave_walnut.png")
const WATCHER_PORTRAIT := preload("res://assets/image/ui/expedition/watcher_dave_bell.png")
const GARDENER_PORTRAIT := preload("res://assets/image/ui/expedition/gardener_dave_seedling.png")
const FROG_PORTRAIT := preload("res://assets/image/ui/expedition/frog_portrait.png")

var stamp: Label
var difficulty_tween: Tween
const CHANGES := [
	"无特殊调整", "开局 2 座墓碑，每 30 秒新增 1 座", "开局墓碑增加至 4 座",
	"墓碑生成间隔缩短至 27 秒", "开局赠送墓碑吞噬者", "旗帜波时每座墓碑冒出 1 名僵尸",
	"墓碑扩展至全场，间隔缩短至 24 秒", "僵尸啃食速度提高 30%", "开局阳光减少 50",
	"火堆最多恢复 30 点生命", "火堆最多恢复 20 点生命，商店涨价 15%",
	"首领战后选择诅咒，三选一", "首领战后诅咒由三选一变为二选一",
	"开局增加一次诅咒三选一", "墓碑吞噬者价格增加 25 阳光", "以 70% 生命开始游戏"
] + Characters.LATE_DIFFICULTY_RULES
var selected := Characters.WARRIOR
var history: ConfigFile
var history_panel: CanvasLayer
var difficulty := Characters.DEFAULT_DIFFICULTY
var portrait: TextureRect
var character_name: Label
var health_label: Label
var story: Label
var trait_label: Label
var difficulty_name: Label
var difficulty_info: Array[Label] = []
var previous_difficulty: Button
var next_difficulty: Button
var character_buttons: Dictionary[String, Button] = {}
var portrait_regions: Dictionary[String, AtlasTexture] = {}


func _ready() -> void:
	name = "ExpeditionCharacterSelect"
	build_route_sheet()
	history = RoguelikeRun.VictoryHistory.load_history(RoguelikeRun.checkpoint_path().get_base_dir())
	box.add_theme_constant_override("separation", 8)
	route_title(box, "选择远征角色")

	var hero := row()
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero.add_theme_constant_override("separation", 24)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 1.55
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 6)
	hero.add_child(info)
	character_name = ink_label(info, "", 33)
	character_name.name = "CharacterName"
	health_label = ink_label(info, "", 20)
	health_label.name = "StartingHealth"
	health_label.add_theme_color_override("font_color", Color("#913f31"))
	story = ink_label(info, "", 16)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var trait_panel := PanelContainer.new()
	info.add_child(trait_panel)
	trait_panel.add_theme_stylebox_override("panel", paper_style(Color("#e4cd9b"), FIELD_INK, 9))
	var trait_words := VBoxContainer.new()
	trait_panel.add_child(trait_words)
	var trait_heading := ink_label(trait_words, "初始词条", 16)
	trait_heading.add_theme_color_override("font_color", FIELD_INK)
	trait_label = ink_label(trait_words, "", 18)
	trait_label.name = "CharacterTrait"
	trait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var portrait_area := CenterContainer.new()
	portrait_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_child(portrait_area)
	portrait = TextureRect.new()
	portrait.name = "CharacterPortrait"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.custom_minimum_size = Vector2(250, 164)
	portrait_area.add_child(portrait)

	build_character_cards()
	build_difficulty()
	var actions := row()
	var back := button(actions, "返回", func(): submitted.emit({}), 37, &"tap")
	style_paper_button(back)
	back.custom_minimum_size.x = 108
	back.size_flags_horizontal = Control.SIZE_FILL
	var history_button := button(actions, "通关记录", show_history, 37, &"tap")
	style_paper_button(history_button)
	history_button.custom_minimum_size.x = 118
	history_button.size_flags_horizontal = Control.SIZE_FILL
	var random_button := button(actions, "随机角色", select_random_character, 37, &"tap")
	random_button.name = "RandomExpeditionCharacter"
	random_button.custom_minimum_size.x = 120
	random_button.size_flags_horizontal = Control.SIZE_FILL
	style_paper_button(random_button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(gap)
	var confirm := button(actions, "确认出发", func(): submitted.emit({"character": selected, "difficulty": difficulty}), 37, &"seedlift")
	confirm.name = "ConfirmExpeditionCharacter"
	style_paper_button(confirm)
	confirm.add_theme_stylebox_override("normal", paper_style(Color("#aebe8b"), Color("#66754c"), 5))
	confirm.custom_minimum_size.x = 146
	confirm.size_flags_horizontal = Control.SIZE_FILL
	select_character(selected)
	set_difficulty(difficulty)
	character_buttons[selected].grab_focus()


func build_character_cards() -> void:
	var choices := row()
	var group := ButtonGroup.new()
	var index := 0
	var sheet_size := PORTRAITS.get_size()
	var column := floorf(sheet_size.x / 3.0)
	for id: String in Characters.CHARACTERS:
		var data: Dictionary = Characters.CHARACTERS[id]
		var art := AtlasTexture.new()
		art.atlas = PORTRAITS
		art.region = Rect2(index * column, sheet_size.y * 0.12, column, sheet_size.y * 0.84)
		art.filter_clip = true
		var icon := AtlasTexture.new()
		icon.atlas = PORTRAITS
		icon.region = Rect2(index * column + column * 0.12, sheet_size.y * 0.13, column * 0.75, column * 0.75)
		icon.filter_clip = true
		if id == Characters.HUNTER:
			art.region = Rect2(column * 1.045, sheet_size.y * 0.12, column * 0.88, sheet_size.y * 0.84)
		elif id == Characters.ROBOT:
			var size := ROBOT_PORTRAIT.get_size()
			art.atlas = ROBOT_PORTRAIT
			art.region = Rect2(0.0, size.y * 0.06, size.x, size.y * 0.88)
			icon.atlas = ROBOT_PORTRAIT
			icon.region = Rect2(size.x * 0.24, size.y * 0.16, size.x * 0.6, size.x * 0.6)
		elif id == Characters.WATCHER:
			var size := WATCHER_PORTRAIT.get_size()
			art.atlas = WATCHER_PORTRAIT
			art.region = Rect2(Vector2(0.035, 0.098) * size, Vector2(0.93, 0.845) * size)
			icon.atlas = WATCHER_PORTRAIT
			var head_width := size.x * 0.73
			icon.region = Rect2(Vector2(0.05, 0.10) * size, Vector2(head_width, head_width))
		elif id == Characters.GARDENER:
			var size := GARDENER_PORTRAIT.get_size()
			art.atlas = GARDENER_PORTRAIT
			art.region = Rect2(Vector2(0.03, 0.09) * size, Vector2(0.95, 0.86) * size)
			icon.atlas = GARDENER_PORTRAIT
			icon.region = Rect2(Vector2(0.10, 0.18) * size, Vector2.ONE * size.x * 0.67)
		elif id == Characters.FROG:
			var size := FROG_PORTRAIT.get_size()
			art.atlas = FROG_PORTRAIT
			art.region = Rect2(Vector2.ZERO, size)
			icon.atlas = FROG_PORTRAIT
			var face_size := size.x * 0.42
			icon.region = Rect2(Vector2(0.29, 0.01) * size, Vector2(face_size, face_size))
		portrait_regions[id] = art
		var cue := &"frog_select" if id == Characters.FROG else &"tap"
		var choice := button(choices, data.name, select_character.bind(id), 55, cue)
		choice.name = "Character_" + id
		var best: Dictionary = history.get_value("best", id, {})
		if not best.is_empty():
			var medal := make_wax_medal(int(best.difficulty), 24.0)
			choice.add_child(medal)
			medal.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			medal.offset_left = -25
			medal.offset_right = -1
			medal.offset_top = -5
			medal.offset_bottom = 19
			choice.tooltip_text = "最高通关难度 %d" % int(best.difficulty)
		choice.icon = icon
		choice.expand_icon = true
		choice.add_theme_constant_override("icon_max_width", 36)
		choice.add_theme_constant_override("h_separation", 5)
		choice.toggle_mode = true
		choice.button_group = group
		style_paper_button(choice)
		choice.add_theme_stylebox_override("pressed", paper_style(Color("#eedcb3"), data.color, 7))
		character_buttons[id] = choice
		index += 1


func make_wax_medal(difficulty: int, diameter: float) -> Control:
	var medal := Control.new()
	medal.name = "VictoryWaxSeal"
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.custom_minimum_size = Vector2.ONE * diameter
	var number := ink_label(medal, str(difficulty), roundi(diameter * 0.53))
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number.add_theme_color_override("font_color", Color("#f8d2a2"))
	medal.draw.connect(draw_wax_medal.bind(medal))
	return medal


func draw_wax_medal(medal: Control) -> void:
	var center := medal.size * 0.5
	var radius := minf(center.x, center.y) - 1.0
	if radius <= 0:
		return
	var edge := PackedVector2Array()
	for i in 42:
		var angle := TAU * i / 42.0
		var pressure := 0.96 + 0.04 * sin(9.0 * angle) + 0.015 * sin(3.0 * angle + 1.0)
		edge.append(center + Vector2.from_angle(angle) * radius * pressure)
	medal.draw_colored_polygon(edge, Color("#aa5747"))
	edge.append(edge[0])
	medal.draw_polyline(edge, Color("#71392f"), 1.3, true)
	medal.draw_arc(center, radius * 0.77, 0.0, TAU, 38, Color("#d68465"), 0.9, true)


func show_history() -> void:
	if is_instance_valid(history_panel):
		return
	var screen := RoguelikeRun.RunPanel.new()
	history_panel = screen
	screen.use_original_style = true
	add_child(screen)
	screen.layer = layer + 1
	screen.heading("远征通关记录")
	var scroll := screen.scroll_region(screen.box, 350)
	var list := VBoxContainer.new()
	scroll.add_child(list)
	var best: Dictionary = history.get_value("best", selected, {})
	if not best.is_empty():
		add_history_entry(screen, list, best, "该角色最高难度")
	var recent: Array = history.get_value("victories", "recent", [])
	for entry: Dictionary in recent:
		add_history_entry(screen, list, entry, "近期通关")
	if best.is_empty() and recent.is_empty():
		screen.line(list, "暂无通关记录")
	screen.button(screen.row(), "关闭", close_history)


func close_history() -> void:
	history_panel.hide()
	history_panel.queue_free()
	history_panel = null


func add_history_entry(screen: CanvasLayer, list: VBoxContainer, entry: Dictionary, prefix: String) -> void:
	var label := "%s　%s　%s　难度 %d" % [prefix, entry.date, Characters.CHARACTERS[entry.character].name, entry.difficulty]
	var content := VBoxContainer.new()
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	list.add_child(heading)
	var medal := make_wax_medal(int(entry.difficulty), 28.0)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(medal)
	var toggle: Button = screen.button(heading, label, func(): content.visible = not content.visible)
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(content)
	content.hide()
	var path: Dictionary = entry.route
	var kinds: Dictionary = entry.get("route_kinds", {})
	var route := PackedStringArray()
	var legacy := int(entry.get("route_version", 0)) < RoguelikeRun.ROUTE_VERSION
	for index in (30 if legacy else RoguelikeRun.LEVEL_COUNT):
		if path.has(str(index)):
			var kind: String = kinds.get(str(index), "")
			var name: String = RoguelikeRun.Route.LABELS.get(kind, "%d列" % (int(path[str(index)]) + 1))
			@warning_ignore("integer_division")
			var address := "%d-%d" % [index / 10 + 1, index % 10 + 1] if legacy else RoguelikeRun.Route.address(index)
			route.append("%s %s" % [address, name])
	var plants := PackedStringArray()
	for plant: Dictionary in entry.plants:
		plants.append(Rules.plant_level_name(Rules.PLANTS[plant.id], plant.level))
	var summary: Label = screen.line(content, "种子 %s　生命 %d/%d\n阵容　%s\n路线　%s" % [
		entry.seed, entry.health, entry.max_health, "、".join(plants), " → ".join(route)], 14)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size.x = 690
	for id: String in entry.modifiers:
		if Rules.RELICS.has(id):
			var words: Label = screen.line(content, "×%d　%s" % [entry.modifiers[id], Rules.RELICS[id].description], 14)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for id: String in entry.event_modifiers:
		if RoguelikeRun.Events.EVENT_RELICS.has(id):
			var words: Label = screen.line(content, RoguelikeRun.Events.EVENT_RELICS[id].description, 14)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func build_difficulty() -> void:
	var controls := row()
	previous_difficulty = button(controls, "‹", func(): set_difficulty(difficulty - 1), 38, &"tap")
	previous_difficulty.name = "PreviousDifficulty"
	previous_difficulty.accessibility_name = "降低难度"
	next_difficulty = button(controls, "›", func(): set_difficulty(difficulty + 1), 38, &"tap")
	next_difficulty.name = "NextDifficulty"
	next_difficulty.accessibility_name = "提高难度"
	for arrow in [previous_difficulty, next_difficulty]:
		style_paper_button(arrow)
		arrow.custom_minimum_size.x = 45
		arrow.size_flags_horizontal = Control.SIZE_FILL
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(details)
	controls.move_child(next_difficulty, -1)
	difficulty_name = ink_label(details, "", 21)
	difficulty_name.name = "DifficultyName"
	difficulty_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rules := HBoxContainer.new()
	rules.name = "DifficultyRules"
	rules.add_theme_constant_override("separation", 22)
	details.add_child(rules)
	for column in 2:
		var description := ink_label(rules, "", 13)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		difficulty_info.append(description)


func select_random_character() -> void:
	var candidates := Characters.CHARACTERS.keys()
	candidates.erase(selected)
	select_character(candidates.pick_random())
	character_buttons[selected].grab_focus()
	var tile: Button = character_buttons[selected]
	stamp = ink_label(tile, "选", 17)
	stamp.position = Vector2(27, -5)
	stamp.size = Vector2(27, 27)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_theme_stylebox_override("normal", paper_style(Color("#93552a"), INK, 1))
	stamp.add_theme_color_override("font_color", Color("#fff0c5"))
	stamp.pivot_offset = stamp.size * 0.5
	stamp.rotation = -0.18
	stamp.scale = Vector2.ONE * 1.8
	var press := stamp.create_tween()
	press.tween_property(stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	press.tween_interval(0.75)
	press.tween_property(stamp, "modulate:a", 0.0, 0.2)
	press.tween_callback(stamp.queue_free)


func select_character(id: String) -> void:
	var data: Dictionary = Characters.CHARACTERS[id]
	if is_instance_valid(stamp):
		stamp.queue_free()
	selected = id
	for role in character_buttons:
		character_buttons[role].set_pressed_no_signal(role == id)
	character_name.text = data.name
	character_name.add_theme_color_override("font_color", data.color)
	update_starting_health()
	story.text = data.story
	trait_label.text = data["trait"]
	portrait.texture = portrait_regions[id]


func set_difficulty(value: int) -> void:
	var previous := difficulty
	difficulty = clampi(value, 0, Characters.MAX_DIFFICULTY)
	difficulty_name.text = "难度 %d" % difficulty
	if difficulty_tween:
		difficulty_tween.kill()
	difficulty_name.remove_theme_color_override("font_color")
	if difficulty != previous:
		var change: String = CHANGES[difficulty]
		if difficulty < previous:
			change = "取消：" + CHANGES[previous]
			if previous in [2, 3, 6, 10, 12]:
				change = {2: "开局墓碑恢复至 2 座", 3: "墓碑生成间隔恢复至 30 秒",
					6: "墓碑仅在右半场生成，间隔恢复至 27 秒", 10: "火堆最多恢复 30 点生命，取消商店涨价",
					12: "首领战后诅咒由二选一变为三选一"}[previous]
		difficulty_name.text += "　" + change
		difficulty_name.add_theme_color_override("font_color", Color("#993e25"))
		difficulty_tween = create_tween()
		difficulty_tween.tween_interval(2.0)
		difficulty_tween.tween_callback(func():
			difficulty_name.text = "难度 %d" % difficulty
			difficulty_name.remove_theme_color_override("font_color")
		)
	var rules := Characters.difficulty_description(difficulty).split("\n")
	var middle := ceili(rules.size() * 0.5)
	difficulty_info[0].text = "\n".join(rules.slice(0, middle))
	difficulty_info[1].text = "\n".join(rules.slice(middle))
	update_starting_health()
	previous_difficulty.disabled = difficulty == 0
	next_difficulty.disabled = difficulty == Characters.MAX_DIFFICULTY


func update_starting_health() -> void:
	if selected.is_empty():
		return
	var maximum: int = Characters.CHARACTERS[selected].health
	health_label.text = "生命 %d/%d" % [Characters.starting_health(maximum, difficulty), maximum]


func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(history_panel):
		if event.is_action_pressed("ui_cancel"):
			close_history()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		submitted.emit({})
