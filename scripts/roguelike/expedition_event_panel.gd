extends "res://scripts/roguelike/expedition_paper.gd"

const Events := preload("res://scripts/roguelike/expedition_events.gd")
const PAPER_LIGHT := Color("#f2deb5")
const ACTION_INK := Color("#426250")

var header_balance: Label
var illustration: TextureRect
var title_label: Label
var story_label: Label
var footer: Label
var actions: VBoxContainer


func _ready() -> void:
	name = "ExpeditionEvent"
	build_route_sheet()
	var header := route_title(box, "")
	title_label = header.get_child(0)
	header_balance = route_resources(header)
	reserve_back_space(header)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 22)
	box.add_child(columns)

	illustration = TextureRect.new()
	illustration.name = "EventIllustration"
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	illustration.size_flags_stretch_ratio = 0.94
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(illustration)
	var wash := ShaderMaterial.new()
	wash.shader = preload("res://scripts/roguelike/textbook_ink.gdshader")
	illustration.material = wash
	var rule := ColorRect.new()
	rule.color = Color("#ad8862")
	rule.custom_minimum_size.x = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.06
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	style_scrollbar(scroll.get_v_scroll_bar())

	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 13)
	scroll.add_child(words)

	story_label = ink_label(words, "", 17)
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_label.add_theme_constant_override("line_spacing", 6)

	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	words.add_child(actions)
	footer = ink_label(words, "", 14)
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_color_override("font_color", ACTION_INK)


func offer(id: String, story: String, choices: Array[Dictionary], balances: String) -> void:
	var event: Array = Events.ENTRIES[id]
	illustration.texture = Events.illustration(id)
	title_label.text = event[0]
	story_label.text = story
	update_resources(header_balance)
	footer.visible = RoguelikeRun.run_data == null
	footer.text = balances
	for option in actions.get_children():
		actions.remove_child(option)
		option.queue_free()
	for choice in choices:
		add_choice(choice)


func add_choice(choice: Dictionary) -> void:
	var option := Button.new()
	option.name = "EventOption%d" % int(choice.index)
	option.accessibility_name = choice.title
	option.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	option.disabled = not choice.reason.is_empty()
	style_paper_button(option)
	option.add_theme_stylebox_override("disabled", paper_style(Color("#ddcaa9"), Color("#a58d70"), 4))
	actions.add_child(option)

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	option.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 13
	content.offset_right = -13
	content.offset_top = 8
	content.offset_bottom = -8
	content.add_theme_constant_override("separation", 3)
	var title := ink_label(content, choice.title, 20)
	title.add_theme_color_override("font_color", ACTION_INK if not option.disabled else FIELD_INK)
	var detail := ink_label(content, choice.description, 16)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if option.disabled:
		detail.add_theme_color_override("font_color", FIELD_INK)
		var reason := ink_label(content, choice.reason, 14)
		reason.add_theme_color_override("font_color", Color("#864535"))
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var measure := func(): option.custom_minimum_size.y = maxf(55.0, content.get_combined_minimum_size().y + 16.0)
	content.minimum_size_changed.connect(measure)
	measure.call()
	option.pressed.connect(func(): submitted.emit(choice.index))
	SoundManager.connect_ui_click(option, &"tap")
