extends CanvasLayer

signal plant_chosen(id: int)

const GLOW := preload("res://assets/image/ui/ui_trophy/AwardPickupGlow.png")
const UpgradeComparison := preload("res://scripts/roguelike/plant_upgrade_comparison.gd")
const PlantUpgradeAnimation := preload("res://scripts/roguelike/plant_upgrade_animation.gd")
const UI_THEME := preload("res://data/norm_ui_theme.tres")
const SEED_BOARD := preload("res://assets/image/ui/ui_card/all_card/SeedChooser_Background.png")
const SEED_SLOT := preload("res://assets/image/ui/ui_card/SeedPacketSilhouette.png")
const ALMANAC_PANEL := preload("res://scenes/almanac/almanac_character_show_panel.tscn")
const PREVIEW_BUTTON := preload("res://assets/image/ui/ui_card/SeedChooser_Button2.png")
const PREVIEW_BUTTON_HOVER := preload("res://assets/image/ui/ui_card/SeedChooser_Button2_Glow.png")
const REWARD_FONT := preload("uid://dqb8lum530s2f")
const CARD_SCALE := 1.7
const SLOT_SIZE := Vector2(50, 70) * CARD_SCALE
const CARD_GAP := 164.0
const BOARD_SIZE := Vector2(600, 294)

var claim_cue: StringName
var choice_count := 3
var cards: Array[Card] = []
var landings: Array[Vector2] = []
var card_labels: Array[Label] = []
var arrived := 0
var armed := false
var picked := false
var arranging := false
var ready_to_pick := false
var offer_all := false
var claim_all_button: Button
var shield: ColorRect
var prompt: Label
var preview: ColorRect
var upgraded_choices := {}
var compare_options := false

func _ready() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS
	prompt = Label.new()
	prompt.theme = UI_THEME
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 29)
	prompt.add_theme_font_override("font", REWARD_FONT)
	prompt.add_theme_color_override("font_color", Color("#fff2ba"))
	prompt.add_theme_color_override("font_outline_color", Color("#271608"))
	prompt.add_theme_constant_override("outline_size", 8)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.position = Vector2(0, 100)
	prompt.size.x = get_viewport().get_visible_rect().size.x
	add_child(prompt)
	prompt.hide()

func drop_card(id: int, from: Vector2, spread := 0.0, opening := false) -> void:
	var holder := Node2D.new()
	add_child(holder)
	var card: Card = AllCards.all_plant_card_prefabs[id].duplicate()
	var glow := Sprite2D.new()
	glow.texture = GLOW
	glow.scale = Vector2(0.55, 0.55)
	glow.position = SLOT_SIZE * 0.5
	holder.add_child(glow)
	holder.add_child(card)
	card.scale = Vector2.ONE * CARD_SCALE
	card.button.disabled = true
	if card.button.pressed.is_connected(card._on_button_pressed):
		card.button.pressed.disconnect(card._on_button_pressed)
	card.button.pressed.connect(pick.bind(id, holder))
	card.button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			card.button.accept_event()
			show_preview(id, holder)
	)
	cards.append(card)
	var level := RoguelikeRun.reward_plant_level(id)
	if level > RoguelikeRun.plant_level(id):
		upgraded_choices[id] = make_upgrade_choice(holder, id, level)
	card.sun_cost = RoguelikeRun.Rules.plant_level_price(card.sun_cost, level)
	card.cool_time = RoguelikeRun.Rules.plant_level_cooldown(card.cool_time, level)
	var card_label := Label.new()
	card_label.text = RoguelikeRun.Rules.plant_level_name(RoguelikeRun.Rules.PLANTS[id], level)
	if level > 1:
		card_label.add_theme_color_override("font_color", RoguelikeRun.Rules.plant_level_color(level))
	if id in RoguelikeRun.run_data.collection and not RoguelikeRun.duplicate_reward_upgrades(id):
		card_label.text += "（+150阳光）"
	card_label.add_theme_font_override("font", REWARD_FONT)
	card_label.add_theme_font_size_override("font_size", 15)
	card_label.add_theme_color_override("font_outline_color", RoguelikeRun.Rules.plant_level_outline_color(level, Color("#271608")))
	card_label.add_theme_constant_override("outline_size", 4)
	card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_label.position = Vector2((SLOT_SIZE.x - CARD_GAP) * 0.5, SLOT_SIZE.y + 4)
	card_label.size.x = CARD_GAP
	card_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_label.hide()
	holder.add_child(card_label)
	card_labels.append(card_label)

	var screen_size := get_viewport().get_visible_rect().size
	var goal := choice_position(cards.size() - 1, screen_size) if opening else landing_near(from + Vector2(spread, -12))
	landings.append(goal)
	holder.position = goal + Vector2(0, -25) if opening else from
	var peak: Vector2 = holder.position.lerp(goal, 0.5) + Vector2(0, -58)
	var toss := holder.create_tween()
	toss.tween_property(holder, "position", peak, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	toss.tween_property(holder, "position", goal, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	toss.finished.connect(func():
		arrived += 1
		update_interaction()
	)

func make_upgrade_choice(holder: Node2D, id: int, level: int) -> Button:
	var choice := Button.new()
	choice.disabled = true
	choice.custom_minimum_size = UpgradeComparison.TILE_SIZE + Vector2(10, 8)
	choice.size = choice.custom_minimum_size
	choice.position = Vector2((SLOT_SIZE.x - choice.size.x) * 0.5, 0)
	choice.hide()
	holder.add_child(choice)
	var display := UpgradeComparison.attach(choice, id, level - 1, level)
	choice.custom_minimum_size = choice.custom_minimum_size.max(display.get_combined_minimum_size() + Vector2(10, 8))
	choice.size = choice.custom_minimum_size
	choice.position.x = (SLOT_SIZE.x - choice.size.x) * 0.5
	display.position = Vector2(5, 4)
	display.reset_size()
	choice.pressed.connect(pick.bind(id, holder))
	choice.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			choice.accept_event()
			show_preview(id, holder))
	return choice


func landing_near(anchor: Vector2) -> Vector2:
	var size := get_viewport().get_visible_rect().size
	var base := anchor.clamp(Vector2(45, 178), size - Vector2(110, 120))
	for offset in [Vector2.ZERO, Vector2(-100, 0), Vector2(100, 0), Vector2(0, -110), Vector2(0, 110),
			Vector2(-200, 0), Vector2(200, 0)]:
		var spot: Vector2 = (base + offset).clamp(Vector2(45, 178), size - Vector2(110, 120))
		if not landings.any(func(other): return absf(spot.x - other.x) < SLOT_SIZE.x + 8.0 and absf(spot.y - other.y) < SLOT_SIZE.y + 8.0):
			return spot
	return Vector2(110 + 120 * landings.size(), 255)

func offer_choices(text: String, cue: StringName, count := 3, claim_all := false) -> void:
	choice_count = count
	offer_all = claim_all
	compare_options = RoguelikeRun.uncollected_plants().is_empty() and RoguelikeRun.run_data.collection.any(RoguelikeRun.plant_can_upgrade)
	claim_cue = cue
	armed = true
	shield = ColorRect.new()
	shield.color = Color("#20110678")
	add_child(shield)
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(shield, 0)

	var screen_size := get_viewport().get_visible_rect().size
	var board := Panel.new()
	var frame := StyleBoxTexture.new()
	frame.texture = SEED_BOARD
	frame.texture_margin_left = 62
	frame.texture_margin_right = 62
	frame.texture_margin_top = 35
	frame.texture_margin_bottom = 22
	board.add_theme_stylebox_override("panel", frame)
	board.size = Vector2(maxf(BOARD_SIZE.x, choice_count * (196.0 if compare_options else CARD_GAP) + 65.0), BOARD_SIZE.y)
	if offer_all:
		board.size.y += 48.0
	board.position = (screen_size - board.size) * 0.5
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	move_child(board, 1)
	prompt.text = text
	prompt.position.y = board.position.y + 54
	prompt.show()
	for i in range(choice_count):
		var socket := TextureRect.new()
		socket.texture = SEED_SLOT
		socket.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		socket.size = SLOT_SIZE
		socket.position = choice_position(i, screen_size) - board.position
		socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(socket)
	if offer_all:
		var actions := HBoxContainer.new()
		actions.position = Vector2(screen_size.x * 0.5 - 91.0, board.position.y + board.size.y - 42.0)
		actions.size.x = 182.0
		add_child(actions)
		claim_all_button = preview_button(actions, "领取全部 %d 张" % choice_count, claim_all_cards)
		actions.hide()
	update_interaction()

func choice_position(index: int, screen_size: Vector2) -> Vector2:
	return screen_size * 0.5 + Vector2((index - (choice_count - 1) * 0.5) * (196.0 if compare_options else CARD_GAP) - SLOT_SIZE.x * 0.5, -13.0)

func update_interaction() -> void:
	if not armed or cards.size() != choice_count or arrived != cards.size() or arranging:
		return
	arranging = true
	var screen_size := get_viewport().get_visible_rect().size
	var move := create_tween().set_parallel()
	for i in cards.size():
		move.tween_property(cards[i].get_parent(), "position", choice_position(i, screen_size), 0.25) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await move.finished
	ready_to_pick = true
	for card_label in card_labels:
		card_label.show()
	for i in cards.size():
		var card := cards[i]
		var comparison: Button = upgraded_choices.get(card.card_plant_type)
		if is_instance_valid(comparison):
			card.hide()
			card_labels[i].hide()
			comparison.disabled = false
			comparison.show()
		else:
			card.button.disabled = false
	if is_instance_valid(claim_all_button):
		claim_all_button.get_parent().show()
		claim_all_button.grab_focus()

func show_preview(id: CharacterRegistry.PlantType, holder: Node2D) -> void:
	if not ready_to_pick or picked or is_instance_valid(preview):
		return
	SoundManager.play_ui_sfx(&"tap")
	preview = ColorRect.new()
	preview.name = "PlantPreview"
	preview.color = Color("#1d100be6")
	add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	preview.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	center.add_child(content)

	var detail: AlmanacCharacterShowPanel = ALMANAC_PANEL.instantiate()
	content.add_child(detail)
	detail.custom_minimum_size = detail.get_node("AllBg").size
	Global.global_read_data.ensure_almanac_loaded()
	detail.almanac_update_plant_panel(id, RoguelikeRun.reward_plant_level(id))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	content.add_child(actions)
	var back := preview_button(actions, "返回选卡", close_preview)
	SoundManager.connect_ui_click(back, &"tap")
	back.grab_focus()
	if offer_all:
		preview_button(actions, "领取全部 %d 张" % choice_count, claim_all_cards)
	else:
		preview_button(actions, "领取这张卡", pick.bind(id, holder))

func preview_button(parent: HBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 35
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", REWARD_FONT)
	button.add_theme_font_size_override("font_size", 17)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color, Color("#4a250d"))
	var normal := StyleBoxTexture.new()
	normal.texture = PREVIEW_BUTTON
	normal.set_texture_margin(SIDE_LEFT, 10)
	normal.set_texture_margin(SIDE_RIGHT, 10)
	normal.set_texture_margin(SIDE_TOP, 6)
	normal.set_texture_margin(SIDE_BOTTOM, 6)
	var highlight := normal.duplicate() as StyleBoxTexture
	highlight.texture = PREVIEW_BUTTON_HOVER
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", highlight)
	button.add_theme_stylebox_override("pressed", highlight)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func close_preview() -> void:
	preview.hide()
	preview.queue_free()
	preview = null

func claim_all_cards() -> void:
	if not offer_all or not ready_to_pick or picked:
		return
	picked = true
	if is_instance_valid(preview):
		close_preview()
	claim_all_button.disabled = true
	prompt.text = "已领取全部 %d 张植物卡" % choice_count
	for comparison: Button in upgraded_choices.values():
		comparison.disabled = true
	for card in cards:
		card.button.disabled = true
	SoundManager.play_ui_sfx(claim_cue)
	plant_chosen.emit(-1)


func pick(id: int, holder: Node2D) -> void:
	if offer_all:
		claim_all_cards()
		return
	if not ready_to_pick or picked:
		return
	picked = true
	if is_instance_valid(preview):
		close_preview()
	prompt.hide()
	for comparison: Button in upgraded_choices.values():
		comparison.disabled = true
	for card in cards:
		card.button.disabled = true
		card.get_parent().visible = card.get_parent() == holder
	SoundManager.play_ui_sfx(claim_cue)
	var target := get_viewport().get_visible_rect().size * Vector2(0.47, 0.42)
	await holder.create_tween().tween_property(holder, "position", target, 0.36).set_trans(Tween.TRANS_SINE).finished
	plant_chosen.emit(id)


func animate_upgrade(id: int, before: int, after: int) -> void:
	for card in cards:
		if card.card_plant_type == id:
			var target: Control = upgraded_choices.get(id, card)
			var animation := PlantUpgradeAnimation.play(target, before, after)
			if animation != null:
				await animation.finished
			return
