extends CanvasLayer

signal submitted(value)
const COLORS := [Color("#fff8e8"), Color("#9ad6ff"), Color("#edb6ff"), Color("#ffd667")]
const Rules = preload("res://scripts/roguelike/roguelike_rules.gd")
const RAINBOW_TEXT = preload("res://scripts/roguelike/rainbow_text.gdshader")
const MODIFIER_RARITY_NAMES := ["普通", "稀有", "传说", "彩虹"]
const MODIFIER_RARITY_COLORS := [Color("#f5f5ff"), Color("#79caff"), Color("#ffcf60"), Color.WHITE]
const ORIGINAL_THEME := preload("res://data/PVZ_theme.tres")
const EXPEDITION_FONT := preload("uid://dqb8lum530s2f")
const STONE_FRAME := preload("res://assets/image/ui/ui_main_game_menu/UI_BG/dialog_BG.png")
const STONE_FRAME_SILL_HEIGHT := 44.0
const MODIFIER_TAG_HINT := &"modifier_tag_hint"
const TAG_TOOLTIP_WIDTH := 480.0
var use_original_style := false
var minimum_width := 800.0
var background_texture: Texture2D
var box: VBoxContainer
var tag_tooltip: PanelContainer
var tag_tooltip_text: Label
var tag_tooltip_source: Control
var tag_tooltip_at := 0
var tag_tooltip_delay_msec := 0

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS

	if background_texture != null:
		var backdrop := TextureRect.new()
		backdrop.texture = background_texture
		backdrop.z_index = -2
		backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("#16120994") if use_original_style else Color("#101b18e8")
	if background_texture != null:
		shade.color = Color("#1b140c40")
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = minimum_width
	center.add_child(panel)
	if use_original_style:
		panel.theme = ORIGINAL_THEME
		var content_margins := StyleBoxEmpty.new()
		content_margins.set_content_margin(SIDE_LEFT, 52)
		content_margins.set_content_margin(SIDE_RIGHT, 52)
		content_margins.set_content_margin(SIDE_TOP, 76)
		content_margins.set_content_margin(SIDE_BOTTOM, STONE_FRAME_SILL_HEIGHT + 2.0)
		panel.add_theme_stylebox_override("panel", content_margins)
		panel.draw.connect(draw_stone_frame.bind(panel))
	else:
		var surface := StyleBoxFlat.new()
		surface.bg_color = Color("#23352c")
		surface.border_color = Color("#71846a")
		surface.set_border_width_all(1)
		surface.set_corner_radius_all(16)
		for side in [SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT]:
			surface.set_content_margin(side, 23)
		panel.add_theme_stylebox_override("panel", surface)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 11)
	panel.add_child(box)

func heading(title: String, description := "") -> Label:
	var heading_label := line(box, title, 27, Color("#f6e2aa"))
	if use_original_style:
		heading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not description.is_empty():
		var description_label := line(box, description, 16, Color("#c4d6bf"))
		if use_original_style:
			description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return heading_label

func line(parent: Control, value: String, font_size := 17, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", EXPEDITION_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if use_original_style:
		label.add_theme_color_override("font_outline_color", Color("#201a17"))
		label.add_theme_color_override("font_shadow_color", Color("#201a17"))
		label.add_theme_constant_override("outline_size", 3)
	parent.add_child(label)
	return label

func row() -> HBoxContainer:
	var container := HBoxContainer.new()
	container.add_theme_constant_override("separation", 10)
	box.add_child(container)
	return container

func button(parent: Control, value: String, action: Callable, height := 40,
		cue: StringName = &"buttonclick") -> Button:
	var result := Button.new()
	style_button(result, value, height, use_original_style)
	SoundManager.connect_ui_click(result, cue)
	result.pressed.connect(action)
	parent.add_child(result)
	return result

func reward_row(options: Array[Dictionary]) -> void:
	var container := row()
	for i in options.size():
		var option := options[i]
		var card := relic_frame(container, 215 if options.size() > 3 else 235)
		modifier_rarity_label(card, option.rarity, 21)
		add_modifier_description(card, option.description, 15)
		add_modifier_coverage(card, option)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(spacer)
		var candidate := button(card, "选择", func(): submitted.emit(i), 38, &"")
		candidate.name = "RelicChoice%d" % i
		add_modifier_tag_help(card, option.description)

func add_modifier_coverage(card: VBoxContainer, modifier: Dictionary) -> void:
	if RoguelikeRun.run_data == null:
		return
	var description: String = modifier.description
	var pattern := RegEx.new()
	pattern.compile("[\\[［]([^\\]］]+)[\\]］]")
	var labels := {}
	for captured in pattern.search_all(description):
		var tag := captured.get_string(1)
		if tag not in ["转瞬", "支援"]:
			labels[tag] = "覆盖"
	if modifier.has("cross"):
		labels.clear()
		labels[modifier.cross.source] = "触发"
		labels[modifier.cross.target] = "受益"
	elif "也被视为" in description and not labels.is_empty():
		var source: String = labels.keys()[0]
		labels.clear()
		labels[source] = "覆盖"
	for tag: String in labels:
		var plants := RoguelikeRun.run_data.collection.filter(func(id: int): return tag in RoguelikeRun.plant_tags(id))
		var strip := HBoxContainer.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_constant_override("separation", 3)
		card.add_child(strip)
		var accent := Color("#b7d39f") if labels[tag] == "覆盖" else Color("#ebc795")
		var caption := line(strip, labels[tag] + " " + tag, 11, accent)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for id: int in plants.slice(0, 4):
			if not AllCards.all_plant_card_prefabs.has(id):
				continue
			var frame := Control.new()
			frame.custom_minimum_size = Vector2(18, 25)
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strip.add_child(frame)
			var seed: Card = AllCards.all_plant_card_prefabs[id].duplicate()
			frame.add_child(seed)
			seed.scale = Vector2.ONE * 0.34
			seed.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seed.button.hide()
			var corners := Control.new()
			corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frame.add_child(corners)
			corners.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			corners.draw.connect(draw_coverage_corners.bind(corners, accent))
		if plants.is_empty() or plants.size() > 4:
			var more := line(strip, "暂无" if plants.is_empty() else "+%d" % (plants.size() - 4), 11)
			more.mouse_filter = Control.MOUSE_FILTER_IGNORE


func draw_coverage_corners(frame: Control, tint: Color) -> void:
	frame.draw_polyline(PackedVector2Array([Vector2(7, 0), Vector2(0, 0), Vector2(0, 7)]), tint, 1.2, true)
	var end := frame.size - Vector2(1, 1)
	frame.draw_polyline(PackedVector2Array([end - Vector2(7, 0), end, end - Vector2(0, 7)]), tint, 1.2, true)


func add_modifier_tag_help(card: VBoxContainer, description: String) -> void:
	var help := modifier_tag_help(description)
	if help.is_empty():
		return
	var frame := card.get_parent() as PanelContainer
	frame.set_meta(MODIFIER_TAG_HINT, help)
	if is_instance_valid(tag_tooltip):
		return

	tag_tooltip_delay_msec = roundi(float(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec", 0.5)) * 500.0)
	tag_tooltip = PanelContainer.new()
	tag_tooltip.name = "ModifierTagTooltip"
	tag_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_tooltip.z_index = 100
	tag_tooltip.add_theme_stylebox_override("panel", modifier_frame_style(12))
	add_child(tag_tooltip)
	tag_tooltip_text = line(tag_tooltip, "", 16, Color("#fff4d6"))
	tag_tooltip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_tooltip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag_tooltip_text.custom_minimum_size.x = minf(TAG_TOOLTIP_WIDTH, get_viewport().get_visible_rect().size.x - 44)
	tag_tooltip.hide()


func _process(_delta: float) -> void:
	if not is_instance_valid(tag_tooltip):
		return
	var source := hovered_modifier_tag_source()
	if source != tag_tooltip_source:
		tag_tooltip_source = source
		tag_tooltip.hide()
		tag_tooltip_at = Time.get_ticks_msec() + tag_tooltip_delay_msec
	if source == null or Time.get_ticks_msec() < tag_tooltip_at:
		return
	if not tag_tooltip.visible:
		tag_tooltip_text.text = String(source.get_meta(MODIFIER_TAG_HINT))
		tag_tooltip.reset_size()
		tag_tooltip.show()
	var mouse := get_viewport().get_mouse_position()
	var window := get_viewport().get_visible_rect()
	var size := tag_tooltip.get_combined_minimum_size()
	var margin := Vector2(8, 8)
	var target := mouse + Vector2(18, 21)
	if target.y + size.y + margin.y > window.end.y:
		target.y = mouse.y - size.y - 12
	tag_tooltip.position = target.clamp(window.position + margin, (window.end - size - margin).max(window.position + margin))


func hovered_modifier_tag_source() -> Control:
	if not visible:
		return null
	var hovered := get_viewport().gui_get_hovered_control()
	while is_instance_valid(hovered) and is_ancestor_of(hovered):
		if hovered.has_meta(MODIFIER_TAG_HINT):
			return hovered
		hovered = hovered.get_parent_control()
	return null


static func modifier_tag_help(description: String) -> String:
	if "[" not in description and "［" not in description:
		return ""
	var bracketed := RegEx.create_from_string("\\[([^\\[\\]]+)\\]|［([^［］]+)］")
	var lines := PackedStringArray()
	var shown := {}
	for found in bracketed.search_all(description):
		var tag := (found.get_string(1) + found.get_string(2)).strip_edges()
		if shown.has(tag):
			continue
		shown[tag] = true
		match tag:
			"支援":
				lines.append("［支援］带上出战卡槽即可生效，无需种下。")
			"转瞬":
				lines.append("［转瞬］拾取后可免费种植一次的临时植物卡。")
			_:
				var names := PackedStringArray()
				for plant: int in Rules.PLANTS:
					if plant not in Rules.PLANT_REWARD_EXCLUSIONS and tag in RoguelikeRun.plant_tags(plant):
						names.append(Rules.PLANTS[plant])
				for start in range(0, names.size(), 6):
					var prefix := "［%s］" % tag if start == 0 else "　"
					lines.append(prefix + "、".join(names.slice(start, start + 6)))
	return "\n".join(lines)


func relic_frame(parent: Control, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", modifier_frame_style(10))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	return column


static func modifier_frame_style(padding: float) -> StyleBoxTexture:
	var frame := ORIGINAL_THEME.get_stylebox("panel", "PanelContainerButtonBG").duplicate() as StyleBoxTexture
	frame.modulate_color = Color("#a2a0bd")
	for side in [SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT]:
		frame.set_content_margin(side, padding)
	return frame

static func modifier_rarity_index(rarity: int) -> int:
	# The existing purple and gold tiers share the Legendary presentation.
	return 3 if rarity == Rules.RAINBOW_RARITY else mini(rarity, 2)

func modifier_rarity_label(parent: Control, rarity: int, font_size: int, suffix := "") -> Label:
	var index := modifier_rarity_index(rarity)
	var title := line(parent, MODIFIER_RARITY_NAMES[index] + suffix, font_size, MODIFIER_RARITY_COLORS[index])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if rarity == Rules.RAINBOW_RARITY:
		style_rainbow(title)
	return title

static func style_rainbow(title: Label) -> void:
	title.add_theme_color_override("font_color", Color.WHITE)
	var material := ShaderMaterial.new()
	material.shader = RAINBOW_TEXT
	if title.text.length() <= 2:
		material.set_shader_parameter("cycles_per_screen", 14.0)
	title.material = material

static func style_dream_box(title: Label, gift: TextureRect = null) -> void:
	title.add_theme_color_override("font_color", Color("#f7dcc2"))
	title.add_theme_color_override("font_outline_color", Color("#392842"))
	title.add_theme_constant_override("outline_size", 3)
	if gift != null:
		gift.modulate = Color.WHITE
		var stars := Control.new()
		stars.name = "DreamBoxGoldStars"
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gift.add_child(stars)
		stars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stars.draw.connect(draw_dream_box_stars.bind(stars))


static func draw_dream_box_stars(stars: Control) -> void:
	for emblem in [Vector3(-0.14, 0.20, 4.4), Vector3(0.18, -0.04, 3.0),
			Vector3(0.95, 0.12, 3.4), Vector3(1.12, 0.70, 4.8)]:
		var center := Vector2(emblem.x, emblem.y) * stars.size
		var tip: float = emblem.z
		var points := PackedVector2Array([
			center + Vector2(0, -tip), center + Vector2(tip * 0.20, -tip * 0.22),
			center + Vector2(tip * 0.75, 0), center + Vector2(tip * 0.20, tip * 0.22),
			center + Vector2(0, tip), center + Vector2(-tip * 0.20, tip * 0.22),
			center + Vector2(-tip * 0.75, 0), center + Vector2(-tip * 0.20, -tip * 0.22)])
		stars.draw_colored_polygon(points, Color("#f9dfac"))


func modifier_display(parent: Control, rarity: int, description: String, width: float,
		font_size := 15, suffix := "") -> PanelContainer:
	var card := relic_frame(parent, width)
	modifier_rarity_label(card, rarity, font_size + 3, suffix)
	add_modifier_description(card, description, font_size)
	return card.get_parent() as PanelContainer

func add_modifier_description(parent: Control, value: String, font_size: int) -> void:
	var description := line(parent, value, font_size, Color("#fff4d6"))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func scroll_region(parent: Control, height: float) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = height
	parent.add_child(scroll)
	return scroll

func draw_stone_frame(panel: PanelContainer) -> void:
	# Stretch the flat stone bands beside the crest, keeping the crest and corners at their original width.
	var source_x := PackedFloat32Array([0, 48, 58, 250, 269, STONE_FRAME.get_width()])
	var source_y := PackedFloat32Array([0, 90, 200, STONE_FRAME.get_height()])
	var crest_width := source_x[3] - source_x[2]
	var crest_left := floorf((panel.size.x - crest_width) * 0.5)
	var right_edge_width := source_x[5] - source_x[4]
	var panel_x := PackedFloat32Array([0, source_x[1], crest_left, crest_left + crest_width,
		panel.size.x - right_edge_width, panel.size.x])
	var panel_y := PackedFloat32Array([0, source_y[1], panel.size.y - STONE_FRAME_SILL_HEIGHT, panel.size.y])
	for row_index in range(source_y.size() - 1):
		for column_index in range(source_x.size() - 1):
			var source := Rect2(source_x[column_index], source_y[row_index],
				source_x[column_index + 1] - source_x[column_index],
				source_y[row_index + 1] - source_y[row_index])
			var destination := Rect2(panel_x[column_index], panel_y[row_index],
				panel_x[column_index + 1] - panel_x[column_index],
				panel_y[row_index + 1] - panel_y[row_index])
			panel.draw_texture_rect_region(STONE_FRAME, destination, source)

static func style_button(button: Button, value: String, height: int, original: bool) -> void:
	button.text = value
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_focus_color", Color("#ffe5a4"))
	button.custom_minimum_size.y = height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_font_override("font", EXPEDITION_FONT)
	if not original:
		return
	button.theme = ORIGINAL_THEME
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var frame := ORIGINAL_THEME.get_stylebox("panel", "PanelContainerButtonBG") as StyleBoxTexture
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := frame.duplicate() as StyleBoxTexture
		if state == "hover": style.modulate_color = Color("#fff1b5")
		if state == "pressed": style.modulate_color = Color("#b6e078")
		if state == "disabled": style.modulate_color = Color("#9c8d7f")
		for side in [SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM, SIDE_LEFT]:
			style.set_content_margin(side, 9)
		button.add_theme_stylebox_override(state, style)


static func style_confirmation(dialog: ConfirmationDialog) -> void:
	dialog.get_label().add_theme_font_override("font", EXPEDITION_FONT)
	dialog.get_ok_button().add_theme_font_override("font", EXPEDITION_FONT)
	dialog.get_cancel_button().add_theme_font_override("font", EXPEDITION_FONT)
	SoundManager.connect_ui_click(dialog.get_ok_button())
	SoundManager.connect_ui_click(dialog.get_cancel_button())
