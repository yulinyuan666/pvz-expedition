
extends "res://scripts/roguelike/run_panel.gd"

const Boxes = preload("res://scripts/roguelike/modifier_boxes.gd")
const GraftVisual = preload("res://scripts/roguelike/expedition_graft_visual.gd")
const GIFT := preload("res://assets/image/garden/Present.png")
const OPEN_GIFT := preload("res://assets/image/garden/PresentOpen.png")
const TILE_WIDTH := 160.0
const REEL_SIZE := Vector2(480, 127)
const SPIN_SECONDS := 1.78

var pull_button: Button
var reels: Array[Dictionary] = []
var opened := false
var ready_to_claim := false


func _ready() -> void:
	use_original_style = true
	minimum_width = 670
	super()
	name = "OpeningBoxReel"


func spin(box_winner: String, box_sequence: Array, graft_winner: int, graft_sequence: Array) -> void:
	reels.append(build_reel("开局奖励　抽取词条匣", box_winner, box_sequence))
	reels.append(build_reel("开局奖励　抽取嫁接苗", graft_winner, graft_sequence))
	prepare_reels()


func spin_chest_grafts(donors: Array[int], sequences: Array) -> void:
	for index in donors.size():
		reels.append(build_reel("宝箱　抽取第 %d 株嫁接苗" % (index + 1), donors[index], sequences[index]))
	prepare_reels()


func prepare_reels() -> void:
	pull_button = button(row(), "抽奖", handle_pull, 36, &"")
	pull_button.name = "OpenOpeningBox"


func handle_pull() -> void:
	if pull_button.disabled:
		return
	if ready_to_claim:
		open_box()
		return
	pull_button.disabled = true

	SoundManager.play_ui_sfx(&"paper")
	var spin_animation := create_tween().set_ignore_time_scale(true).set_parallel()
	for reel: Dictionary in reels:
		var lever := create_tween().set_ignore_time_scale(true)
		lever.tween_property(reel.handle, "position:y", 94, 0.22).set_trans(Tween.TRANS_QUAD)
		lever.tween_property(reel.handle, "position:y", 42, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		spin_animation.tween_property(reel.track, "position:x", reel.destination, SPIN_SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		spin_animation.tween_property(reel.payline, "modulate", Color("#ffe4a7"), 0.36).set_delay(SPIN_SECONDS - 0.36)
	await spin_animation.finished
	for reel: Dictionary in reels:
		reel.title.text = "抽中　" + reel.reward_name
	SoundManager.play_ui_sfx(&"bleep")
	ready_to_claim = true
	pull_button.text = "领取"
	pull_button.disabled = false
	pull_button.grab_focus()


func build_reel(caption: String, winner: Variant, sequence: Array) -> Dictionary:
	var title := heading(caption)
	if winner is int:
		title.name = "OpeningGraftTitle"
	else:
		title.name = "OpeningBoxTitle"
	var casing := row()
	casing.alignment = BoxContainer.ALIGNMENT_CENTER
	var machine := Control.new()
	machine.custom_minimum_size = Vector2(530, 147)
	casing.add_child(machine)

	var backing := Panel.new()
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.size = machine.custom_minimum_size
	backing.add_theme_stylebox_override("panel", metal(Color("#4b495e"), Color("#a39368"), 2))
	machine.add_child(backing)

	var viewport := Panel.new()
	viewport.clip_contents = true
	viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport.position = Vector2(15, 10)
	viewport.size = REEL_SIZE
	viewport.add_theme_stylebox_override("panel", metal(Color("#232331"), Color("#2f2932"), 1))
	machine.add_child(viewport)

	var track := Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.size = Vector2(TILE_WIDTH * sequence.size(), REEL_SIZE.y)
	viewport.add_child(track)
	var winning_index := sequence.size() - 2
	var winning_gift: TextureRect
	for index in sequence.size():
		var gift := reel_tile(track, sequence[index], index)
		if index == winning_index:
			winning_gift = gift

	var payline := Panel.new()
	payline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	payline.position = Vector2(15 + TILE_WIDTH, 10)
	payline.size = Vector2(TILE_WIDTH, REEL_SIZE.y)
	payline.add_theme_stylebox_override("panel", metal(Color.TRANSPARENT, Color("#d3b474"), 2))
	machine.add_child(payline)
	var notch := line(machine, "▼", 16, Color("#f4d295"))
	notch.position = Vector2(15 + TILE_WIDTH * 1.5 - 9, 0)
	notch.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var rail := ColorRect.new()
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.color = Color("#2d2932")
	rail.position = Vector2(506, 61)
	rail.size = Vector2(6, 56)
	machine.add_child(rail)
	var handle := Panel.new()
	handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	handle.position = Vector2(500, 42)
	handle.size = Vector2(18, 18)
	handle.add_theme_stylebox_override("panel", metal(Color("#a35e53"), Color("#d2a276"), 1))
	machine.add_child(handle)

	return {"title": title, "track": track, "payline": payline, "handle": handle, "winning_gift": winning_gift,
		"destination": -(winning_index - 1) * TILE_WIDTH, "reward_name": reward_name(winner), "opens": winner is String}


func reward_name(id: Variant) -> String:
	return Boxes.BOXES[id].title if id is String else RoguelikeRun.Grafts.title(id)


func reel_tile(track: Control, id: Variant, index: int) -> TextureRect:
	var is_box := id is String
	var color: Color = Boxes.BOXES[id].color if is_box else Color("#e2d8a7")
	if not is_box and id in RoguelikeRun.Grafts.RARE_DONORS:
		color = Color("#e9bbff")
	var tile := Panel.new()
	tile.position.x = index * TILE_WIDTH + 3
	tile.position.y = 5
	tile.size = Vector2(TILE_WIDTH - 6, REEL_SIZE.y - 10)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", metal(Color("#373649"), Color("#656276"), 1))
	track.add_child(tile)
	var gift := TextureRect.new()
	gift.texture = GIFT if is_box else GraftVisual.texture_for(id)
	gift.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gift.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gift.modulate = color.lerp(Color.WHITE, 0.54) if is_box else Color.WHITE
	gift.position = Vector2(TILE_WIDTH * 0.5 - 39, 9)
	gift.size = Vector2(72, 72)
	gift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(gift)
	var caption := line(tile, reward_name(id), 14 if not is_box and id in RoguelikeRun.Grafts.RARE_DONORS else 17, color)
	caption.position = Vector2(3, 89)
	caption.size.x = TILE_WIDTH - 12
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_box and id == "dream":
		style_dream_box(caption, gift)
		var hint := line(tile, RoguelikeRun.dream_box_hint(), 11, Color("#efdda5"))
		hint.position = Vector2(3, 105)
		hint.size.x = TILE_WIDTH - 12
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gift


func open_box() -> void:
	if opened or pull_button.disabled:
		return
	opened = true
	pull_button.disabled = true
	SoundManager.play_ui_sfx(&"ceramic")
	var reveal := create_tween().set_parallel().set_ignore_time_scale(true)
	for reel: Dictionary in reels:
		if reel.opens:
			reel.winning_gift.texture = OPEN_GIFT
		reveal.tween_property(reel.winning_gift, "position:y", 1.0, 0.24 * 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await reveal.finished
	submitted.emit(true)


func metal(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(7)
	return style
