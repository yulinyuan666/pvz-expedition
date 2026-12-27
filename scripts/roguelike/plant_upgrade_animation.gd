extends RefCounted

const GLOW := preload("res://assets/image/ui/ui_trophy/AwardPickupGlow.png")
const FONT := preload("uid://dqb8lum530s2f")
const DURATION := 0.56
const Rules := preload("res://scripts/roguelike/roguelike_rules.gd")


static func play(target: Control, before: int, after: int, with_sound := true) -> Tween:
	if after <= before:
		var idle := target.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		idle.tween_interval(0.0)
		return idle

	var effect := Control.new()
	effect.name = "PlantUpgradeEffect"
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.z_index = 1
	target.add_child(effect)
	effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shine := TextureRect.new()
	shine.texture = GLOW
	shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shine.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.modulate = Color("#ffd17400")
	shine.position = Vector2(-11.0, -10.0)
	shine.size = target.size + Vector2(22.0, 20.0)
	shine.pivot_offset = shine.size * 0.5
	shine.scale = Vector2.ONE * 0.72
	effect.add_child(shine)

	var grade := Label.new()
	grade.text = "%d → %d 级" % [before, after]
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.add_theme_font_override("font", FONT)
	grade.add_theme_font_size_override("font_size", 13 if target.size.x < 80.0 else 18)
	grade.add_theme_color_override("font_color", Rules.plant_level_color(after, false, Color("#ffe49a")))
	grade.add_theme_color_override("font_outline_color", Rules.plant_level_outline_color(after, Color("#392013")))
	grade.add_theme_constant_override("outline_size", 4)
	effect.add_child(grade)
	grade.position = Vector2(-25.0, target.size.y * 0.69)
	grade.size.x = target.size.x + 50.0
	grade.modulate.a = 0.0

	if with_sound:
		SoundManager.play_plant_growth_sfx()
	var animation := effect.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	animation.tween_property(shine, "modulate:a", 0.84, 0.12)
	animation.tween_property(shine, "modulate:a", 0.0, 0.33).set_delay(0.14)
	animation.tween_property(shine, "scale", Vector2.ONE * 1.18, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	animation.tween_property(grade, "modulate:a", 1.0, 0.11)
	animation.tween_property(grade, "modulate:a", 0.0, 0.14).set_delay(DURATION - 0.14)
	animation.tween_property(grade, "position:y", grade.position.y - 18.0, DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	animation.finished.connect(effect.queue_free)
	# Let the current frame finish before advancing, including a just-changed battle speed.
	animation.pause()
	target.get_tree().process_frame.connect(func():
		if animation.is_valid():
			animation.play(), CONNECT_ONE_SHOT)
	return animation

