extends "res://scripts/roguelike/run_panel.gd"

const Boxes = preload("res://scripts/roguelike/modifier_boxes.gd")
const BOX_CLOSED := preload("res://assets/image/garden/Present.png")
const BOX_OPEN := preload("res://assets/image/garden/PresentOpen.png")
const GLOW := preload("res://assets/image/ui/ui_trophy/AwardPickupGlow.png")
const TILE_SIZE := Vector2(149, 159)

signal box_chosen(choice: Dictionary)

var buttons: Array[Button] = []
var picked := false


func _ready() -> void:
	use_original_style = true
	minimum_width = 650
	super()
	layer = 75


func offer_choices(choices: Array[Dictionary], title := "选择一个词条匣") -> void:
	heading(title)
	var options := row()
	options.alignment = BoxContainer.ALIGNMENT_CENTER
	options.add_theme_constant_override("separation", 18)
	var reveal := create_tween().set_parallel().set_ignore_time_scale(true)
	for i in choices.size():
		var holder := Control.new()
		holder.custom_minimum_size = TILE_SIZE
		options.add_child(holder)
		var button := make_box_button(choices[i], holder)
		button.position.y = 14.0
		button.modulate.a = 0.0
		reveal.tween_property(button, "position:y", 0.0, 0.32).set_delay(i * 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		reveal.tween_property(button, "modulate:a", 1.0, 0.24).set_delay(i * 0.055)
		buttons.append(button)
	await reveal.finished
	for button in buttons:
		button.disabled = false


func make_box_button(choice: Dictionary, holder: Control) -> Button:
	var box: Dictionary = Boxes.BOXES[choice.id]
	var button := Button.new()
	style_button(button, "", int(TILE_SIZE.y), true)
	button.name = "Box_" + choice.id
	button.accessibility_name = box.title
	button.size = TILE_SIZE
	button.disabled = true
	holder.add_child(button)

	var glow := texture_rect(GLOW, Vector2(24, 2), Vector2(101, 104))
	var accent: Color = box.color
	glow.modulate = Color(accent, 0.55)
	button.add_child(glow)

	var gift := texture_rect(BOX_CLOSED, Vector2(35, 11), Vector2(79, 79))
	gift.modulate = accent.lerp(Color.WHITE, 0.5)
	button.add_child(gift)

	var name_label := make_label(box.title, 18, box.color)
	name_label.position = Vector2(0.0, 98.0)
	name_label.size.x = TILE_SIZE.x
	button.add_child(name_label)

	var option_count: int = choice.options.size()
	var count_text := "内含 1 条" if option_count == 1 else "%d 选 1" % option_count
	if choice.id == "rainbow":
		style_rainbow(name_label)
	elif choice.id == "dream":
		style_dream_box(name_label, gift)
		var hint := make_label(choice.get("hint", RoguelikeRun.dream_box_hint()), 12, Color("#efdda5"))
		hint.name = "DreamBias"
		hint.position = Vector2(0.0, 119.0)
		hint.size.x = TILE_SIZE.x
		button.add_child(hint)
	if choice.id == "rainbow" and not choice.get("provisional", false):
		count_text = "随机获得 1 条"
	elif choice.get("provisional", false):
		count_text = "通用词条 " + count_text
	var count_label := make_label(count_text, 14, Color("#e7e2cd"))
	count_label.position = Vector2(0.0, 135.0 if choice.id == "dream" else 124.0)
	count_label.size.x = TILE_SIZE.x
	button.add_child(count_label)

	button.pressed.connect(pick.bind(choice, button, gift))
	return button


func make_label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", EXPEDITION_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#221a16"))
	label.add_theme_constant_override("outline_size", 4)
	return label


func texture_rect(texture: Texture2D, at: Vector2, dimensions: Vector2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.position = at
	sprite.size = dimensions
	return sprite


func pick(choice: Dictionary, selected: Button, gift: TextureRect) -> void:
	if picked:
		return
	picked = true
	for button in buttons:
		button.disabled = true
		button.visible = button == selected
	gift.texture = BOX_OPEN
	SoundManager.play_ui_sfx(&"ceramic")
	var lift := create_tween().set_ignore_time_scale(true)
	lift.tween_property(gift, "position:y", gift.position.y - 9.0, 0.26 * 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await lift.finished
	hide()
	box_chosen.emit(choice)
