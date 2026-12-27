extends CanvasLayer

const LabPanel = preload("res://scripts/roguelike/run_panel.gd")
const MAX_BATCH := 50
const ZOMBIE_FALLBACK_NAMES := {2: "旗帜僵尸", 10: "伴舞僵尸", 11: "鸭子救生圈僵尸", 25: "小鬼僵尸", 1001: "单人雪橇僵尸"}

@onready var game: MainGameManager = get_parent()
var screen: LabPanel
var toolbar: VBoxContainer
var feedback: Label
var feedback_timer: Timer

func _ready() -> void:
	name = "ExperimentTools"
	layer = 51
	process_mode = Node.PROCESS_MODE_ALWAYS
	toolbar = VBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 4)
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toolbar)
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toolbar.offset_left = -460
	toolbar.offset_right = 460
	toolbar.offset_top = -76
	toolbar.offset_bottom = -12
	feedback = Label.new()
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.add_theme_font_override("font", LabPanel.EXPEDITION_FONT)
	feedback.add_theme_font_size_override("font_size", 18)
	feedback.add_theme_color_override("font_color", Color("#fff4c8"))
	feedback.add_theme_color_override("font_outline_color", Color("#201b16"))
	feedback.add_theme_constant_override("outline_size", 7)
	feedback.custom_minimum_size.y = 24
	toolbar.add_child(feedback)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 7)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar.add_child(buttons)
	add_button(buttons, "1  词条库", toggle_library.bind(KEY_1), 34)
	add_button(buttons, "2  僵尸库", toggle_library.bind(KEY_2), 34)
	add_button(buttons, "3  +1000 阳光", add_sun, 34)
	add_button(buttons, "4  清除僵尸", clear_zombies, 34)
	add_button(buttons, "5  卡槽植物升级", upgrade_loadout, 34)
	add_button(buttons, "6  实验商店", toggle_shop, 34).name = "ExperimentShopButton"
	add_button(buttons, "7  种植零冷却", clear_planting_cooldowns, 34).name = "ClearPlantingCooldownsButton"
	add_button(buttons, "8  药水库", toggle_library.bind(KEY_8), 34).name = "ExperimentPotionLibrary"
	add_button(buttons, "嫁接", open_grafts, 34).name = "ExperimentGraftButton"
	add_button(buttons, "场地", choose_graft_terrain, 34).name = "ExperimentTerrainButton"
	feedback_timer = Timer.new()
	feedback_timer.one_shot = true
	feedback_timer.wait_time = 2.0
	feedback_timer.timeout.connect(func(): feedback.text = "")
	add_child(feedback_timer)
	toolbar.hide()

func _process(_delta: float) -> void:
	toolbar.visible = game.main_game_progress == MainGameManager.E_MainGameProgress.MAIN_GAME and not get_tree().paused

func _input(event: InputEvent) -> void:
	if RoguelikeRun.reward_modal_open():
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if game.main_game_progress != MainGameManager.E_MainGameProgress.MAIN_GAME:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	match key:
		KEY_KP_1: key = KEY_1
		KEY_KP_2: key = KEY_2
		KEY_KP_3: key = KEY_3
		KEY_KP_4: key = KEY_4
		KEY_KP_5: key = KEY_5
		KEY_KP_6: key = KEY_6
		KEY_KP_7: key = KEY_7
		KEY_KP_8: key = KEY_8
	if is_instance_valid(RoguelikeRun.modifier_library):
		if key == KEY_1:
			get_viewport().set_input_as_handled()
			RoguelikeRun.toggle_modifier_library()
		return
	if RoguelikeRun.panel is RoguelikeRun.ExpeditionShop:
		if key in [KEY_6, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			toggle_shop()
		return
	if is_instance_valid(screen) and key == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		SoundManager.play_ui_sfx(&"buttonclick")
		close_library()
		return
	if key not in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]:
		return
	# Leave numeric text entry to the spawn count field while it has focus.
	if is_instance_valid(screen) and get_viewport().gui_get_focus_owner() is LineEdit:
		return
	get_viewport().set_input_as_handled()
	match key:
		KEY_1, KEY_2, KEY_8:
			toggle_library(key)
		KEY_3:
			if not get_tree().paused: add_sun()
		KEY_4:
			if not get_tree().paused: clear_zombies()
		KEY_5:
			upgrade_loadout()
		KEY_6:
			toggle_shop()
		KEY_7:
			clear_planting_cooldowns()


func choose_graft_terrain() -> void:
	if get_tree().paused or RoguelikeRun.reward_modal_open():
		return
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Experiment)
	var chooser := LabPanel.new()
	chooser.use_original_style = true
	game.add_child(chooser)
	chooser.heading("实验室场地", "切换场地会重新布置战场，苗库和嫁接配置会带过去。")
	var options := chooser.row()
	for index in RoguelikeRun.Rules.BACKGROUNDS.size():
		chooser.button(options, RoguelikeRun.Rules.BACKGROUNDS[index], func(): chooser.submitted.emit(index))
	chooser.button(chooser.row(), "取消", func(): chooser.submitted.emit(-1))
	var terrain: int = await chooser.submitted
	chooser.queue_free()
	TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Experiment)
	if terrain >= 0:
		RoguelikeRun.run_data.level_index = terrain * 4
		RoguelikeRun.begin_level()


func open_grafts() -> void:
	if get_tree().paused or RoguelikeRun.reward_modal_open() or not RoguelikeRun.in_experiment():
		return
	SoundManager.play_ui_sfx(&"buttonclick")
	RoguelikeRun.open_graft_collection()


func clear_planting_cooldowns() -> void:
	if get_tree().paused or not RoguelikeRun.in_experiment():
		return
	RoguelikeRun.experiment_zero_plant_cooldown = true
	game.card_manager.card_slot_battle.refresh_expedition_prices()
	SoundManager.play_pickup_sfx()
	note("种植冷却已归零")


func toggle_shop() -> void:
	if RoguelikeRun.reward_modal_open():
		return
	if RoguelikeRun.panel is RoguelikeRun.ExpeditionShop:
		SoundManager.play_ui_sfx(&"buttonclick")
		RoguelikeRun.panel.submitted.emit(true)
	elif not get_tree().paused:
		SoundManager.play_ui_sfx(&"buttonclick")
		RoguelikeRun.show_shop()

func add_button(parent: Control, text: String, action: Callable, height: int) -> Button:
	var button := Button.new()
	LabPanel.style_button(button, text, height, true)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func note(text: String) -> void:
	feedback.text = text
	feedback_timer.start()

func add_sun() -> void:
	if get_tree().paused:
		return
	game.card_manager.card_slot_battle.add_sun(1000)
	SoundManager.play_pickup_sfx()
	note("获得 1000 阳光")

func clear_zombies() -> void:
	if get_tree().paused:
		return
	var cleared := 0
	for zombie in game.zombie_manager.all_zombies_1d.duplicate():
		if is_instance_valid(zombie) and not zombie.is_queued_for_deletion():
			zombie.character_death_disappear()
			cleared += 1
	SoundManager.play_ui_sfx(&"buttonclick" if cleared > 0 else &"buzzer")
	note("已清除 %d 只僵尸" % cleared if cleared > 0 else "场上没有僵尸")

func upgrade_loadout() -> void:
	if get_tree().paused or RoguelikeRun.reward_modal_open() or not RoguelikeRun.in_experiment():
		return
	var battle := game.card_manager.card_slot_battle
	var upgraded: Dictionary[int, int] = {}
	for card in battle.curr_cards:
		var id := card.card_plant_type
		if not upgraded.has(id) and RoguelikeRun.plant_can_upgrade(id):
			var level := RoguelikeRun.plant_level(id) + 1
			RoguelikeRun.run_data.plant_levels[id] = level
			upgraded[id] = level
	if upgraded.is_empty():
		SoundManager.play_ui_sfx(&"buzzer")
		note("卡槽植物已全部升至 %d 级" % RoguelikeRun.Rules.MAX_PLANT_LEVEL)
		return

	for row in game.plant_cell_manager.all_plant_cells:
		for cell: PlantCell in row:
			for plant in cell.plant_in_cell.values():
				if not is_instance_valid(plant) or plant.is_death:
					continue
				var id: int = plant.imitater_plant_type if plant is Plant999Imitater else plant.plant_type
				if upgraded.has(id):
					plant.update_expedition_level(upgraded[id])

	battle.refresh_expedition_prices()
	var upgrades: Array[Dictionary] = []
	for id: int in upgraded:
		upgrades.append({"kind": "plant", "id": id, "level": upgraded[id], "previous_level": upgraded[id] - 1, "status": "强化完成"})
	note("已将卡槽内 %d 种植物各升 1 级" % upgraded.size())
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Experiment)
	await RoguelikeRun.reveal_bonus_cards(upgrades)
	TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Experiment)

func toggle_library(key: Key) -> void:
	if key == KEY_1:
		close_library()
		RoguelikeRun.toggle_modifier_library()
		return
	if is_instance_valid(screen):
		close_library()
		SoundManager.play_ui_sfx(&"buttonclick")
		return
	if get_tree().paused:
		return
	SoundManager.play_ui_sfx(&"buttonclick")
	screen = LabPanel.new()
	screen.use_original_style = true
	screen.minimum_width = 790
	game.add_child(screen)
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Experiment)
	if key == KEY_8:
		build_potion_library()
	else:
		build_zombie_library()
	screen.button(screen.row(), "返回战场", close_library)

func close_library() -> void:
	if not is_instance_valid(screen):
		return
	screen.hide()
	screen.queue_free()
	screen = null
	TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Experiment)

func build_potion_library() -> void:
	screen.heading("实验模式：药水库")
	var belt := RoguelikeRun.potion_belt
	if not is_instance_valid(belt):
		return
	var scroll := screen.scroll_region(screen.row(), 330)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list := GridContainer.new()
	list.columns = 3
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 8)
	list.add_theme_constant_override("v_separation", 8)
	scroll.add_child(list)
	for id: String in belt.BOOK:
		var item := screen.relic_frame(list, 216)
		var title := screen.line(item, belt.BOOK[id][0], 19, Color("#f6e2aa"))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var description := screen.line(item, belt.BOOK[id][1], 15, Color("#fff4d6"))
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size.y = 56
		var claim := screen.button(item, "领取", grant_test_potion.bind(id), 30)
		claim.icon = belt.icons.get(id)
		claim.expand_icon = true
		claim.add_theme_constant_override("icon_max_width", 24)


func grant_test_potion(id: String) -> void:
	close_library()
	var belt := RoguelikeRun.potion_belt
	if is_instance_valid(belt) and await belt.grant(id):
		note("已领取" + belt.BOOK[id][0])


func build_zombie_library() -> void:
	screen.heading("实验模式：僵尸库")
	Global.global_read_data.ensure_almanac_loaded()
	var cols := screen.row()
	var scroll := screen.scroll_region(cols, 303)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var list := GridContainer.new()
	list.columns = 3
	list.add_theme_constant_override("h_separation", 6)
	list.add_theme_constant_override("v_separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var details := screen.relic_frame(cols, 192)
	var inspector := details.get_parent() as PanelContainer
	inspector.size_flags_horizontal = Control.SIZE_FILL
	details.add_theme_constant_override("separation", 7)
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(65, 90)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(portrait)
	var selected: Array[int] = [CharacterRegistry.ZombieType.Z001Norm]
	var name_label := screen.line(details, "", 21, Color("#f6e2aa"))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lanes := screen.line(details, "", 15, Color("#c4d6bf"))
	lanes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lanes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lanes.custom_minimum_size.y = 35
	var quantity := HBoxContainer.new()
	details.add_child(quantity)
	var quantity_label := screen.line(quantity, "数量", 17)
	quantity_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var count := SpinBox.new()
	count.name = "ZombieCount"
	count.min_value = 1
	count.max_value = MAX_BATCH
	count.value = 1
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.custom_minimum_size.y = 32
	var field := count.get_line_edit()
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font", LabPanel.EXPEDITION_FONT)
	field.add_theme_font_size_override("font_size", 19)
	field.add_theme_color_override("font_color", Color("#fff1c8"))
	field.add_theme_color_override("caret_color", Color("#fff1c8"))
	var field_style := StyleBoxFlat.new()
	field_style.bg_color = Color("#272738")
	field_style.border_color = Color("#747696")
	field_style.set_border_width_all(1)
	field_style.set_corner_radius_all(5)
	field.add_theme_stylebox_override("normal", field_style)
	for state in ["up_icon_modulate", "down_icon_modulate", "up_hover_icon_modulate", "down_hover_icon_modulate"]:
		count.add_theme_color_override(state, Color("#f3deb3"))
	quantity.add_child(count)
	var status := screen.line(details, "", 14, Color("#ffc486"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 27
	screen.button(details, "生成僵尸", func():
		count.apply()
		var requested := int(count.value)
		var created := spawn_zombies(selected[0], requested)
		if created == 0:
			SoundManager.play_ui_sfx(&"buzzer")
			status.text = "请先种下植物，为蹦极僵尸准备目标。"
			return
		SoundManager.play_ui_sfx(&"buttonclick")
		close_library()
		note("已生成 %d 只%s" % [created, zombie_name(selected[0])]
			if created == requested else "可用目标不足，已生成 %d / %d 只" % [created, requested])
	, 40, &"")
	var group := ButtonGroup.new()
	var select_type := func(id: int):
		selected[0] = id
		name_label.text = zombie_name(id)
		lanes.text = zombie_lane_note(id)
		status.text = ""
		for old_card in portrait.get_children():
			portrait.remove_child(old_card)
			old_card.queue_free()
		var prototype: Card = AllCards.all_zombie_card_prefabs.get(id)
		if prototype != null:
			var card: Card = prototype.duplicate()
			portrait.add_child(card)
			card.button.hide()
			card.cost.hide()
			card.scale = Vector2.ONE * 1.28
	for id: int in Global.character_registry.ZombieInfo:
		var choice := screen.button(list, zombie_name(id), select_type.bind(id), 36)
		choice.name = "Zombie%d" % id
		choice.toggle_mode = true
		choice.button_group = group
		choice.set_pressed_no_signal(id == selected[0])
	select_type.call(selected[0])

func zombie_name(id: int) -> String:
	var key: String = Global.character_registry.get_zombie_info(id, CharacterRegistry.ZombieInfoAttribute.ZombieName)
	var entries: Dictionary = Global.global_read_data.data_almanac.get("Zombie", {})
	var fallback: String = ZOMBIE_FALLBACK_NAMES.get(id, RoguelikeRun.Spawns.ZOMBIES.get(id, key))
	return entries.get(key, {}).get("名字", fallback)

func zombie_lane_note(id: int) -> String:
	if id == CharacterRegistry.ZombieType.Z021Bungi:
		return "空降，需要有植物的格子"
	if id == CharacterRegistry.ZombieType.Z014Bobsled:
		return "陆地，冰道可维持雪橇"
	var lane: int = Global.character_registry.get_zombie_info(id, CharacterRegistry.ZombieInfoAttribute.ZombieRowType)
	match lane:
		CharacterRegistry.ZombieRowType.Pool: return "水路，从右侧入场"
		CharacterRegistry.ZombieRowType.Land: return "陆地，从右侧入场"
		_: return "陆地或水路，从右侧入场"

func spawn_zombies(id: int, count: int) -> int:
	if id == CharacterRegistry.ZombieType.Z028Motorhome and not Zombie028Motorhome.can_spawn_in(game.game_para.game_sences):
		return 0
	var manager := game.zombie_manager
	var spawner := manager.zombie_wave_manager.zombie_wave_create_manager
	if id == CharacterRegistry.ZombieType.Z021Bungi:
		var cells := game.plant_cell_manager.get_cell_have_plant()
		for zombie in manager.all_zombies_1d:
			if zombie is Zombie021Bungi:
				cells.erase(zombie.plant_cell)
		cells.shuffle()
		var amount := mini(count, cells.size())
		for index in amount:
			spawner.spawn_bungi_on(cells[index])
		return amount

	var required_lane: int = Global.character_registry.get_zombie_info(id, CharacterRegistry.ZombieInfoAttribute.ZombieRowType)
	var available: Array[int] = []
	for lane in manager.all_zombie_rows.size():
		var row_type := manager.all_zombie_rows[lane].zombie_row_type
		if id == CharacterRegistry.ZombieType.Z028Motorhome and (lane < Zombie028Motorhome.FIRST_LANE or lane > Zombie028Motorhome.LAST_LANE):
			continue
		if required_lane == CharacterRegistry.ZombieRowType.Both or row_type == required_lane:
			available.append(lane)
	available.shuffle()
	for index in count:
		var lane := available[index % available.size()]
		var zombie: Zombie000Base = spawner.wave_create_zombie(id, lane, -1)
		zombie.position.x -= 13 * (floori(float(index) / available.size()) % 5)
	return count
