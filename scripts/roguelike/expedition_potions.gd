extends CanvasLayer

const ART := preload("res://assets/image/ui/expedition/potions_fruit.png")
const DROP_GLOW := preload("res://assets/image/ui/ui_trophy/AwardPickupGlow.png")
const PROTECTION_SECONDS := 10.0
const CORROSION_ART := preload("res://assets/image/ui/expedition/potion_corrosion.png")
const GUARD_ART := preload("res://assets/image/ui/expedition/potion_guard.png")
const CAPACITY := 15
const SLOTS_PER_ROW := 5
const DROP_CHANCE := 0.002
const PITY_BATTLES := 3
const SPEED_TIME := 15.0
const SPEED_FACTOR := Character000Base.E_Influence_Speed_Factor.ExpeditionPotion
const BOOK := {
	"cherry": ["樱桃药水", "掉落一张［转瞬］樱桃炸弹。"],
	"ice": ["寒冰药水", "掉落一张［转瞬］寒冰菇，白天也能直接发动。"],
	"pesticide": ["农药", "选一张出战植物卡，立即清空剩余冷却。本场该卡的种植冷却减少 20%。"],
	"plant": ["植物药水", "掉落三张随机［转瞬］植物卡。"],
	"sun": ["阳光药水", "立即获得 500 阳光。"],
	"time": ["时间药水", "卡槽所有植物卡的剩余冷却减少 70%。"],
	"nut": ["坚果药水", "掉落两张［转瞬］高坚果。"],
	"speed": ["速度药水", "场上植物速度提高 30%，持续 15 秒。重复使用刷新时长。"],
	"pea": ["豌豆药水", "掉落［转瞬］双发射手和机枪射手各一张。机枪射手可种在双发射手上。"],
	"hypno": ["魅惑药水", "掉落三张［转瞬］魅惑菇，白天也能直接生效。"],
	"corrosion": ["腐蚀药水", "选择一格，立即清除周围 3×3 范围内的墓碑。"],
	"guard": ["护苗药水", "选择一格，其中一株植物获得 10 秒无敌，并免受蹦极偷袭。"],
}

var game: MainGameManager
var belt: VBoxContainer
var status: Label
var buttons: Array[Button] = []
var slot_rows: Array[HBoxContainer] = []
var icons: Dictionary[String, Texture2D] = {}
var ground: Dictionary[Button, String] = {}
var landed: Array[Button] = []
var highlights: Array[Panel] = []
var target_slot := -1
var replacing := false
var speed_timer: Timer
var corrosion_marks: Array[Panel] = []
var drop_rng := RandomNumberGenerator.new()
var pity_kills_remaining := 0
var picked_potion_this_battle := false
var skin: Theme
var details: PanelContainer
var details_text: Label
var details_source: Button


func attach(menu: Control, battle_game: MainGameManager) -> void:
	game = battle_game
	layer = 72
	var data := RoguelikeRun.run_data
	drop_rng.seed = hash([data.run_seed, data.level_index, "potions"])
	if not RoguelikeRun.in_experiment() and data.battles_without_potion >= PITY_BATTLES:
		var spawner := game.zombie_manager.zombie_wave_manager.zombie_wave_create_manager
		var planned_zombies := spawner.expedition_coral.size()
		for wave: Array in spawner.expedition_waves:
			planned_zombies += wave.size()
		pity_kills_remaining = drop_rng.randi_range(1, maxi(1, planned_zombies))
	for id: String in BOOK:
		icons[id] = icon_for(id)
	skin = RoguelikeRun.RunPanel.ORIGINAL_THEME.duplicate() as Theme
	skin.set_stylebox("panel", "TooltipPanel", RoguelikeRun.RunPanel.modifier_frame_style(9))
	skin.set_font("font", "TooltipLabel", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	skin.set_font_size("font_size", "TooltipLabel", 15)
	skin.set_color("font_color", "TooltipLabel", Color("#e8d7bb"))
	skin.set_color("font_outline_color", "TooltipLabel", Color.TRANSPARENT)
	skin.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	skin.set_constant("outline_size", "TooltipLabel", 0)

	belt = VBoxContainer.new()
	belt.name = "PotionBelt"
	belt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt.add_theme_constant_override("separation", 2)
	menu.add_child(belt)
	belt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	belt.offset_left = -214
	belt.offset_right = -7
	belt.offset_top = 6
	belt.offset_bottom = 6
	var no_background := StyleBoxEmpty.new()
	var row: HBoxContainer
	for slot in CAPACITY:
		if slot % SLOTS_PER_ROW == 0:
			row = HBoxContainer.new()
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.alignment = BoxContainer.ALIGNMENT_END
			row.add_theme_constant_override("separation", 3)
			belt.add_child(row)
			slot_rows.append(row)
		var button := Button.new()
		button.name = "PotionSlot%d" % (slot + 1)
		button.theme = skin
		button.flat = true
		for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, no_background)
		button.add_theme_stylebox_override(&"focus", no_background)
		button.custom_minimum_size = Vector2(39, 40)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 34)
		button.add_theme_color_override("icon_hover_color", Color("#fff2c6"))
		button.add_theme_color_override("icon_pressed_color", Color("#d4ffaa"))
		button.pressed.connect(use.bind(slot))
		button.gui_input.connect(inspect_on_right_click.bind(button))
		row.add_child(button)
		row.move_child(button, 0)
		buttons.append(button)
	status = Label.new()
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	status.add_theme_font_size_override("font_size", 13)
	status.add_theme_color_override("font_color", Color("#fff4d6"))
	status.add_theme_color_override("font_outline_color", Color("#292118"))
	status.add_theme_constant_override("outline_size", 4)
	belt.add_child(status)
	speed_timer = Timer.new()
	speed_timer.one_shot = true
	add_child(speed_timer)
	speed_timer.timeout.connect(refresh_speed)
	var held := contents()
	held.assign(held.filter(func(id: String): return not id.is_empty()))
	refresh_belt()


func _process(_delta: float) -> void:
	if not is_instance_valid(belt):
		return
	belt.visible = RoguelikeRun.battle_actions_running()
	if belt.visible and not RoguelikeRun.reward_waiting and not get_tree().paused and not replacing and not landed.is_empty():
		pickup(landed[0])
	var words := ""
	if targeting_corrosion():
		words = "选择一格清除墓碑　Esc 取消"
		preview_corrosion(game.hand_manager.curr_plant_cell)
	elif targeting_guard():
		words = "选择要保护的植物　Esc 取消"
	elif target_slot >= 0:
		words = "选择植物卡　Esc 取消"
	if not speed_timer.is_stopped():
		if not words.is_empty():
			words += "　"
		words += "速度 %ds" % ceili(speed_timer.time_left)
	status.text = words


static func icon_for(id: String) -> Texture2D:
	var icon := AtlasTexture.new()
	icon.filter_clip = true
	match id:
		"corrosion":
			icon.atlas = CORROSION_ART
			icon.region = Rect2(108, 111, 1028, 1028)
		"guard":
			icon.atlas = GUARD_ART
			icon.region = Rect2(112, 0, 1000, 1254)
		_:
			var index := BOOK.keys().find(id)
			var size := ART.get_size() / Vector2(5, 2)
			icon.atlas = ART
			@warning_ignore("integer_division")
			icon.region = Rect2(Vector2(index % 5, index / 5) * size, size)
	return icon


func contents() -> Array[String]:
	return RoguelikeRun.run_data.potions


func describe(id: String) -> String:
	return "%s\n%s" % [BOOK[id][0], BOOK[id][1]]


func refresh_belt() -> void:
	var held := contents()
	for slot in buttons.size():
		var button := buttons[slot]
		var id := held[slot] if slot < held.size() else ""
		button.icon = icons.get(id)
		button.visible = button.icon != null
		button.disabled = not button.visible
		button.tooltip_text = describe(id) if button.visible else ""
		button.accessibility_name = BOOK[id][0] if button.visible else ""
		button.modulate = Color("#d4ffaa") if slot == target_slot else Color.WHITE
	for index in slot_rows.size():
		slot_rows[index].visible = index * SLOTS_PER_ROW < held.size()


func _input(event: InputEvent) -> void:
	if is_instance_valid(details) and details.visible and (
			(event is InputEventMouseButton and event.pressed)
			or event.is_action_pressed("ui_cancel")):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT \
				and is_instance_valid(details_source) and details_source.get_global_rect().has_point(event.position):
			return
		details.hide()


func inspect_on_right_click(event: InputEvent, button: Button) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_RIGHT:
		return
	if button.tooltip_text.is_empty():
		return
	button.accept_event()
	if is_instance_valid(details) and details.visible and details_source == button:
		details.hide()
		return
	if not is_instance_valid(details):
		details = PanelContainer.new()
		details.name = "PotionDetails"
		details.z_index = 5
		details.mouse_filter = Control.MOUSE_FILTER_IGNORE
		details.add_theme_stylebox_override("panel", skin.get_stylebox("panel", "TooltipPanel"))
		add_child(details)
		details_text = Label.new()
		details_text.theme_type_variation = &"TooltipLabel"
		details_text.theme = skin
		details_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		details_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details_text.custom_minimum_size.x = 254
		details.add_child(details_text)
	details_source = button
	details_text.text = button.tooltip_text
	details.show()
	details.reset_size()
	var limits := get_viewport().get_visible_rect().grow(-8.0)
	var origin := button.get_global_rect()
	var position := Vector2(origin.end.x - details.size.x, origin.end.y + 5.0)
	if position.y + details.size.y > limits.end.y:
		position.y = origin.position.y - details.size.y - 5.0
	details.position = position.clamp(limits.position, (limits.end - details.size).max(limits.position))


func blocks_world_input(point: Vector2) -> bool:
	if target_slot >= 0:
		return true
	if is_instance_valid(belt) and belt.is_visible_in_tree():
		for button: Button in buttons:
			if button.visible and button.get_global_rect().has_point(point):
				return true
	for drop in ground:
		if is_instance_valid(drop) and drop.get_global_rect().has_point(point):
			return true
	return false


func on_zombie_death(position: Vector2) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	if pity_kills_remaining > 0:
		pity_kills_remaining -= 1
		if pity_kills_remaining == 0:
			drop_random_potion(position)
			return
	if drop_rng.randf() < DROP_CHANCE:
		drop_random_potion(position)


func finish_pending_pity_drop(position: Vector2) -> void:
	# Neutralized zombies can end a battle before the chosen kill is reached.
	if pity_kills_remaining > 0:
		pity_kills_remaining = 0
		drop_random_potion(position)


func drop_random_potion(position: Vector2) -> void:
	var ids := BOOK.keys()
	drop_potion(ids[drop_rng.randi_range(0, ids.size() - 1)], position)


func drop_potion(id: String, position: Vector2) -> void:
	var drop := Button.new()
	drop.name = "DroppedPotion"
	drop.flat = true
	drop.icon = icons.get(id)
	drop.expand_icon = true
	drop.size = Vector2(48, 50)
	drop.add_theme_constant_override("icon_max_width", 41)
	drop.theme = skin
	drop.tooltip_text = describe(id)
	drop.accessibility_name = BOOK[id][0]
	drop.focus_mode = Control.FOCUS_NONE
	add_child(drop)
	var glow := TextureRect.new()
	glow.texture = DROP_GLOW
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.show_behind_parent = true
	glow.position = Vector2(-19, -17)
	glow.size = Vector2(86, 86)
	glow.pivot_offset = glow.size * 0.5
	glow.modulate = Color("#ffe5a270")
	drop.add_child(glow)
	var fireflies := Node2D.new()
	fireflies.name = "PotionFireflies"
	fireflies.position = drop.size * 0.5
	drop.add_child(fireflies)
	var phase := [0.0]
	fireflies.draw.connect(func(): draw_potion_fireflies(fireflies, phase[0]))
	var flight := fireflies.create_tween().set_loops().set_ignore_time_scale(true)
	flight.tween_method(func(value: float):
		phase[0] = value
		fireflies.queue_redraw(),
		0.0, TAU, 3.0)
	SoundManager.play_other_SFX("prize")
	ground[drop] = id
	drop.gui_input.connect(inspect_on_right_click.bind(drop))
	var origin := RoguelikeRun.drop_screen_position(position) - drop.size * 0.5
	var target := (origin + Vector2(-21, 17)).clamp(Vector2(15, 137), get_viewport().get_visible_rect().size - drop.size - Vector2(14, 14))
	drop.position = origin
	drop.modulate.a = 0.45
	var arc := drop.create_tween().set_ignore_time_scale(true)
	arc.tween_property(drop, "position", origin.lerp(target, 0.45) - Vector2(0, 27), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arc.parallel().tween_property(drop, "modulate:a", 1.0, 0.18)
	arc.tween_property(drop, "position", target, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	arc.tween_callback(func(): landed.append(drop))


func draw_potion_fireflies(fireflies: Node2D, phase: float) -> void:
	for strand in 2:
		for trail in 4:
			var angle := phase + strand * PI - trail * 0.19
			var at := Vector2(cos(angle) * 30.0, sin(angle) * 18.0)
			var tint := Color("#ffe9a4")
			tint.a = 1.0 - 0.20 * trail
			fireflies.draw_circle(at, 2.55 - 0.43 * trail, tint, true, -1.0, true)


func pickup(drop: Button, settlement := false) -> void:
	if replacing or not ground.has(drop) or (not settlement and (get_tree().paused or not RoguelikeRun.battle_actions_running())):
		return
	var id: String = ground[drop]
	await grant(id)
	landed.erase(drop)
	ground.erase(drop)
	drop.queue_free()


func grant(id: String) -> bool:
	if not BOOK.has(id) or replacing:
		return false
	var held := contents()
	var picked := true
	if held.size() < CAPACITY:
		held.append(id)
	else:
		var replace_slot := await choose_replacement(id)
		picked = replace_slot >= 0
		if picked:
			held.remove_at(replace_slot)
			held.append(id)
	refresh_belt()
	if picked:
		picked_potion_this_battle = true
		SoundManager.play_pickup_sfx()
	return picked


func choose_replacement(id: String) -> int:
	cancel_targeting()
	replacing = true
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.PotionChoice)
	var screen := RoguelikeRun.open_panel("药水槽已满", "拾取%s。选择一瓶替换。" % BOOK[id][0], true)
	var row: HBoxContainer
	for slot in range(contents().size() - 1, -1, -1):
		if row == null or row.get_child_count() == SLOTS_PER_ROW:
			row = screen.row()
		var old: String = contents()[slot]
		var button := screen.button(row, BOOK[old][0], func(): screen.submitted.emit(slot), 47, &"tap")
		button.name = "ReplacePotionSlot%d" % (slot + 1)
		button.icon = icons.get(old)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 26)
	screen.button(screen.row(), "放弃拾取", func(): screen.submitted.emit(-1), 37, &"tap")
	var picked: int = await screen.submitted
	RoguelikeRun.close_panel()
	TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.PotionChoice)
	replacing = false
	return picked


func settle_ground() -> void:
	cancel_targeting()
	for drop in ground.keys():
		await pickup(drop, true)


func finish_battle() -> void:
	await settle_ground()
	var data := RoguelikeRun.run_data
	data.battles_without_potion = 0 if picked_potion_this_battle else mini(data.battles_without_potion + 1, PITY_BATTLES)


func usable() -> bool:
	return RoguelikeRun.battle_actions_running() and not get_tree().paused and not RoguelikeRun.reward_waiting


func use(slot: int) -> void:
	if not usable() or slot < 0 or slot >= contents().size():
		return
	if target_slot == slot:
		cancel_targeting()
		return
	cancel_targeting()
	var id: String = contents()[slot]
	if id.is_empty():
		return
	var battle := game.card_manager.card_slot_battle
	var cell := RoguelikeRun.fleeting_modifiers.supply_cell()
	match id:
		"corrosion", "guard":
			target_slot = slot
			refresh_belt()
			SoundManager.play_ui_sfx(&"tap")
			return
		"pesticide":
			if not battle.curr_cards.is_empty():
				target_slot = slot
				for card: Card in battle.curr_cards:
					highlight(card)
				refresh_belt()
				SoundManager.play_ui_sfx(&"tap")
			return
		"speed":
			speed_timer.start(SPEED_TIME)
			refresh_speed()
		"time":
			for card: Card in battle.curr_cards:
				card.reduce_and_flash_cooldown(card._cool_timer * 0.70)
		"sun":
			var before: int = battle.sun_value
			battle.add_sun(500)
			if is_instance_valid(cell):
				RoguelikeRun.spawn_sun_drops(RoguelikeRun.Rules.refund_sun_values(battle.sun_value - before),
					cell.get_global_rect().get_center(), true, true)
		_:
			if not is_instance_valid(cell) or not drop_plant_cards(id, cell):
				return
	consume(slot)


func consume(slot: int) -> void:
	var held := contents()
	held.remove_at(slot)
	if RoguelikeRun.has_battle_modifier("fleeting_potion_drop"):
		var fleeting := RoguelikeRun.fleeting_modifiers
		fleeting.drop_group(fleeting.supply_cell(), 10)
	refresh_belt()
	SoundManager.play_ui_sfx(&"ceramic")


func drop_plant_cards(id: String, cell: PlantCell) -> bool:
	var cards: Array[int] = []
	match id:
		"cherry": cards = [3]
		"ice": cards = [15]
		"nut": cards = [24, 24]
		"pea": cards = [8, 41]
		"hypno": cards = [13, 13, 13]
		"plant":
			var level: int = RoguelikeRun.run_data.level_index
			var area := RoguelikeRun.route_terrain(level)
			var pool := RoguelikeRun.fleeting_plant_pool().filter(
				func(type: int): return RoguelikeRun.Rules.compatible(type, level, area))
			for index in mini(3, pool.size()):
				cards.append(pool.pop_at(RoguelikeRun.rng.randi_range(0, pool.size() - 1)))
	if cards.is_empty():
		return false
	var offsets := [Vector2(-0.43, -0.32), Vector2(0.43, 0.30), Vector2(-0.12, 0.44)]
	for index in cards.size():
		RoguelikeRun.drop_fleeting_card(cards[index], cell, false,
			offsets[index] if cards.size() > 1 else Vector2.ZERO, cards[index] == 41, id in ["ice", "hypno"])
	return true


func refresh_speed() -> void:
	RoguelikeRun.SunPlantModifiers.visit_plants(game, equip_speed)


func equip_speed(plant: Plant000Base) -> void:
	var factor := 1.0 if speed_timer.is_stopped() else 1.30
	if plant.influence_speed_factors.get(SPEED_FACTOR, 1.0) != factor:
		plant.update_speed_factor(factor, SPEED_FACTOR)


func targeting_corrosion() -> bool:
	return target_slot >= 0 and target_slot < contents().size() and contents()[target_slot] == "corrosion"


func targeting_guard() -> bool:
	return target_slot >= 0 and target_slot < contents().size() and contents()[target_slot] == "guard"


func select_cell(cell: PlantCell) -> bool:
	if not targeting_corrosion() and not targeting_guard():
		return false
	if not usable():
		return true
	if targeting_guard():
		for layer in [CharacterRegistry.PlacePlantInCell.Norm, CharacterRegistry.PlacePlantInCell.Shell,
				CharacterRegistry.PlacePlantInCell.Down, CharacterRegistry.PlacePlantInCell.Float]:
			var plant := cell.plant_in_cell.get(layer) as Plant000Base
			if is_instance_valid(plant) and not plant.is_death:
				protect(plant)
				var used := target_slot
				cancel_targeting()
				consume(used)
				return true
		SoundManager.play_ui_sfx(&"buzzer")
		return true
	var manager := game.plant_cell_manager.tomb_stone_manager
	var removed := 0
	for candidate: PlantCell in manager.cells_in_square(cell.row_col, 1):
		removed += int(manager.remove_grave(candidate))
	if removed > 0:
		var used := target_slot
		cancel_targeting()
		consume(used)
	else:
		SoundManager.play_ui_sfx(&"buzzer")
	return true


func protect(plant: Plant000Base) -> void:
	var timer := plant.get_node_or_null("ExpeditionProtection") as Timer
	if timer == null:
		timer = Timer.new()
		timer.name = "ExpeditionProtection"
		timer.one_shot = true
		plant.add_child(timer)
		var status_mark := Label.new()
		status_mark.text = "护苗"
		status_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_mark.position = Vector2(-16, -70)
		status_mark.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
		status_mark.add_theme_font_size_override("font_size", 13)
		status_mark.add_theme_color_override("font_outline_color", Color("#28483b"))
		status_mark.add_theme_constant_override("outline_size", 4)
		plant.add_child(status_mark)
		timer.timeout.connect(func():
			plant.remove_meta(&"expedition_protected")
			status_mark.queue_free()
			timer.queue_free())
	plant.set_meta(&"expedition_protected", true)
	timer.start(PROTECTION_SECONDS)


func preview_corrosion(cell: PlantCell) -> void:
	if corrosion_marks.is_empty():
		for index in 9:
			var mark := Panel.new()
			var frame := StyleBoxFlat.new()
			frame.bg_color = Color("#809a3950")
			frame.border_color = Color("#dfff8c")
			frame.set_border_width_all(2)
			mark.add_theme_stylebox_override("panel", frame)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(mark)
			corrosion_marks.append(mark)
	var cells: Array[PlantCell] = []
	if is_instance_valid(cell):
		cells = game.plant_cell_manager.tomb_stone_manager.cells_in_square(cell.row_col, 1)
	for index in corrosion_marks.size():
		var mark := corrosion_marks[index]
		mark.visible = index < cells.size() and usable()
		if mark.visible:
			var candidate := cells[index]
			mark.position = candidate.get_global_transform_with_canvas().origin
			mark.size = candidate.size * candidate.get_global_transform_with_canvas().get_scale()


func select_card(card: Card) -> bool:
	if target_slot < 0:
		return false
	if targeting_corrosion() or targeting_guard():
		return true
	var slot := game.card_manager.card_slot_battle.curr_cards.find(card)
	if usable() and slot >= 0:
		var used := target_slot
		cancel_targeting()
		card.apply_pesticide(slot)
		consume(used)
	return true


func highlight(card: Card) -> void:
	var line := Panel.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color.TRANSPARENT
	frame.border_color = Color("#dcff78")
	frame.set_border_width_all(2)
	line.add_theme_stylebox_override("panel", frame)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	highlights.append(line)


func cancel_targeting() -> void:
	if target_slot < 0:
		return
	target_slot = -1
	for mark in corrosion_marks:
		mark.hide()
	for line in highlights:
		if is_instance_valid(line):
			line.hide()
			line.queue_free()
	highlights.clear()
	refresh_belt()
