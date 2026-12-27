extends Node

const Roles := preload("res://scripts/roguelike/expedition_characters.gd")
const LAUGH_SOUND := preload("res://assets/audio/SFX/expedition/frog_laugh.mp3")
const STANCE := Character000Base.E_Influence_Speed_Factor.ExpeditionStance

var game: MainGameManager
var role: String
var button: Button
var cooldown := 0.0
var wrath := false
var stance_audio: AudioStreamPlayer
var stance_up: AudioStreamWAV
var stance_down: AudioStreamWAV
var laugh: AudioStreamPlayer
var laugh_charm_pending := false


func attach(menu: Control, battle_game: MainGameManager, role_id: String) -> void:
	game = battle_game
	role = role_id
	button = Button.new()
	button.name = "CharacterSkill"
	RoguelikeRun.RunPanel.style_button(button, "", 27, true)
	button.add_theme_font_size_override("font_size", 14)
	menu.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -154
	button.offset_right = -7
	button.offset_top = 103
	button.offset_bottom = 131
	button.pressed.connect(activate)
	if role == Roles.FROG:
		laugh = AudioStreamPlayer.new()
		laugh.bus = &"SFX"
		laugh.stream = LAUGH_SOUND
		add_child(laugh)
	if role == Roles.WATCHER:
		stance_audio = AudioStreamPlayer.new()
		stance_audio.bus = &"SFX"
		add_child(stance_audio)
		stance_up = make_stance_tone(185.0, 390.0, 0.18)
		stance_down = make_stance_tone(330.0, 168.0, 0.25)
		update_stance_style()
	update_button()


func stance_frame(fill: Color, edge: Color, border: int) -> StyleBoxFlat:
	var frame := StyleBoxFlat.new()
	frame.bg_color = fill
	frame.border_color = edge
	frame.set_border_width_all(border)
	frame.set_corner_radius_all(6)
	frame.shadow_color = Color("#321f29ab")
	frame.shadow_size = 1
	frame.shadow_offset = Vector2(0, 1)
	return frame


func make_stance_tone(first: float, last: float, duration: float) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var frames := roundi(clip.mix_rate * duration)
	var wave := PackedByteArray()
	wave.resize(frames * 2)
	var phase := 0.0
	for i in frames:
		var ratio := float(i) / frames
		phase += TAU * lerpf(first, last, ratio) / clip.mix_rate
		var envelope := minf(ratio * 28.0, pow(1.0 - ratio, 2.0))
		wave.encode_s16(i * 2, roundi((sin(phase) + sin(phase * 1.5) * 0.3) * envelope * 5600.0))
	clip.data = wave
	return clip


func _process(delta: float) -> void:
	if RoguelikeRun.battle_actions_running():
		cooldown = maxf(0.0, cooldown - delta)
	if laugh_charm_pending and (laugh.get_playback_position() >= Roles.LAUGH_CHARM_DELAY or not laugh.playing):
		laugh_charm_pending = false
		charm_zombies()
	update_button()


func update_button() -> void:
	if not is_instance_valid(button):
		return
	button.visible = RoguelikeRun.battle_actions_running()
	if not button.visible:
		return
	if role == Roles.WATCHER:
		button.text = "回到平静" if wrath else "进入愤怒"
		button.tooltip_text = "消耗 %d 阳光\n%s" % [Roles.WATCHER_COST, Roles.CHARACTERS[role]["trait"]]
		button.disabled = game.card_manager.card_slot_battle.sun_value < Roles.WATCHER_COST
	else:
		button.text = "大笑　%ds" % ceili(cooldown) if cooldown > 0.0 else "大笑"
		button.tooltip_text = Roles.CHARACTERS[role]["trait"]
		button.disabled = cooldown > 0.0 or laugh.playing


func update_stance_style() -> void:
	var fill := Color("#55434c") if wrath else Color("#4c5165")
	var edge := Color("#efa35f") if wrath else Color("#8a8fa8")
	button.add_theme_stylebox_override("normal", stance_frame(fill, edge, 3 if wrath else 2))
	button.add_theme_stylebox_override("hover", stance_frame(fill.lightened(0.13), edge.lightened(0.07), 3 if wrath else 2))
	button.add_theme_stylebox_override("pressed", stance_frame(fill.darkened(0.18), edge, 3 if wrath else 2))
	button.add_theme_stylebox_override("disabled", stance_frame(fill.darkened(0.20), edge.darkened(0.25), 3 if wrath else 2))
	button.add_theme_color_override("font_color", Color("#fff1ca") if wrath else Color("#efe7d0"))


func activate() -> void:
	if not RoguelikeRun.battle_actions_running() or get_tree().paused:
		return
	if role == Roles.WATCHER:
		var cards := game.card_manager.card_slot_battle
		if cards.sun_value < Roles.WATCHER_COST:
			return
		cards.sun_value -= Roles.WATCHER_COST
		RoguelikeRun.on_spent(Roles.WATCHER_COST)
		wrath = not wrath
		update_stance_style()
		RoguelikeRun.SunPlantModifiers.visit_plants(game, equip_plant)
		stance_audio.stream = stance_up if wrath else stance_down
		stance_audio.play()
	elif cooldown <= 0.0 and not laugh.playing:
		cooldown = Roles.LAUGH_COOLDOWN
		laugh.play()
		laugh_charm_pending = true
	update_button()


func equip_plant(plant: Plant000Base) -> void:
	if role == Roles.WATCHER:
		plant.update_speed_factor(1.0 if wrath else 0.70, STANCE)


func on_enemy_death(zombie: Zombie000Base) -> void:
	if role == Roles.WATCHER and not wrath:
		RoguelikeRun.spawn_sun_drops([15], zombie.global_position, false)


func charm_zombies() -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	for zombie: Zombie000Base in game.zombie_manager.all_zombies_1d.duplicate():
		if not is_instance_valid(zombie) or zombie.is_death or zombie.is_hypno:
			continue
		if RoguelikeRun.rng.randf() < Roles.LAUGH_CHARM_CHANCE:
			zombie.be_hypno()
