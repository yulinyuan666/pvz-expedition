extends CanvasLayer

signal opening
signal opened(origin: Vector2)

const BOX_CLOSED := preload("res://assets/image/garden/Present.png")
const BOX_OPEN := preload("res://assets/image/garden/PresentOpen.png")
const GLOW := preload("res://assets/image/ui/ui_trophy/AwardPickupGlow.png")
const GIFT_SIZE := Vector2(90, 90)
const PICKUP_SIZE := Vector2(150, 116)
const GIFT_CENTER := Vector2(PICKUP_SIZE.x * 0.5, GIFT_SIZE.y * 0.5)

var pickup: Button
var gift: TextureRect


func _ready() -> void:
	layer = 73
	process_mode = Node.PROCESS_MODE_ALWAYS
	pickup = Button.new()
	pickup.name = "OpenLevelReward"
	pickup.flat = true
	pickup.disabled = true
	pickup.accessibility_name = "领取关卡奖励"
	pickup.size = PICKUP_SIZE
	pickup.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(pickup)
	art(GLOW, Vector2(10, -26), Vector2(130, 130)).modulate.a = 0.72
	gift = art(BOX_CLOSED, Vector2(30, 0), GIFT_SIZE)
	pickup.pressed.connect(open_gift)


func art(texture: Texture2D, at: Vector2, dimensions: Vector2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite.position = at
	sprite.size = dimensions
	pickup.add_child(sprite)
	return sprite


func drop_from(origin: Vector2) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	pickup.position = origin - Vector2(GIFT_CENTER.x, 76.0)
	pickup.pivot_offset = GIFT_CENTER
	pickup.scale = Vector2.ONE * 0.67
	var toward_lawn := -1.0 if origin.x >= viewport_size.x * 0.5 else 1.0
	var landing := (origin + Vector2(76.0 * toward_lawn, 0) - GIFT_CENTER).clamp(
		Vector2(16, 134), viewport_size - PICKUP_SIZE - Vector2(16, 16))
	var peak := pickup.position.lerp(landing, 0.46) - Vector2(0, 60)
	var drop := create_tween().set_ignore_time_scale(true)
	drop.tween_property(pickup, "position", peak, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	drop.parallel().tween_property(pickup, "scale", Vector2.ONE, 0.24)
	drop.tween_property(pickup, "position", landing, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(pickup, "position:y", landing.y - 6.0, 0.09).set_trans(Tween.TRANS_SINE)
	drop.tween_property(pickup, "position:y", landing.y, 0.11).set_trans(Tween.TRANS_SINE)


func enable_pickup() -> void:
	pickup.disabled = false


func open_gift() -> void:
	if pickup.disabled or get_tree().paused or not RoguelikeRun.battle_actions_running():
		return
	pickup.disabled = true
	opening.emit()
	gift.texture = BOX_OPEN
	SoundManager.play_ui_sfx(&"ceramic")
	var reveal := create_tween().set_ignore_time_scale(true)
	reveal.tween_property(gift, "position:y", -12.0, 0.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await reveal.finished
	hide()
	opened.emit(pickup.position + GIFT_CENTER)
