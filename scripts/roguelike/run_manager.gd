extends Node

const Rules = preload("res://scripts/roguelike/roguelike_rules.gd")
const RunData = preload("res://scripts/roguelike/run_data.gd")
const Grafts = preload("res://scripts/roguelike/expedition_grafts.gd")
const GraftPanel = preload("res://scripts/roguelike/graft_panel.gd")
const RewardList = preload("res://scripts/roguelike/reward_list.gd")
const RunPanel = preload("res://scripts/roguelike/run_panel.gd")
const BonusRewardPanel = preload("res://scripts/roguelike/bonus_reward_panel.gd")
const PlantUpgradeAnimation = preload("res://scripts/roguelike/plant_upgrade_animation.gd")
const LevelRewardDrop = preload("res://scripts/roguelike/level_reward_drop.gd")
const PlantDrops = preload("res://scripts/roguelike/plant_reward_drops.gd")
const ModifierBoxes = preload("res://scripts/roguelike/modifier_boxes.gd")
const ModifierBoxDrops = preload("res://scripts/roguelike/modifier_box_drops.gd")
const Curses = preload("res://scripts/roguelike/expedition_curses.gd")
const ModifierLibrary = preload("res://scripts/roguelike/modifier_library.gd")
const SunPlantModifiers = preload("res://scripts/roguelike/sun_plant_modifiers.gd")
const PlantChoice = preload("res://scripts/roguelike/extra_plant_choice.gd")
const CombatModifiers = preload("res://scripts/roguelike/combat_modifiers.gd")
const AshModifiers = preload("res://scripts/roguelike/ash_modifiers.gd")
const PultModifiers = preload("res://scripts/roguelike/pult_modifiers.gd")
const SupportModifiers = preload("res://scripts/roguelike/support_modifiers.gd")
const FleetingModifiers = preload("res://scripts/roguelike/fleeting_modifiers.gd")
const PotionBelt = preload("res://scripts/roguelike/expedition_potions.gd")
const CharacterSkill = preload("res://scripts/roguelike/expedition_character_skill.gd")
const SingleUseModifiers = preload("res://scripts/roguelike/single_use_modifiers.gd")
const UtilityModifiers = preload("res://scripts/roguelike/utility_modifiers.gd")
const MushroomModifiers = preload("res://scripts/roguelike/mushroom_modifiers.gd")
const SilverBadge = preload("res://scripts/roguelike/silver_badge.gd")
const ExpeditionShop = preload("res://scripts/roguelike/expedition_shop.gd")
signal silver_changed

const Route = preload("res://scripts/roguelike/expedition_route.gd")
const RoutePanel = preload("res://scripts/roguelike/route_panel.gd")
const PlantCollection = preload("res://scripts/roguelike/plant_collection_view.gd")
const OpeningBoxReel = preload("res://scripts/roguelike/opening_box_reel.gd")
const CampPanel = preload("res://scripts/roguelike/camp_panel.gd")
const ActIntro = preload("res://scripts/roguelike/act_intro.gd")
const Characters = preload("res://scripts/roguelike/expedition_characters.gd")
const CharacterSelect = preload("res://scripts/roguelike/expedition_character_select.gd")
const ROUTE_VERSION := 4
const Spawns = preload("res://scripts/roguelike/expedition_spawns.gd")
const SpawnConsole = preload("res://scripts/roguelike/spawn_console.gd")
const LEVEL_COUNT := Route.LEVEL_COUNT
const VictoryHistory = preload("res://scripts/roguelike/expedition_history.gd")
const Bounties = preload("res://scripts/roguelike/expedition_bounties.gd")
const BossRules = preload("res://scripts/roguelike/expedition_boss_rules.gd")
const Events = preload("res://scripts/roguelike/expedition_events.gd")
const EventFlow = preload("res://scripts/roguelike/expedition_event_flow.gd")
const REWARD_BEAT := 0.55
const FLEETING_DROP_DELAY := 0.5

var event_flow := EventFlow.new(self)
var experiment_mode := false
var lab_graft_slots: Dictionary[int, Array] = {}
var experiment_imitater := 0
var experiment_zero_plant_cooldown := false
var run_data: RunData
var locked_curse_plant := 0
var curse_plantings: Dictionary[int, int] = {}
var ash_modifiers := AshModifiers.new()
var fleeting_modifiers := FleetingModifiers.new()
var cabbage_upgrade_price := PultModifiers.CABBAGE_START_PRICE
var cabbage_bonus_throws := 0
var potion_belt: PotionBelt
var character_skill: CharacterSkill
var single_use_modifiers := SingleUseModifiers.new()
var battle_data: ResourceLevelData
var panel: RunPanel
var modifier_library: ModifierLibrary
var bonus_panel: BonusRewardPanel
var plant_choice_panel: PlantChoice
var graft_panel: RunPanel
var rng := RandomNumberGenerator.new()
var silver_badge: SilverBadge
var health_badge: Control
var shop_stock: Array = []
var shop_box_open := false
var level_route_kind := "battle"
var level_elite_buff := Spawns.EliteBuff.NONE
var level_boss_buff := BossRules.Kind.NONE
var boss_blocked_mower_lane := -1
var level_spawn_config: Dictionary = {}
var level_started := 0
var nut_heal_sun_remainder := 0
var sun_peacetime_speed_active := false
var level_spent := 0
var level_kills := 0
var bounty_mowers_lost := 0
var blocked_lane := -1
var loan_plant_for_battle := 0
var final_battle_levels: Dictionary[int, int] = {}
var battle_plantings: Dictionary[int, int] = {}
var bounty_shovel_removals := 0
var level_plants_eaten := 0
var level_plant_lost := false
var level_health_lost := false
var sun_shroom_growths := 0
var reward_open := false
var reward_waiting := false
var ending := false
var planted_count := 0
var manual_plant_count := 0
var loan_remaining := 0
var rapid_start_timer: SceneTreeTimer
var plant_drops: PlantDrops
var relic_inventory: RunPanel
var relic_inventory_menu: Control
var plant_reward_ids: Array = []
var shooter_plantings := 0
var pause_map: RoutePanel
var collection_view: PlantCollection
var collection_parent_map: RoutePanel
var browser_menu: Control
var clock_tick_at := -1
var clock_focused := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if clock_tick_at < 0 or run_data == null:
		return
	var now := Time.get_ticks_msec()
	var pause_factors := TreePauseManager.curr_pause_factor
	if clock_focused and not pause_factors.get(TreePauseManager.E_PauseFactor.Menu, false) \
			and not pause_factors.get(TreePauseManager.E_PauseFactor.Experiment, false) \
			and not pause_factors.get(TreePauseManager.E_PauseFactor.GameOver, false):
		run_data.played_msec += now - clock_tick_at
	clock_tick_at = now


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_IN:
			clock_focused = true
			if clock_tick_at >= 0:
				clock_tick_at = Time.get_ticks_msec()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			clock_focused = false
		NOTIFICATION_WM_CLOSE_REQUEST:
			if clock_tick_at >= 0:
				save_view_progress()


func play_time_seconds() -> int:
	return int(run_data.played_msec / 1000.0) if run_data != null else 0


func in_battle() -> bool:
	return battle_data != null and is_instance_valid(Global.main_game) and Global.main_game.game_para == battle_data

func has_battle_modifier(id: String) -> bool:
	return in_battle() and layer_count(id) > 0

func natural_plant_tags(plant: int) -> Array:
	if plant == CharacterRegistry.PlantType.Null:
		return []
	Global.global_read_data.ensure_almanac_loaded()
	var key: String = Global.character_registry.get_plant_info(plant, CharacterRegistry.PlantInfoAttribute.PlantName)
	var data: Dictionary = Global.global_read_data.data_almanac.get("Plant", {}).get(key, {})
	return data.get("分类", [])


func tags_with_grafts(plant: int, donors: Array) -> Array:
	var tags := natural_plant_tags(plant)
	if not donors.is_empty():
		tags = tags.duplicate()
		for donor: int in donors:
			for tag: String in natural_plant_tags(donor):
				if tag not in tags:
					tags.append(tag)
	if 36 in donors and "支援" not in tags:
		tags.append("支援")
	if layer_count("shooter_as_pult") > 0 and "射手" in tags and "投手" not in tags:
		tags = tags + ["投手"]
	if layer_count("pult_as_shooter") > 0 and "投手" in tags:
		tags = tags.duplicate()
		for tag in ["射手", "坚果", "一次性", "灰烬"]:
			if tag not in tags:
				tags.append(tag)
	return tags


func plant_tags(plant: int, include_grafts := true) -> Array:
	return tags_with_grafts(plant, grafts_for(plant) if include_grafts else [])


func planted_tags(plant: Plant000Base) -> Array:
	return tags_with_grafts(plant.plant_type, plant.get_meta(Grafts.SNAPSHOT, []))


func graft_stock() -> Array[int]:
	return run_data.graft_inventory.duplicate() if run_data != null else []


func can_host_grafts(plant: int) -> bool:
	return plant != 0 and not Global.character_registry.AllPrePlantPurple.has(plant)


func graft_host(donor: int) -> int:
	if run_data == null:
		return 0
	var host: int = run_data.graft_assignments.get(donor, 0)
	return host if host in run_data.collection and can_host_grafts(host) else 0


func grafts_for(plant: int) -> Array[int]:
	var donors: Array[int] = []
	if run_data == null or not can_host_grafts(plant):
		return donors
	if experiment_mode:
		donors.assign(lab_graft_slots.get(plant, []))
		return donors
	if run_data.graft_slot_assignments.has(plant):
		donors.assign(run_data.graft_slot_assignments[plant])
		return donors
	for donor: int in run_data.graft_inventory:
		if graft_host(donor) == plant:
			donors.append(donor)
	return donors


func obtain_graft(donor: int) -> bool:
	if run_data == null or donor not in Grafts.LAB_DONORS:
		return false
	run_data.graft_inventory.append(donor)
	return true


func graft_capacity() -> int:
	var gardener := run_data != null and run_data.character_id == Characters.GARDENER
	return Grafts.MAX_PER_HOST + int(layer_count("graft_capacity") > 0) + int(gardener)


func graft_relic_speed(count: int) -> float:
	return (0.15 if count > 0 and layer_count("graft_speed") > 0 else 0.0) \
		+ (0.25 if count >= 3 and layer_count("graft_three_speed") > 0 else 0.0)


func effective_card_level(plant: int, level: int, preview: Array[Card] = [], include_grafts := true) -> int:
	var adjusted := PultModifiers.effective_level(plant, level, preview)
	return graft_relic_level(adjusted, grafts_for(plant).size()) if include_grafts and plant not in Rules.FIXED_LEVEL_PLANTS else adjusted


func graft_relic_level(level: int, count: int) -> int:
	return mini(Rules.MAX_PLANT_LEVEL, level + int(count >= 3 and layer_count("graft_three_level") > 0))


func draw_graft_donor() -> int:
	return Grafts.draw_donor(rng, Grafts.COMMON_DONORS)


func active_craters() -> int:
	if not has_battle_modifier("mushroom_doom_crater"):
		return 0
	var count := 0
	for row: Array in Global.main_game.plant_cell_manager.all_plant_cells:
		for cell: PlantCell in row:
			count += int(cell.curr_special_state_plant.get(PlantCell.E_SpecialStatePlant.IsCrater, false))
	return count


func can_edit_grafts() -> bool:
	return run_data != null and (experiment_mode or run_data.route_lane < 0 or choosing_battle_cards())


func choosing_battle_cards() -> bool:
	return in_battle() and Global.main_game.main_game_progress == MainGameManager.E_MainGameProgress.CHOOSE_CARD


func equip_graft(donor: int, host: int, replaced := 0) -> bool:
	if not can_edit_grafts() or donor not in run_data.graft_inventory:
		return false
	if host == 0:
		if replaced != 0:
			return false
		run_data.graft_assignments.erase(donor)
	else:
		if not can_host_grafts(host) or host not in run_data.collection or host in run_data.hibernating_plants:
			return false
		if replaced != 0 and (replaced == donor or graft_host(replaced) != host):
			return false
		if graft_host(donor) == host:
			return replaced == 0
		if replaced != 0:
			run_data.graft_assignments.erase(replaced)
		elif grafts_for(host).size() >= graft_capacity():
			return false
		run_data.graft_assignments[donor] = host
	checkpoint()
	return true


func available_graft_copies(donor: int) -> int:
	var count := graft_stock().count(donor)
	for host: int in run_data.collection:
		count -= grafts_for(host).count(donor)
	return count


func set_graft_slot(host: int, slot: int, donor: int) -> bool:
	if not can_edit_grafts() or not can_host_grafts(host) or host not in run_data.collection or host in run_data.hibernating_plants \
			or slot < 0 or slot >= graft_capacity():
		return false
	var slots := grafts_for(host)
	if slot > slots.size():
		return false
	if donor == 0:
		if slot == slots.size():
			return false
		slots.remove_at(slot)
	elif slot == slots.size():
		if available_graft_copies(donor) <= 0:
			return false
		slots.append(donor)
	elif slots[slot] != donor:
		if available_graft_copies(donor) <= 0:
			return false
		slots[slot] = donor
	if experiment_mode:
		lab_graft_slots[host] = slots
	else:
		for old_donor: int in run_data.graft_assignments.keys():
			if run_data.graft_assignments[old_donor] == host:
				run_data.graft_assignments.erase(old_donor)
		run_data.graft_slot_assignments[host] = slots
		checkpoint()
	return true


func graft_coffee_awake(plant: Plant000Base) -> bool:
	if not in_battle() or "菇" not in planted_tags(plant):
		return false
	var slots: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	if not is_instance_valid(slots):
		return false
	return slots.curr_cards.any(func(card: Card): return not card.is_fleeting and 36 in grafts_for(card.card_plant_type))


func release_plant_grafts(plant: int) -> void:
	lab_graft_slots.erase(plant)
	run_data.graft_slot_assignments.erase(plant)
	for donor: int in run_data.graft_assignments.keys():
		if run_data.graft_assignments[donor] == plant:
			run_data.graft_assignments.erase(donor)


func battle_actions_running() -> bool:
	return in_battle() and not ending and Global.main_game.main_game_progress == MainGameManager.E_MainGameProgress.MAIN_GAME

func equip_sun_plant(plant: Plant000Base) -> void:
	if in_battle():
		SunPlantModifiers.equip(plant)

func on_sun_plant_bite(plant: Plant000Base) -> void:
	if battle_actions_running():
		SunPlantModifiers.on_bite(plant)

func on_sun_received(amount: int) -> void:
	if amount <= 0 or not battle_actions_running() or layer_count("sun_heals_nuts") == 0:
		return
	var total := nut_heal_sun_remainder + amount
	@warning_ignore("integer_division")
	var pulses := total / 25
	nut_heal_sun_remainder = total % 25
	if pulses > 0:
		SunPlantModifiers.heal_nuts(Global.main_game, pulses)

func in_experiment() -> bool:
	return experiment_mode and in_battle()

func start_experiment() -> void:
	if get_tree().current_scene == null:
		return
	clock_tick_at = -1
	experiment_mode = true
	experiment_imitater = 0
	experiment_zero_plant_cooldown = false
	lab_graft_slots.clear()
	run_data = RunData.new()
	rng.randomize()
	run_data.run_seed = rng.seed
	run_data.level_index = 8
	run_data.collection.assign(AllCards.all_plant_card_prefabs.keys())
	run_data.loadout.assign(Rules.STARTER)
	begin_level()

func checkpoint_path() -> String:
	return "user://%s/roguelike/run.tres" % Global.user_manager.curr_user_name

func checkpoint() -> void:
	if not experiment_mode:
		run_data.route_version = ROUTE_VERSION
		write_checkpoint(run_data)


func write_checkpoint(data: RunData) -> void:
	var path := checkpoint_path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var pending := path.get_basename() + ".pending.tres"
	if ResourceSaver.save(data, pending) != OK or DirAccess.rename_absolute(pending, path) != OK:
		push_error("肉鸽关卡存档失败")


func load_checkpoint() -> RunData:
	var path := checkpoint_path()
	if not FileAccess.file_exists(path):
		return null
	var saved := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as RunData
	if saved == null or saved.route_version != ROUTE_VERSION:
		return null
	saved.pending_graft_offer.clear()
	# The inventory already contains installed copies, so only their placement is removed.
	for host: int in saved.graft_slot_assignments.keys():
		if not can_host_grafts(host):
			saved.graft_slot_assignments.erase(host)
	for donor: int in saved.graft_assignments.keys():
		if not can_host_grafts(saved.graft_assignments[donor]):
			saved.graft_assignments.erase(donor)
	saved.curses.assign(saved.curses.filter(func(id: String): return Curses.ENTRIES.has(id)))
	for id: String in saved.relics.keys():
		if not Rules.RELICS.has(id):
			saved.relics.erase(id)
			continue
		var limit: int = Rules.RELICS[id].max_stack
		if limit > 0:
			saved.relics[id] = clampi(int(saved.relics[id]), 0, limit)
	return saved


func save_view_progress() -> void:
	if run_data == null or run_data.finished or experiment_mode:
		return
	var saved := load_checkpoint()
	if saved == null or saved.run_seed != run_data.run_seed:
		return
	saved.played_msec = run_data.played_msec
	saved.route_ink = run_data.route_ink
	saved.route_ink_layout_version = run_data.route_ink_layout_version
	write_checkpoint(saved)

func clear_checkpoint() -> void:
	if experiment_mode:
		return
	var path := checkpoint_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func start_expedition() -> void:
	if get_tree().current_scene == null or is_instance_valid(panel) or is_instance_valid(plant_drops):
		return
	experiment_mode = false
	Global.game_para = null
	var saved := load_checkpoint()
	if saved != null and saved.level_index >= 0 and saved.level_index < LEVEL_COUNT and not saved.finished:
		run_data = saved
		if run_data.played_msec == 0:
			run_data.played_msec = int(run_data.stats.seconds) * 1000
		if run_data.health == 0:
			fail_expedition()
			return
		clock_tick_at = Time.get_ticks_msec()
		resume_route()
		return
	choose_expedition_character()

func show_opening_tutorial() -> void:
	var dialog := CrazyDaveDialogResource.new()
	var tutorial_lines := [
		"欢迎来远征！在地图上挑一条路，打赢战斗，收集新植物和词条。",
		"嫁接苗能给植物加效果。打开地图或战前选卡页的「嫁接」，把苗拖到宿主上，也能拖回苗库。",
		"困难战斗会给僵尸额外强化，小推车用掉后不会补回来。赢了能强化一张还没满级的植物卡。",
		"每层最后是首领战。开打前先看看本关的特殊规则，选好植物再出发。",
		"特殊僵尸要小心！铁门会反弹豌豆，黑橄榄啃得特别快。旗帜波时也要留意墓碑。",
		"词条里的［射手］、［阳光］是植物分类，［转瞬］是用完就消失的临时卡。选词条时停一下鼠标，就能看解释。",
	]
	var tutorial_voices: Array[AudioStream] = [
		preload("res://assets/audio/SFX/carzy/crazydaveshort1.ogg"),
		preload("res://assets/audio/SFX/carzy/crazydaveshort2.ogg"),
		preload("res://assets/audio/SFX/carzy/crazydavelong1.ogg"),
		preload("res://assets/audio/SFX/carzy/crazydavelong3.ogg"),
		preload("res://assets/audio/SFX/carzy/crazydaveshort3.ogg"),
		preload("res://assets/audio/SFX/carzy/crazydavescream.ogg"),
	]
	for index in tutorial_lines.size():
		var detail := CrazyDaveDialogDetailResource.new()
		detail.text = tutorial_lines[index]
		if index < tutorial_voices.size():
			detail.voice = tutorial_voices[index]
		dialog.dialog_detail_list.append(detail)
	var overlay := CanvasLayer.new()
	overlay.name = "ExpeditionOpeningTutorial"
	overlay.layer = 94
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene.add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color("#22201573")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dave: CrazyDave = SceneRegistry.CRAZY_DAVE.instantiate()
	dave.position = Vector2(136, 107)
	dave.scale = Vector2.ONE * 0.54
	dave.init_dave(dialog)
	overlay.add_child(dave)
	var bubble := dave.get_node("SpeechBubble") as Control
	bubble.position = Vector2(72, 670)
	dave.bubble_2.size = Vector2(1510, 193)
	dave.speech_text_label.custom_minimum_size = Vector2(1440, 140)
	dave.speech_text_label.add_theme_font_size_override("font_size", 34)
	dave.speech_text_label.get_parent().position = Vector2(22, 10)
	var click := dave.dave_dialog_mouse_press_panel
	dave.move_child(click, -1)
	click.position = -dave.position / dave.scale
	click.size = get_viewport().get_visible_rect().size / dave.scale

	var skip := Button.new()
	skip.name = "SkipDaveTutorial"
	RunPanel.style_button(skip, "跳过教程", 36, true)
	overlay.add_child(skip)
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -141
	skip.offset_right = -22
	skip.offset_top = 18
	skip.offset_bottom = 54
	skip.pressed.connect(dave.signal_dave_leave_end.emit)
	SoundManager.connect_ui_click(skip, &"buttonclick")
	await dave.signal_dave_leave_end
	SoundManager.crazy_dave_player.stop()
	overlay.hide()
	overlay.queue_free()


func choose_expedition_character() -> void:
	close_panel()
	var settings := ConfigFile.new()
	var path := checkpoint_path().get_base_dir().path_join("preferences.cfg")
	settings.load(path)
	var picker := CharacterSelect.new()
	panel = picker
	get_tree().current_scene.add_child(picker)
	picker.set_difficulty(int(settings.get_value("expedition", "difficulty", Characters.DEFAULT_DIFFICULTY)))
	var selection: Dictionary = await picker.submitted
	close_panel()
	if selection.is_empty():
		if run_data != null and run_data.finished:
			to_menu()
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	settings.set_value("expedition", "difficulty", selection.difficulty)
	settings.save(path)
	new_run(selection.character, selection.difficulty)


func new_run(character_id: String, difficulty: int) -> void:
	loan_plant_for_battle = 0
	last_route_scroll_act = -1
	experiment_mode = false
	run_data = RunData.new()
	run_data.character_id = character_id
	run_data.difficulty = difficulty
	run_data.max_health = Characters.CHARACTERS[character_id].health
	run_data.health = Characters.starting_health(run_data.max_health, difficulty)
	clock_tick_at = Time.get_ticks_msec()
	rng.randomize()
	run_data.run_seed = rng.seed
	run_data.sparse_routes = true
	run_data.collection.assign(Rules.STARTER)
	run_data.loadout.assign(Rules.STARTER)
	var buster_level := Characters.grave_buster_level(difficulty)
	if buster_level > 0:
		grant_bonus_plant(CharacterRegistry.PlantType.P012GraveBuster, buster_level)
	run_data.route_version = ROUTE_VERSION
	run_data.route_ink_layout_version = RoutePanel.INK_LAYOUT_VERSION
	rng.seed = hash([run_data.run_seed, -1])
	await show_act_intro()
	var opening_map := RoutePanel.new()
	opening_map.backdrop_only = true
	get_tree().current_scene.add_child(opening_map)
	populate_route_map(opening_map, route_rows(), -1, true)
	if Spawns.tutorial_enabled():
		await show_opening_tutorial()
	var drops := make_plant_drops()
	plant_drops = drops
	var opening_cards := roll_plants()
	var claim_all := character_id == Characters.HUNTER
	var title := "开局奖励：领取全部植物卡" if claim_all else "开局奖励：选择一张植物卡"
	drops.offer_choices(title, &"seedlift", opening_cards.size(), claim_all)
	for id in opening_cards:
		drops.drop_card(id, Vector2.ZERO, 0.0, true)
	var plant: int = await drops.plant_chosen
	var rewards := opening_cards if claim_all else [plant]
	for id: int in rewards:
		apply_plant_reward(id)
		if id not in run_data.loadout:
			run_data.loadout.append(id)
	await get_tree().create_timer(REWARD_BEAT, true, false, true).timeout
	drops.hide()
	drops.queue_free()
	plant_drops = null
	await open_starting_box()
	if difficulty >= 13:
		await choose_curse(3, "开局诅咒")
	opening_map.hide()
	opening_map.queue_free()
	checkpoint()
	show_route()

func show_act_intro() -> void:
	close_panel()
	var intro := ActIntro.new()
	panel = intro
	get_tree().current_scene.add_child(intro)
	var index := run_data.level_index
	var area := Route.terrain_label(Route.act(index), Rules.BACKGROUNDS)
	intro.play(Route.act(index) + 1, area, route_forecast(index))
	await intro.submitted
	close_panel()


func open_starting_box() -> void:
	var types := ModifierBoxes.BOXES.keys()
	types.erase("rainbow")
	var winner: String = types[rng.randi_range(0, types.size() - 1)]
	var sequence := opening_reel_sequence(types, winner, rng)
	var graft_rng := RandomNumberGenerator.new()
	graft_rng.seed = hash([run_data.run_seed, "opening-graft"])
	var graft := draw_reward_graft(graft_rng)
	var graft_sequence := opening_reel_sequence(Grafts.COMMON_DONORS, graft, graft_rng)
	var reel := OpeningBoxReel.new()
	panel = reel
	get_tree().current_scene.add_child(reel)
	reel.spin(winner, sequence, graft, graft_sequence)
	await reel.submitted
	receive_opening_graft(graft)
	close_panel()
	await claim_modifier_box(ModifierBoxes.opening_contents(winner, run_data.relics, capacity(), rng, dream_interests()), false, true)


func draw_reward_graft(draw: RandomNumberGenerator) -> int:
	return Grafts.COMMON_DONORS[draw.randi_range(0, Grafts.COMMON_DONORS.size() - 1)]


func receive_opening_graft(donor: int) -> void:
	if obtain_graft(donor) and run_data.character_id == Characters.GARDENER:
		obtain_graft(donor)


func opening_reel_sequence(types: Array, winner: Variant, random: RandomNumberGenerator) -> Array:
	var sequence := []
	for index in 13:
		var options := types.duplicate()
		if not sequence.is_empty():
			options.erase(sequence[-1])
		if index == 10:
			options.erase(winner)
		sequence.append(winner if index == 11 else options[random.randi_range(0, options.size() - 1)])
	return sequence


func open_panel(title: String, description: String, use_original_style := false) -> RunPanel:
	close_panel()
	panel = RunPanel.new()
	panel.use_original_style = use_original_style
	get_tree().current_scene.add_child(panel)
	var heading := panel.heading(title, description)
	if title == ModifierBoxes.BOXES.rainbow.title:
		RunPanel.style_rainbow(heading)
	elif title.begins_with(ModifierBoxes.BOXES.dream.title):
		heading.add_theme_color_override("font_color", Color("#f7dcc2"))
	return panel

func close_panel() -> void:
	if is_instance_valid(panel):
		panel.queue_free()
		panel.hide()
	panel = null

func open_spawn_console() -> void:
	if is_instance_valid(panel) or is_instance_valid(plant_drops):
		return
	var scene := get_tree().current_scene
	if scene == null or scene.get_node_or_null("SpawnConsole") != null:
		return
	scene.add_child(SpawnConsole.new())


func route_terrain(index: int) -> int:
	if experiment_mode:
		return Rules.chapter(index)
	return Route.terrain(index)


func route_forecast(index: int) -> PackedStringArray:
	var forecast := PackedStringArray()
	if experiment_mode:
		return forecast
	for act_index in range(Route.act(index) + 1, Route.ACTS):
		forecast.append("第 %d 层　%s" % [act_index + 1, Route.terrain_label(act_index, Rules.BACKGROUNDS)])
	return forecast


func route_rows() -> Array[Array]:
	var act_index := Route.act(run_data.level_index)
	var box_ids := ModifierBoxes.BOXES.keys()
	box_ids.erase("dream")
	var rows := Route.build(run_data.run_seed, act_index, box_ids, run_data.sparse_routes)
	Bounties.assign_nodes(rows, run_data.run_seed, act_index)
	return rows


func current_route_node() -> Dictionary:
	if experiment_mode or run_data.route_lane < 0:
		return {}
	return Route.node_at(route_rows(), Route.offset(run_data.level_index), run_data.route_lane)


func resume_route() -> void:
	if run_data.route_lane < 0:
		show_route()
	else:
		enter_route_node()


var last_route_scroll := -1
var last_route_scroll_act := -1


func show_route() -> void:
	close_panel()
	var map := RoutePanel.new()
	panel = map
	get_tree().current_scene.add_child(map)
	var index := run_data.level_index
	var depth := Route.offset(index)
	var previous := int(run_data.route_path.get(str(index - 1), -1))
	var rows := route_rows()
	if last_route_scroll_act == Route.act(index):
		map.return_scroll = last_route_scroll
	populate_route_map(map, rows, previous)
	if in_battle():
		TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Reward)
		var stage_music: AudioStream = Global.main_game.bgm_main_game
		if stage_music != null and not SoundManager.bgm_play.playing:
			SoundManager.play_bgm(stage_music)
	var selection: Variant = await map.submitted
	last_route_scroll = map.scroll.scroll_vertical
	last_route_scroll_act = Route.act(index)
	var jump := selection is Vector2i and map.jump_enabled
	close_panel()
	if jump:
		var target: Vector2i = selection
		if activate_route_jump(rows, target):
			checkpoint()
			enter_route_node()
		else:
			show_route()
		return
	var lane: int = selection
	if lane == RoutePanel.ABANDON_RUN:
		abandon_run()
		return
	if lane < 0:
		to_menu()
		return
	if run_data.route_lane >= 0:
		if lane == run_data.route_lane:
			enter_route_node()
		else:
			show_route()
		return
	if not Route.is_reachable(rows, depth, previous, lane):
		show_route()
		return
	run_data.route_lane = lane
	run_data.route_path[str(index)] = lane
	checkpoint()
	enter_route_node()


func activate_route_jump(rows: Array[Array], target: Vector2i) -> bool:
	if target.y < 0 or target.y >= rows.size() or Route.node_at(rows, target.y, target.x).is_empty():
		return false
	var index: int = Route.ACT_STARTS[Route.act(run_data.level_index)] + target.y
	for visited: String in run_data.route_path.keys():
		if int(visited) >= index:
			run_data.route_path.erase(visited)
			run_data.route_kinds.erase(visited)
	run_data.level_index = index
	run_data.route_lane = target.x
	run_data.route_path[str(index)] = target.x
	return true


func populate_route_map(map: RoutePanel, rows: Array[Array], previous: int, read_only := false) -> void:
	var index := run_data.level_index
	var act_index := Route.act(index)
	map.plants_requested.connect(show_run_plants.bind(map))
	if not read_only:
		map.grafts_requested.connect(open_graft_collection.bind(map))
	map.ink_committed.connect(func(strokes: Array[PackedVector2Array]):
		run_data.route_ink[act_index] = strokes
		run_data.route_ink_layout_version = RoutePanel.INK_LAYOUT_VERSION
		save_view_progress())
	map.display(rows, index, route_forecast(index), previous, run_data.route_path,
		run_data.silver, run_data.health, Spawns.load_all(),
		run_data.route_ink.get(act_index, []), read_only, run_data.route_lane)


func can_open_pause_browser() -> bool:
	return in_battle() and not experiment_mode \
		and TreePauseManager.curr_pause_factor.get(TreePauseManager.E_PauseFactor.Menu, false) \
		and not expedition_browser_open()


func show_map_from_pause(menu: Control) -> void:
	if not can_open_pause_browser():
		return
	browser_menu = menu
	menu.hide()
	pause_map = RoutePanel.new()
	pause_map.name = "PauseRouteMap"
	get_tree().current_scene.add_child(pause_map)
	var previous := int(run_data.route_path.get(str(run_data.level_index - 1), -1))
	populate_route_map(pause_map, route_rows(), previous, true)
	pause_map.submitted.connect(func(selection):
		if selection == RoutePanel.ABANDON_RUN:
			abandon_run()
		else:
			close_expedition_browser())


func show_plants_from_pause(menu: Control) -> void:
	if not can_open_pause_browser():
		return
	browser_menu = menu
	menu.hide()
	show_run_plants()


func open_graft_collection(from_map: RoutePanel = null, from_selection := false) -> void:
	if run_data == null or is_instance_valid(graft_panel) or (from_selection and not choosing_battle_cards()):
		return
	var laboratory := in_experiment()
	if laboratory:
		TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Experiment)
	elif not from_selection and (not is_instance_valid(from_map) or run_data.route_lane >= 0):
		return
	if is_instance_valid(from_map):
		from_map.set_process_input(false)
		from_map.set_process_unhandled_input(false)
	graft_panel = GraftPanel.new()
	get_tree().current_scene.add_child(graft_panel)
	graft_panel.layer = 97
	graft_panel.manage(laboratory)
	await graft_panel.submitted
	close_graft_panel()
	if is_instance_valid(from_map):
		from_map.set_process_input(true)
		from_map.set_process_unhandled_input(true)
	if laboratory:
		TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Experiment)
		if not from_selection:
			Global.main_game.card_manager.card_slot_battle.refresh_expedition_prices()


func close_graft_panel() -> void:
	if is_instance_valid(graft_panel):
		graft_panel.hide()
		graft_panel.queue_free()
	graft_panel = null


func show_run_plants(from_map: RoutePanel = null) -> void:
	if is_instance_valid(collection_view) or run_data == null:
		return
	collection_parent_map = from_map
	if is_instance_valid(from_map):
		from_map.set_process_input(false)
		from_map.set_process_unhandled_input(false)
	collection_view = PlantCollection.new()
	get_tree().current_scene.add_child(collection_view)
	collection_view.display(run_data.collection)
	collection_view.submitted.connect(close_expedition_browser.unbind(1))


func expedition_browser_open() -> bool:
	return is_instance_valid(collection_view) or is_instance_valid(pause_map)


func close_expedition_browser() -> void:
	if is_instance_valid(collection_view):
		collection_view.hide()
		collection_view.queue_free()
		collection_view = null
		if is_instance_valid(collection_parent_map):
			collection_parent_map.set_process_input(true)
			collection_parent_map.set_process_unhandled_input(true)
			collection_parent_map = null
			return
	elif is_instance_valid(pause_map):
		pause_map.hide()
		pause_map.queue_free()
		pause_map = null
	if is_instance_valid(browser_menu):
		browser_menu.show()
	browser_menu = null


func enter_route_node() -> void:
	var node := current_route_node()
	var kind: String = node.get("kind", "battle")
	if kind == "mystery":
		kind = Route.reveal_mystery(run_data.run_seed, run_data.level_index, run_data.route_lane)
	run_data.route_kinds[str(run_data.level_index)] = kind
	match kind:
		"battle", "elite", "boss":
			var bounty: String = node.get("bounty", "")
			if not bounty.is_empty() and run_data.route_bounty_choice != "skip" and not Bounties.ENTRIES.has(run_data.route_bounty_choice):
				await choose_bounty(bounty)
			begin_level()
			return
		"shop":
			await show_shop()
		"camp":
			var proceed := await show_camp()
			if not proceed:
				show_route()
				return
		"chest":
			await show_route_chest()
		"event":
			await show_route_event()
			if run_data.health == 0:
				fail_expedition()
				return
	advance_route()


func show_route_event() -> void:
	var backdrop := make_route_backdrop("EventRouteBackdrop")
	await event_flow.show_event()
	backdrop.hide()
	backdrop.queue_free()


func make_route_backdrop(backdrop_name: String) -> RoutePanel:
	var backdrop := RoutePanel.new()
	backdrop.name = backdrop_name
	backdrop.backdrop_only = true
	get_tree().current_scene.add_child(backdrop)
	var previous := int(run_data.route_path.get(str(run_data.level_index - 1), -1))
	populate_route_map(backdrop, route_rows(), previous, true)
	return backdrop


func bounty_description(id: String, index: int, lane: int) -> String:
	var trial := int(run_data.event_contracts.get("plant_trial", {}).get("id", 0))
	var graft_reward := Bounties.offers_graft(run_data.run_seed, index, lane) or bounty_plant_pool(trial).is_empty()
	return Bounties.describe(id, index, graft_reward)


func choose_bounty(id: String) -> void:
	var backdrop := make_route_backdrop("BountyRouteBackdrop")
	var screen := open_panel("悬赏", bounty_description(id, run_data.level_index, run_data.route_lane), true)
	var actions := screen.row()
	screen.button(actions, "接受悬赏", func(): screen.submitted.emit(id))
	screen.button(actions, "直接开战", func(): screen.submitted.emit("skip"))
	run_data.route_bounty_choice = await screen.submitted
	close_panel()
	backdrop.hide()
	backdrop.queue_free()
	checkpoint()


func show_route_chest() -> void:
	var state := run_data.route_chest
	var previously_claimed: bool = state.get("claimed", false)
	if previously_claimed and state.get("grafts_claimed", false):
		return
	var backdrop := make_route_backdrop("ChestRouteBackdrop")
	if state.is_empty():
		var draw := RandomNumberGenerator.new()
		draw.seed = hash([run_data.run_seed, run_data.level_index, run_data.route_lane, "chest"])
		state["silver"] = draw.randi_range(1, 60)
		state["options"] = ModifierBoxes.draw_standard(run_data.relics, capacity(), draw, 3)
		checkpoint()

	var entries: Array[Dictionary] = []
	if not previously_claimed and not state.get("silver_claimed", false):
		entries.append(silver_reward_entry(int(state.silver), claim_chest_silver.bind(state)))
	var options: Array = state.options.filter(func(id): return Rules.RELICS.has(id))
	if not previously_claimed and not options.is_empty() and not state.get("relic_claimed", false):
		entries.append(reward_entry("modifier", "为你的植物获得一条词条", "%d 选 1" % options.size(),
			claim_chest_relic.bind(state, options)))
	if not state.get("grafts_claimed", false):
		var count := Characters.chest_graft_count(run_data.difficulty)
		entries.append(reward_entry("graft", "获得 %d 株随机嫁接苗" % count, "领取", claim_chest_grafts.bind(state, count)))
	await show_reward_list("chest", entries)
	state["claimed"] = true
	checkpoint()
	backdrop.hide()
	backdrop.queue_free()


func claim_chest_silver(state: Dictionary) -> void:
	add_silver(int(state.silver))
	state["silver_claimed"] = true
	checkpoint()


func claim_chest_relic(state: Dictionary, options: Array) -> void:
	var chosen := await choose_relic("宝箱词条", options, &"snow_pea_sparkles", "选择一条词条")
	var grants := apply_relic(chosen)
	state["relic_claimed"] = true
	checkpoint()
	await show_bonus_rewards(grants)


func claim_chest_grafts(state: Dictionary, count: int) -> void:
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([run_data.run_seed, run_data.level_index, run_data.route_lane, "chest-grafts"])
	var donors: Array[int] = []
	var reels: Array = []
	for index in count:
		var donor := draw_reward_graft(draw)
		donors.append(donor)
		reels.append(opening_reel_sequence(Grafts.COMMON_DONORS, donor, draw))
	var reel := OpeningBoxReel.new()
	panel = reel
	get_tree().current_scene.add_child(reel)
	reel.spin_chest_grafts(donors, reels)
	await reel.submitted
	run_data.graft_inventory.append_array(donors)
	state["grafts_claimed"] = true
	checkpoint()
	close_panel()


func advance_route() -> void:
	if run_data.level_index == LEVEL_COUNT - 1:
		finish_run()
		return
	run_data.level_index += 1
	run_data.route_lane = -1
	run_data.route_bounty_choice = ""
	run_data.route_service_started = false
	run_data.route_camp_upgraded = false
	run_data.camp_visit_upgrades = 0
	run_data.route_event.clear()
	run_data.route_shop_stock.clear()
	run_data.shop_refreshes = 0
	run_data.route_shop_free = false
	run_data.route_chest.clear()
	var next_act := Route.offset(run_data.level_index) == 0
	var grants: Array[Dictionary] = []
	if next_act:
		grants = event_flow.next_act_rewards()
	checkpoint()
	if next_act:
		await show_act_intro()
		if not grants.is_empty():
			var backdrop := make_route_backdrop("CultivationRouteBackdrop")
			await reveal_bonus_cards(grants)
			backdrop.hide()
			backdrop.queue_free()
	show_route()


func show_camp() -> bool:
	if run_data.route_camp_upgraded:
		run_data.camp_visit_upgrades = maxi(1, run_data.camp_visit_upgrades)
		run_data.route_camp_upgraded = false
		checkpoint()
	close_panel()
	var camp := CampPanel.new()
	panel = camp
	get_tree().current_scene.add_child(camp)
	var proceed: bool = await camp.submitted
	close_panel()
	return proceed


func camp_service_used() -> bool:
	return run_data.route_service_started or run_data.camp_visit_upgrades > 0


func camp_graft_options() -> Array:
	var options := removal_candidates().filter(func(id: int):
		return id in Grafts.LAB_DONORS and id not in run_data.hibernating_plants)
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([run_data.run_seed, run_data.level_index, run_data.route_lane, "camp-graft"])
	Route.shuffle_with(options, draw)
	return options.slice(0, 5)


func claim_camp_graft(plant: int) -> int:
	if camp_service_used() or plant not in camp_graft_options():
		return 0
	var count := convert_boss_graft(plant)
	if count > 0:
		run_data.route_service_started = true
		checkpoint()
	return count


func camp_can_upgrade(id: int) -> bool:
	return plant_can_upgrade(id) and plant_level(id) == 1


func buy_camp_upgrade(id: int) -> bool:
	if camp_service_used() or not camp_can_upgrade(id):
		return false
	run_data.plant_levels[id] = 2
	run_data.route_service_started = true
	checkpoint()
	return true


func claim_camp_healing() -> int:
	var amount := camp_healing_amount()
	if amount == 0 or camp_service_used() or run_data.health >= run_data.max_health:
		return 0
	var healed := change_health(amount)
	run_data.route_service_started = true
	checkpoint()
	return healed


func camp_healing_amount() -> int:
	return Characters.camp_healing(run_data.difficulty)


func has_curse(id: String) -> bool:
	return not experiment_mode and run_data != null and id in run_data.curses


func adjusted_health_loss(amount: int) -> int:
	return amount + int(amount > 0 and has_curse(Curses.EXTRA_LOSS))


func curse_speed_parts(plant: int) -> Dictionary:
	if run_data == null or experiment_mode:
		return {}
	return Curses.speed_parts(run_data.curses, plant, route_terrain(run_data.level_index) in [1, 3])


func change_health(amount: int) -> int:
	if amount < 0:
		amount = -adjusted_health_loss(-amount)
	return set_current_health(run_data.health + amount)


func set_current_health(value: int) -> int:
	var previous := run_data.health
	run_data.health = clampi(value, 0, run_data.max_health)
	if is_instance_valid(health_badge):
		health_badge.set_health(run_data.health, run_data.max_health)
	var lost := previous - run_data.health
	if lost > 0 and layer_count("graft_health_loss") > 0:
		run_data.graft_health_remainder += lost
		while run_data.graft_health_remainder >= 10:
			run_data.graft_health_remainder -= 10
			obtain_graft(draw_graft_donor())
	return -lost


func change_max_health(amount: int) -> void:
	run_data.max_health = maxi(1, run_data.max_health + amount)
	change_health(amount)


func battle_card_capacity() -> int:
	return maxi(1, capacity() - int(not experiment_mode and run_data.route_bounty_choice == "slot"
		and level_route_kind == "battle"))


func capacity() -> int:
	if experiment_mode:
		return mini(12, 10 + run_data.extra_slots)
	var character_slots := Characters.HUNTER_SLOTS if run_data.character_id == Characters.HUNTER else 0
	return mini(12, 6 + character_slots + run_data.extra_slots)

func layer_count(id: String) -> int:
	return int(run_data.relics.get(id, 0)) if run_data != null else 0

func event_relic(id: String) -> bool:
	return run_data != null and run_data.event_relics.has(id)


func event_contract(id: String) -> bool:
	return not experiment_mode and run_data != null and run_data.event_contracts.has(id)


func start_sun(level: int, cards: Array[Card] = []) -> int:
	var base := 500 if experiment_mode else Spawns.starting_sun(level_spawn_config, route_terrain(level))
	var bonus := 200 * layer_count("startup_capital") + run_data.next_level_sun + 600 * layer_count("full_repayment")
	bonus += SupportModifiers.starting_sun_bonus(cards)
	bonus += 100 if event_relic("event_sun_sample") else 0
	var contract_bonus := int(run_data.event_contracts.get("sun_bet", 0))
	var penalty := 0 if experiment_mode else Characters.starting_sun_penalty(run_data.difficulty)
	return maxi(0, base - 100 * layer_count("support_sun_trade") + bonus * (2 if layer_count("rapid_start") > 0 else 1) + contract_bonus + run_data.camp_sun_bonus - penalty)

func available_loadout_plants() -> Array[int]:
	if experiment_mode:
		return run_data.collection
	var terrain := route_terrain(run_data.level_index)
	var bet := event_contract("sun_bet")
	var available := run_data.collection.filter(func(id: int): return \
		Rules.compatible(id, run_data.level_index, terrain) \
		and not run_data.hibernating_plants.has(id) \
		and (not bet or "阳光" not in plant_tags(id)))
	for required: int in required_plants():
		if required not in available:
			available.append(required)
	return available

func required_plant() -> int:
	if experiment_mode:
		return 0
	match route_terrain(run_data.level_index):
		2, 3: return 17
		4: return 34
		_: return 0

func required_plants() -> Array[int]:
	var result: Array[int] = []
	var terrain_plant := required_plant()
	if terrain_plant != 0:
		result.append(terrain_plant)
	if event_contract("plant_trial"):
		var trial := int(run_data.event_contracts.plant_trial.id)
		if trial not in result:
			result.append(trial)
		var base: int = Global.character_registry.AllPrePlantPurple.get(trial, 0)
		if base != 0 and base not in result:
			result.append(base)
	var locked_base: int = Global.character_registry.AllPrePlantPurple.get(locked_curse_plant, 0)
	if locked_base != 0 and locked_base not in result:
		result.append(locked_base)
	return result


func choose_locked_curse_plant() -> int:
	if not has_curse(Curses.LOCKED_CARD):
		return 0
	var available := available_loadout_plants()
	var pool := available.filter(func(id: int):
		var base: int = Global.character_registry.AllPrePlantPurple.get(id, 0)
		return id in run_data.collection and (base == 0 or base in available))
	if pool.is_empty():
		return 0
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([run_data.run_seed, run_data.level_index, run_data.route_lane, Curses.LOCKED_CARD])
	return pool[draw.randi_range(0, pool.size() - 1)]


func suggested_loadout() -> Array[int]:
	var available := available_loadout_plants()
	var selected := run_data.loadout.filter(func(id): return id in available)
	var required := required_plants()
	selected.erase(locked_curse_plant)
	required.erase(locked_curse_plant)
	for plant: int in required:
		selected.erase(plant)
	var open_slots := battle_card_capacity() - required.size() - int(locked_curse_plant != 0)
	selected.resize(clampi(open_slots, 0, selected.size()))
	selected.append_array(required)
	if locked_curse_plant != 0:
		selected.push_front(locked_curse_plant)
	return selected

func confirm_loadout(plants: Array[Card]) -> bool:
	if plants.is_empty() or plants.size() > battle_card_capacity():
		return false
	if locked_curse_plant != 0 and plants[0].card_plant_type != locked_curse_plant:
		return false
	var loadout: Array[int] = []
	experiment_imitater = 0
	var available := available_loadout_plants()
	for card in plants:
		if card.card_plant_type not in available:
			return false
		if experiment_mode and card.is_imitater:
			experiment_imitater = card.card_plant_type
		else:
			loadout.append(card.card_plant_type)
	if not required_plants().all(func(id: int): return id in loadout):
		return false
	run_data.loadout.assign(loadout)
	final_battle_levels.clear()
	for id: int in loadout:
		final_battle_levels[id] = plant_level(id)
	battle_data.start_sun = start_sun(run_data.level_index, plants)
	Global.main_game.card_manager.card_slot_battle.sun_value = battle_data.start_sun
	checkpoint()
	return true


func restart_current_level() -> void:
	if not experiment_mode:
		var saved := load_checkpoint()
		if saved != null and saved.level_index == run_data.level_index:
			saved.played_msec = run_data.played_msec
			saved.route_ink = run_data.route_ink
			saved.route_ink_layout_version = run_data.route_ink_layout_version
			run_data = saved
	begin_level()


func begin_level() -> void:
	checkpoint()
	var level := run_data.level_index
	var area := route_terrain(level)
	var route_node := current_route_node()
	level_route_kind = route_node.get("kind", "battle")
	if level_route_kind == "mystery":
		level_route_kind = Route.reveal_mystery(run_data.run_seed, level, run_data.route_lane)
	level_elite_buff = Spawns.EliteBuff.NONE
	level_boss_buff = BossRules.Kind.NONE
	boss_blocked_mower_lane = -1
	if level_route_kind == "boss" and not experiment_mode:
		level_boss_buff = BossRules.roll(run_data.run_seed, level, run_data.route_lane)
		if level_boss_buff == BossRules.Kind.MOWER:
			boss_blocked_mower_lane = BossRules.mower_lane(run_data.run_seed, level, run_data.route_lane, area)
	if level_route_kind == "elite" and not experiment_mode:
		level_elite_buff = Spawns.elite_buff(run_data.run_seed, level, run_data.route_lane, run_data.difficulty > 0)
	locked_curse_plant = 0
	locked_curse_plant = choose_locked_curse_plant()
	curse_plantings.clear()
	level_spawn_config = {} if experiment_mode else Spawns.data_at(Spawns.load_all(), level)
	battle_data = Rules.level_data(level, area, Spawns.default_legacy(level, area) if not experiment_mode else level)
	if not experiment_mode:
		battle_data.expedition_spawn = level_spawn_config
		battle_data.expedition_kind = level_route_kind
		battle_data.expedition_area = area
		battle_data.max_wave = Spawns.wave_count(level_spawn_config)
		battle_data.zombie_multy = Spawns.amount(level_spawn_config, level, level_route_kind)
		battle_data.zombie_refresh_types.assign(Spawns.weights(level_spawn_config, level, area).keys())
		battle_data.is_have_tombston = Characters.flag_grave_spawns(run_data.difficulty) and bool(level_spawn_config.get("graves", true))
		battle_data.init_tombstone_num = 0
		battle_data.is_fog = battle_data.is_fog or has_curse(Curses.FOG)
		var bungee := int(Spawns.number(level_spawn_config, "bungee", -1, -1, 20))
		if bungee >= 0:
			battle_data.is_bungi = bungee > 0
			battle_data.range_num_bungi = Vector2i(bungee, bungee)
		else:
			battle_data.is_bungi = level_route_kind == "boss" and Route.act(level) >= 1
	battle_data.start_sun = start_sun(level)
	battle_data.max_choosed_card_num = battle_card_capacity()
	if experiment_mode:
		battle_data.monster_mode = ConstLevelData.E_MonsterMode.Null
		battle_data.look_show_zombie = false
		battle_data.is_zombie_can_home = false
		battle_data.init_tombstone_num = 2

	nut_heal_sun_remainder = 0
	sun_peacetime_speed_active = false
	planted_count = 0
	manual_plant_count = 0
	ash_modifiers.reset_level()
	shooter_plantings = 0
	fleeting_modifiers.reset_level()
	cabbage_upgrade_price = PultModifiers.CABBAGE_START_PRICE
	cabbage_bonus_throws = 0
	potion_belt = null
	character_skill = null
	loan_remaining = 0
	rapid_start_timer = null
	level_spent = 0
	level_kills = 0
	bounty_mowers_lost = 0
	battle_plantings.clear()
	bounty_shovel_removals = 0
	level_plants_eaten = 0
	blocked_lane = -1
	loan_plant_for_battle = int(run_data.event_contracts.get("plant_trial", {}).get("id", 0))
	if event_contract("lane_trial"):
		var lane_rng := RandomNumberGenerator.new()
		lane_rng.seed = hash([run_data.run_seed, level, "lane_trial"])
		blocked_lane = lane_rng.randi_range(0, 5 if area in [2, 3] else 4)
	level_plant_lost = false
	level_health_lost = false
	sun_shroom_growths = 0
	reward_open = false
	reward_waiting = false
	plant_reward_ids.clear()
	plant_drops = null
	ending = false
	level_started = 0
	rng.seed = hash([run_data.run_seed, level])
	seed(rng.seed)
	close_panel()
	TreePauseManager.end_tree_pause_clear_all_pause_factors()
	Global.time_scale = 1.0
	Engine.time_scale = 1.0
	Global.game_para = battle_data
	var target: String = Global.main_scene_registry.MainScenesMap[battle_data.game_sences]
	if get_tree().change_scene_to_file(target) != OK:
		push_error("无法载入肉鸽关卡：%s" % target)
		to_menu()

func card_selection_battle_rules() -> String:
	if not in_battle() or experiment_mode:
		return ""
	var rules := PackedStringArray()
	if level_route_kind == "elite":
		var effect: String = Spawns.ELITE_BUFF_LABELS.get(level_elite_buff, "")
		if level_elite_buff == Spawns.EliteBuff.GRAVES:
			effect += "（每 %d 秒）" % roundi(Characters.grave_interval(run_data.difficulty) / 1.5)
		if not effect.is_empty():
			rules.append(effect)
		rules.append("损失的小推车无法补充。")
	elif level_route_kind == "boss":
		rules.append(BossRules.describe(level_boss_buff, run_data.run_seed, run_data.level_index,
			run_data.route_lane, route_terrain(run_data.level_index)).trim_prefix("首领效果｜"))
	var bounty := run_data.route_bounty_choice
	if Bounties.ENTRIES.has(bounty):
		rules.append(bounty_description(bounty, run_data.level_index, run_data.route_lane))
	return "\n".join(rules)


func attach_expedition_badges(game: MainGameManager) -> void:
	if level_boss_buff == BossRules.Kind.LINE:
		BossRules.add_line(game)
	var menu_button: BaseButton = game.get_node("%MainGameMenuButton")
	potion_belt = PotionBelt.new()
	potion_belt.name = "ExpeditionPotions"
	game.add_child(potion_belt)
	potion_belt.attach(menu_button, game)
	if in_experiment():
		return
	if Bounties.ENTRIES.has(run_data.route_bounty_choice):
		var objective := preload("res://scripts/roguelike/battle_bounty_progress.gd").new()
		objective.game = game
		objective.bounty = run_data.route_bounty_choice
		game.canvas_layer_ui.add_child(objective)
	var counters := HBoxContainer.new()
	counters.name = "ExpeditionCounters"
	counters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counters.add_theme_constant_override("separation", 15)
	menu_button.add_child(counters)
	counters.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	counters.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	counters.offset_left = -10
	counters.offset_right = -10
	counters.offset_top = -12
	counters.offset_bottom = 12

	health_badge = preload("res://scripts/roguelike/battle_health_meter.gd").new()
	health_badge.name = "ExpeditionHealthBadge"
	var sun_label := game.card_manager.card_slot_battle.curr_sun_value
	sun_label.add_child(health_badge)
	health_badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	health_badge.offset_top = 4.0
	health_badge.offset_bottom = 30.0
	health_badge.z_index = 1
	health_badge.hide()
	health_badge.set_health(run_data.health, run_data.max_health)
	if run_data.character_id in [Characters.WATCHER, Characters.FROG]:
		character_skill = CharacterSkill.new()
		character_skill.name = "ExpeditionCharacterSkill"
		game.add_child(character_skill)
		character_skill.attach(menu_button, game, run_data.character_id)

	silver_badge = SilverBadge.new()
	silver_badge.name = "ExpeditionSilverBadge"
	silver_badge.use_frame = false
	counters.add_child(silver_badge)
	silver_badge.set_amount(run_data.silver)


func watcher_wrathed() -> bool:
	return is_instance_valid(character_skill) and character_skill.wrath


func can_plant_lane(lane: int) -> bool:
	return not in_battle() or lane != blocked_lane


func can_plant_cell(cell: PlantCell, plant_type := 0) -> bool:
	if not can_plant_lane(int(cell.row_col.x)):
		return false
	if not in_battle() or experiment_mode or level_route_kind != "battle" or run_data.route_bounty_choice != "backline":
		return true
	var last_column := int(cell.row_col.y) + int(plant_type == CharacterRegistry.PlantType.P048CobCannon)
	return last_column < Global.main_game.plant_cell_manager.row_col.y - 2


func deploy_starting_mowers(lanes: int) -> Array[bool]:
	var deployed: Array[bool] = []
	deployed.resize(lanes)
	deployed.fill(true)
	if not in_battle() or in_experiment():
		return deployed
	deployed.fill(not event_contract("escort"))
	if boss_blocked_mower_lane >= 0 and boss_blocked_mower_lane < lanes:
		deployed[boss_blocked_mower_lane] = false
	run_data.mounted_mowers.assign(deployed)
	return deployed


func reserve_replacement_mower(lane: int) -> bool:
	if event_contract("escort") or lane == boss_blocked_mower_lane or run_data.health <= 0 or run_data.mounted_mowers[lane]:
		return false
	run_data.mounted_mowers[lane] = true
	return true


func boss_sun_bonus_active() -> bool:
	return not experiment_mode and in_battle() and level_route_kind == "boss"


func produced_sun_value(plant: Plant000Base, amount: int) -> int:
	if boss_sun_bonus_active():
		match plant.plant_type:
			CharacterRegistry.PlantType.P002SunFlower, CharacterRegistry.PlantType.P042TwinSunFlower:
				return 50
			CharacterRegistry.PlantType.P010SunShroom:
				return amount + 25
	return amount

func can_afford_plant(balance: int, price: int) -> bool:
	return balance >= price or (in_battle() and price <= 0)


func modify_sun_gain(amount: int) -> int:
	if amount > 0 and rapid_start_timer != null and rapid_start_timer.time_left > 0.0:
		return amount * 2
	return amount

func register_planted(plant: Plant000Base, price: int, card: Card = null) -> void:
	var previous: int = plant.get_meta("roguelike_paid_sun", 0)
	plant.set_meta("roguelike_paid_sun", previous + maxi(0, price))
	var from_fleeting := card.is_fleeting if card != null else plant.is_from_fleeting_card
	if from_fleeting:
		fleeting_modifiers.on_fleeting_plant(plant, card)
	if plant.plant_type == 29 and layer_count("shooter_split") > 0:
		CombatModifiers.transform_split.call_deferred(plant)
	if plant is Plant030StarFruit and layer_count("shooter_starburst") > 0:
		plant.attack_component.launch_starburst()

func on_manual_planting(plant: int, cell: PlantCell, planted: Plant000Base = null) -> void:
	if has_battle_modifier("shooter_seed_four") and battle_actions_running():
		var tags := planted_tags(planted) if is_instance_valid(planted) and not planted is Plant999Imitater else plant_tags(plant)
		count_shooter_planting(tags, cell)
	battle_plantings[plant] = int(battle_plantings.get(plant, 0)) + 1
	if plant == CharacterRegistry.PlantType.P002SunFlower and has_battle_modifier("rainbow_sunflower_row"):
		drop_fleeting_card(plant, cell)
	if plant == CharacterRegistry.PlantType.P045WinterMelon and has_battle_modifier("pult_melon_pair"):
		fleeting_modifiers.drop_group(cell, 5)


func count_shooter_planting(tags: Array, cell: PlantCell) -> void:
	if "射手" not in tags:
		return
	shooter_plantings += 1
	if shooter_plantings < 4:
		return
	shooter_plantings = 0
	var index := run_data.level_index
	var terrain := route_terrain(index)
	var pool := fleeting_plant_pool().filter(func(id: int):
		return "射手" in plant_tags(id, false) and Rules.compatible(id, index, terrain))
	if not pool.is_empty():
		drop_fleeting_card(pool[rng.randi_range(0, pool.size() - 1)], cell)


func fleeting_plant_pool() -> Array:
	return plant_reward_pool().filter(func(plant): return not Global.character_registry.AllPrePlantPurple.has(plant))


func drop_random_fleeting_card(cell: PlantCell, allow_clear_delay := false, landing_offset := Vector2.ZERO) -> void:
	var pool := fleeting_plant_pool()
	if not pool.is_empty():
		drop_fleeting_card(pool[rng.randi_range(0, pool.size() - 1)], cell, allow_clear_delay, landing_offset)


func drop_fleeting_card(plant: int, cell: PlantCell, allow_clear_delay := false, landing_offset := Vector2.ZERO,
		allow_purple := false, potion_awake := false) -> Card:
	var during_clear_delay := allow_clear_delay and in_battle() and ending and not reward_open
	if (not battle_actions_running() and not during_clear_delay) or not is_instance_valid(cell) or not AllCards.all_plant_card_prefabs.has(plant):
		return null
	if not allow_purple and Global.character_registry.AllPrePlantPurple.has(plant):
		return null
	var game: MainGameManager = Global.main_game
	await get_tree().create_timer(FLEETING_DROP_DELAY, false).timeout
	if not is_instance_valid(game) or Global.main_game != game or not in_battle() or reward_open or not is_instance_valid(cell):
		return null
	return game.card_manager.spawn_fleeting_card(plant, cell, landing_offset, potion_awake)


func on_lawn_mower_started(lane: int, mower: LawnMover = null) -> void:
	if not battle_actions_running():
		return
	bounty_mowers_lost += 1
	if not in_experiment() and in_battle():
		run_data.mounted_mowers[lane] = false
		var loss := Characters.HEALTH_PER_MOWER * Characters.mower_loss_factor(run_data.difficulty)
		lose_battle_health(loss + (2 if has_curse(Curses.MOWER_LOSS) else 0))
		if ending:
			return
		var mowers: GIM_LawnMover = Global.main_game.game_item_manager.gim_lawn_mover
		if level_route_kind == "elite":
			mowers.mark_unavailable(lane)
		else:
			mowers.schedule_expedition_replacement(lane)
	if is_instance_valid(mower) and layer_count("first_mower_sun") > 0 and not run_data.first_mower_sun_claimed:
		run_data.first_mower_sun_claimed = true
		mower.awards_sun_on_kill = true
	if layer_count("fleeting_first_mower") == 0 or run_data.first_mower_drop_claimed:
		return
	var rows: Array = Global.main_game.plant_cell_manager.all_plant_cells
	var first_cell: PlantCell = rows[lane][0]
	var origin := first_cell.get_global_rect().get_center()
	var nearby: Array[PlantCell] = []
	for row in rows:
		nearby.append_array(row)
	nearby.sort_custom(func(a, b):
		return a.get_global_rect().get_center().distance_squared_to(origin) < b.get_global_rect().get_center().distance_squared_to(origin)
	)
	run_data.first_mower_drop_claimed = true
	for cell in nearby.slice(0, 10):
		drop_random_fleeting_card(cell)


func lose_battle_health(amount: int) -> void:
	if not battle_actions_running():
		return
	if change_health(-amount) < 0:
		level_health_lost = true
	if run_data.health == 0:
		ending = true
		reward_waiting = false
		var drop := Global.main_game.get_node_or_null("LevelRewardDrop") as Node
		if is_instance_valid(drop):
			drop.queue_free()
		Global.main_game.on_zombie_go_home.call_deferred(null)


func on_boss_plant_lost(plant: Plant000Base) -> void:
	if plant.has_meta(BossRules.REPLACING_PLANT) or plant is Plant012GraveBuster:
		return
	level_plant_lost = true
	if level_boss_buff == BossRules.Kind.PLANT_LOSS:
		lose_battle_health(1)


func on_mower_kill(mower: LawnMover, zombie: Zombie000Base) -> void:
	if battle_actions_running() and mower.awards_sun_on_kill:
		spawn_sun_drops([50, 50, 50], zombie.global_position, true)


func equip_zombie(zombie: Zombie000Base) -> void:
	if not in_battle() or not is_instance_valid(zombie):
		return
	if has_battle_modifier("z_slow") and not zombie.is_hypno:
		zombie.update_speed_factor(0.9, Character000Base.E_Influence_Speed_Factor.ExpeditionZombie)
	if not experiment_mode and zombie.attack_component is AttackComponentZombieNorm:
		zombie.attack_component.expedition_bite_speed_multiplier = Characters.zombie_bite_speed(run_data.difficulty)
		if level_boss_buff == BossRules.Kind.PLANT_LOSS:
			zombie.attack_component.expedition_bite_speed_multiplier *= 1.2
	if level_boss_buff == BossRules.Kind.RED_EYES and zombie.zombie_type == CharacterRegistry.ZombieType.Z001Norm:
		BossRules.apply_red_eyes(zombie)
	if level_elite_buff == Spawns.EliteBuff.MOVE and is_instance_valid(zombie.move_component):
		zombie.move_component.expedition_movement_multiplier = 1.15
	elif level_elite_buff == Spawns.EliteBuff.BITE and zombie.attack_component is AttackComponentZombieNorm:
		zombie.attack_component.expedition_bite_multiplier = 1.35


func on_plant_eaten(zombie: Zombie000Base) -> void:
	if not battle_actions_running() or zombie.is_hypno:
		return
	level_plants_eaten += 1
	on_plant_destroyed(zombie)


func on_plant_destroyed(zombie: Zombie000Base) -> void:
	if not battle_actions_running() or zombie.is_hypno:
		return
	var factor := Character000Base.E_Influence_Speed_Factor.ExpeditionPlantLost
	if layer_count("z_plant_slow") > 0 and not zombie.influence_speed_factors.has(factor):
		zombie.update_speed_factor(0.82, factor)
		zombie.body.body_light()


func on_plant_ability(plant: Plant000Base) -> void:
	if not battle_actions_running():
		return
	ash_modifiers.on_ability(plant)
	single_use_modifiers.on_ability(plant)
	if plant.is_from_fleeting_card:
		return
	var single_use := layer_count("fleeting_single_use") > 0
	var ash := layer_count("fleeting_ash") > 0
	if not single_use and not ash:
		return
	var tags := planted_tags(plant)
	if single_use and "一次性" in tags:
		drop_random_fleeting_card(plant.plant_cell)
	if ash and "灰烬" in tags:
		drop_random_fleeting_card(plant.plant_cell)


func on_spent(paid: int, cell: PlantCell = null) -> void:
	level_spent += paid
	if paid > 0 and layer_count("silver_spending") > 0:
		run_data.silver_spent += paid
		@warning_ignore("integer_division")
		var earned := run_data.silver_spent / Rules.SILVER_SPENDING_STEP
		if earned > 0:
			add_silver(earned)
			run_data.silver_spent %= Rules.SILVER_SPENDING_STEP
	fleeting_modifiers.on_spent(paid, cell)
	var stacks := layer_count("cashback")
	if stacks == 0: return
	run_data.cashback_remainder += paid
	while run_data.cashback_remainder >= 1000:
		run_data.cashback_remainder -= 1000
		EventBus.push_event("add_sun_value", [150 * stacks])

func on_shoveled(plant: Plant000Base) -> void:
	bounty_shovel_removals += 1
	if layer_count("shovel_cooldown") > 0:
		for card in Global.main_game.card_manager.card_slot_battle.curr_cards:
			if card.card_plant_type == plant.plant_type:
				card.reduce_remaining_cooldown(card._cool_timer)
	if layer_count("shovel_refund") == 0 or not plant.has_meta("roguelike_paid_sun"):
		return
	var paid := int(plant.get_meta("roguelike_paid_sun"))
	plant.remove_meta("roguelike_paid_sun")
	var amount := paid
	spawn_sun_drops(Rules.refund_sun_values(amount), plant.global_position, true)

func spawn_sun_drops(values: Array[int], position: Vector2, auto_collect: bool, already_credited := false) -> void:
	var suns: Node2D = Global.main_game.suns
	var origin := suns.to_local(position) + Vector2(0, -20)
	var spacing := minf(58.0, 200.0 / maxf(1.0, values.size() - 1))
	for index in values.size():
		var sun: Sun = SceneRegistry.SUN.instantiate()
		sun.init_sun(values[index], origin)
		suns.add_child(sun)
		var spread := (index - (values.size() - 1) * 0.5) * spacing
		sun.play_value_drop(Vector2(spread, 10), auto_collect, already_credited)

func purple_plant_hint(plant: int, selection := false, availability := true) -> String:
	var base := int(Global.character_registry.AllPrePlantPurple.get(plant, 0))
	if base == 0:
		return ""
	var hint := "种在%s上" % Rules.PLANTS[base]
	if plant == 44 and layer_count("shooter_cattail") > 0:
		hint = "种在睡莲或花盆上"
	if plant == CharacterRegistry.PlantType.P048CobCannon:
		hint = "种在同一行相邻的两株玉米投手上"
	if availability and run_data != null and not run_data.finished:
		hint += "\n底牌已拥有" if base in run_data.collection else "\n底牌未拥有"
		if selection and in_battle():
			var cards: Array[Card] = Global.main_game.card_manager.card_slot_battle.curr_cards
			hint += "／已携带" if cards.any(func(card: Card): return card.card_plant_type == base) else "／未携带"
	return hint + "\n紫卡不可嫁接"


func plant_level(plant: int) -> int:
	if plant in Rules.FIXED_LEVEL_PLANTS:
		return 1
	if event_contract("plant_trial") and plant == int(run_data.event_contracts.plant_trial.id):
		return 4
	return clampi(run_data.plant_levels.get(plant, 1), 1, Rules.MAX_PLANT_LEVEL) if run_data != null else 1

func plant_can_upgrade(plant: int) -> bool:
	return run_data != null and plant not in Rules.FIXED_LEVEL_PLANTS and plant in run_data.collection and plant_level(plant) < Rules.MAX_PLANT_LEVEL

func reward_plant_level(plant: int, specific := false) -> int:
	return plant_level(plant) + (1 if can_upgrade_from_reward(plant, specific) else 0)


func can_upgrade_from_reward(plant: int, specific: bool) -> bool:
	return plant_can_upgrade(plant) if specific else duplicate_reward_upgrades(plant)


func duplicate_reward_upgrades(plant: int) -> bool:
	return plant_can_upgrade(plant) and (experiment_mode or uncollected_plants().is_empty())

func can_receive_plant_reward(plant: int) -> bool:
	var base: int = Global.character_registry.AllPrePlantPurple.get(plant, 0)
	return base == 0 or (run_data != null and (base in run_data.collection or (plant == 44 and layer_count("shooter_cattail") > 0 and 34 in run_data.collection)))


func plant_reward_pool() -> Array:
	return Rules.PLANTS.keys().filter(func(id: int):
		return id not in Rules.PLANT_REWARD_EXCLUSIONS and can_receive_plant_reward(id))

func uncollected_plants() -> Array:
	return plant_reward_pool().filter(func(id: int): return id not in run_data.collection)


func roll_plants(count := 3) -> Array:
	var pool := uncollected_plants()
	if pool.is_empty():
		pool = plant_reward_pool().filter(plant_can_upgrade)
		if pool.is_empty():
			pool = plant_reward_pool()
	if count <= 0:
		return []
	if loan_plant_for_battle != 0 and pool.size() > 1:
		pool.erase(loan_plant_for_battle)
	var priority := pool.filter(func(id: int):
		var tags := plant_tags(id)
		return ("射手" in tags or "投手" in tags) and Rules.compatible(id, run_data.level_index, route_terrain(run_data.level_index)))
	if priority.is_empty():
		return draw_distinct(pool, count)
	var fighter: int = priority[rng.randi_range(0, priority.size() - 1)]
	pool.erase(fighter)
	var options := draw_distinct(pool, count - 1)
	options.insert(rng.randi_range(0, options.size()), fighter)
	return options


func dream_interests() -> Dictionary:
	var categories := ModifierBoxes.DREAM_CATEGORIES
	var counts := {}
	for plant: int in run_data.collection:
		for tag in plant_tags(plant):
			if categories.has(tag):
				var category: String = categories[tag]
				counts[category] = int(counts.get(category, 0)) + 1
	return counts


func dream_box_hint() -> String:
	return ModifierBoxes.dream_hint(run_data.relics, capacity(), dream_interests())


func victory_upgrade_pool(kind: String) -> Array:
	var eligible := run_data.collection.filter(plant_can_upgrade)
	return draw_distinct(eligible, 5) if kind == "elite" else eligible


func victory_silver_bonus(kind: String) -> int:
	match kind:
		"elite": return rng.randi_range(20, 30)
		"boss": return rng.randi_range(30, 50)
		_: return rng.randi_range(1, 10)


func victory_box_count(kind: String) -> int:
	return 4 if kind == "battle" and layer_count("four_boxes") > 0 else 3

func draw_shop_plants(level: int, count: int) -> Array:
	var pool := []
	var weights := PackedFloat32Array()
	var laboratory := in_experiment()
	for rarity in Rules.PLANT_RARITIES.size():
		for id in Rules.PLANT_RARITIES[rarity]:
			if laboratory:
				if id in run_data.collection and not plant_can_upgrade(id):
					continue
			else:
				if id in run_data.collection or not Rules.compatible(id, level, route_terrain(level)):
					continue
				var required: int = Global.character_registry.AllPrePlantPurple.get(id, 0)
				if required != 0 and required not in run_data.collection:
					continue
			pool.append(id)
			weights.append(Rules.WEIGHTS[rarity])
	return Rules.draw(pool, weights, rng, count)

func choose_relic(title: String, options: Array, claim_cue: StringName, hint := "") -> String:
	var modifiers: Array[Dictionary] = []
	for id in options:
		modifiers.append(Rules.RELICS[id])
	var screen := open_panel(title, hint, true)
	screen.reward_row(modifiers)
	var index: int = await screen.submitted
	SoundManager.play_ui_sfx(claim_cue)
	close_panel()
	return options[index]

func apply_relic(id: String) -> Array[Dictionary]:
	if not Rules.RELICS.has(id):
		return []
	var limit: int = Rules.RELICS[id].max_stack
	if limit > 0 and layer_count(id) >= limit:
		return []
	var grants: Array[Dictionary] = []
	match id:
		"sun": run_data.next_level_sun += 150
		"slot": run_data.extra_slots += 1
		"slot_two":
			run_data.extra_slots += mini(2, 12 - capacity())
			run_data.relics[id] = 1
		_:
			run_data.relics[id] = layer_count(id) + 1
			match id:
				"graft_two_distinct":
					for graft: int in draw_distinct(Grafts.LAB_DONORS.duplicate(), 2):
						obtain_graft(graft)
						grants.append({"kind": "graft", "id": graft})
				"graft_two_same":
					var graft := draw_graft_donor()
					for copy in 2:
						obtain_graft(graft)
						grants.append({"kind": "graft", "id": graft})
				"graft_choose_five", "graft_convert":
					grants.append({"kind": id})
				"sunflower_pair":
					grants.append(grant_bonus_plant(42, 1, true, true))
				"magnet_pair":
					grants.assign([grant_bonus_plant(32), grant_bonus_plant(46)])
				"shooter_cattail":
					grants.append(grant_bonus_plant(44))
				"shooter_gatling":
					grants.assign([grant_bonus_plant(8), grant_bonus_plant(41)])
				"shooter_support":
					grants.append(grant_bonus_plant(19))
				"shooter_split":
					grants.append(grant_bonus_plant(29))
				"shooter_star":
					grants.append(grant_bonus_plant(30))
				"ash_cob_pair":
					grants.assign([grant_bonus_plant(35), grant_bonus_plant(48)])
				"ash_cob_support":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P048CobCannon))
				"ash_cards":
					grants.assign(draw_bonus_plants(plant_reward_pool().filter(func(plant: int): return plant in AshModifiers.ASH_PLANTS or "灰烬" in plant_tags(plant)), 3))
				"ash_cherry_mine":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P003CherryBomb))
				"potato_kill_refresh":
					grants.append(grant_bonus_plant(5, 5))
				"potato_safe_arming":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P005PotatoMine))
				"squash_longest_cooldown", "squash_kill_refresh":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P018Squash))
				"single_use_cards":
					var pool := plant_reward_pool().filter(func(plant): return "一次性" in plant_tags(plant))
					grants.assign(draw_bonus_plants(pool, 3))
				"kelp_cooldown":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P020TangleKelp))
				"blover_butter":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P028Blover))
				"mushroom_puff_slow":
					grants.append(grant_bonus_plant(9, 2))
				"mushroom_puff_pierce":
					grants.append(grant_bonus_plant(9))
				"mushroom_sun_growth", "mushroom_sun_silver":
					grants.append(grant_bonus_plant(10))
				"mushroom_fume_push":
					grants.append(grant_bonus_plant(11))
				"mushroom_fume_day":
					grants.append(grant_bonus_plant(11, 2))
				"mushroom_scaredy_aura", "mushroom_scaredy_free":
					grants.append(grant_bonus_plant(14))
				"mushroom_doom_crater":
					grants.append(grant_bonus_plant(16))
				"utility_chomper_sun", "utility_chomper_reach":
					grants.append(grant_bonus_plant(7))
				"shooter_ice":
					grants.append(grant_bonus_plant(19))
				"silver_corn_kill":
					grants.append(grant_bonus_plant(35))
				"pult_cabbage_support":
					var pool := plant_reward_pool().filter(func(plant: int):
						return "投手" in plant_tags(plant) and plant not in run_data.collection)
					grants.assign(draw_bonus_plants(pool, 1))
				"mushroom_cards":
					var pool := plant_reward_pool().filter(func(plant): return "菇" in plant_tags(plant))
					grants.assign(draw_bonus_plants(pool, 3))
				"mushroom_sea_fast":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P025SeaShroom, 5))
				"mushroom_gloom_pair":
					grants.assign([grant_bonus_plant(11), grant_bonus_plant(43)])
				"mushroom_magnet_field":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P032MagnetShroom))
				"utility_spike_tire":
					grants.assign([grant_bonus_plant(22), grant_bonus_plant(47)])
				"utility_cards":
					var pool := plant_reward_pool().filter(func(plant): return "功能" in plant_tags(plant))
					grants.assign(draw_bonus_plants(pool, 3))
				"utility_torch_health":
					grants.append(grant_bonus_plant(23))
				"utility_plantern_field":
					grants.append(grant_bonus_plant(26))
				"utility_garlic_health":
					grants.append(grant_bonus_plant(37))
				"utility_umbrella_five":
					grants.append(grant_bonus_plant(38))
				"utility_marigold":
					grants.append(grant_bonus_plant(39, 2))
				"silver_graves":
					grants.append(grant_bonus_plant(12))
				"nut_cards":
					grants.assign(draw_bonus_plants(plant_reward_pool().filter(func(plant: int): return plant in CombatModifiers.NUTS or "坚果" in plant_tags(plant)), 2))
				"shooter_cards":
					grants.assign(draw_bonus_plants(plant_reward_pool().filter(func(plant: int): return plant in CombatModifiers.shooter_types() or "射手" in plant_tags(plant)), 3))
				"pult_melon_pair":
					grants.assign([grant_bonus_plant(40), grant_bonus_plant(45)])
				"shooter_as_pult":
					for tag in ["射手", "投手"]:
						var pool := plant_reward_pool().filter(func(plant: int): return tag in natural_plant_tags(plant))
						grants.append_array(draw_bonus_plants(pool, 1))
				"pult_cards", "fleeting_pult_hit":
					var pool := plant_reward_pool().filter(func(plant): return "投手" in plant_tags(plant))
					grants.assign(draw_bonus_plants(pool, 3 if id == "pult_cards" else 1))
				"pult_cabbage_disarm":
					grants.append(grant_bonus_plant(PultModifiers.PLANT.P033CabbagePult))
				"purple_six":
					for plant: int in Global.character_registry.AllPrePlantPurple:
						grants.append(grant_bonus_plant(plant, 1, true, true))
				"cheap_plants":
					var pool := plant_reward_pool().filter(func(plant):
						return int(Global.character_registry.get_plant_info(plant, CharacterRegistry.PlantInfoAttribute.SunCost)) <= 25)
					grants.assign(draw_bonus_plants(pool, 4))
				"plant_level_three", "plant_level_four":
					# These IDs also identify the same rewards in older saves.
					var level := 2 if id == "plant_level_three" else 3
					grants.assign(draw_bonus_plants(plant_reward_pool(), 1, level))
				"support_sun_pair", "support_sun_trade":
					var paired := id == "support_sun_pair"
					var sun := 50 if paired else 300
					for plant: int in draw_preferred_plants(plant_reward_pool(), 2 if paired else 1):
						var grant := grant_bonus_plant(plant, 1, false)
						run_data.support_sun_plants[plant] = int(run_data.support_sun_plants.get(plant, 0)) + sun
						grant.support_note = "［支援］+%d 阳光" % sun
						grants.append(grant)
				"choose_two", "choose_library", "silver_remove", "support_neighbor_discount":
					grants.append({"kind": "choice", "id": id})
				"silver_fifteen":
					earn_silver(Rules.SILVER_INSTANT_REWARD)
				"silver_double":
					add_silver(run_data.silver)
				"silver_shop":
					add_silver(Rules.SILVER_SHOP_INSTANT_REWARD)
				"rainbow_blue_torch":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P023TorchWood))
				"rainbow_seven_cards":
					var pool := Rules.PLANTS.keys().filter(func(plant: int): return plant not in Rules.PLANT_REWARD_EXCLUSIONS)
					for copy in 7:
						var plant: int = pool[rng.randi_range(0, pool.size() - 1)]
						grants.append(grant_bonus_plant(plant, 1, false, true))
				"rainbow_five_grafts":
					for copy in 5:
						var graft := draw_graft_donor()
						obtain_graft(graft)
						grants.append({"kind": "graft", "id": graft})
				"rainbow_free_shop":
					run_data.next_shop_free = true
					add_silver(-run_data.silver)
				"rainbow_three_modifiers":
					for reward in ModifierBoxes.draw_standard(run_data.relics, capacity(), rng, 3):
						grants.append({"kind": "modifier", "id": reward})
						var extra := add_experiment_relic(reward) if in_experiment() else apply_relic(reward)
						grants.append_array(extra)
				"cactus_stack":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P027Cactus, 2))
				"rainbow_butter":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P035CornPult))
				"cattail_sun_shot":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P044Cattail))
				"rainbow_pumpkin":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P031Pumpkin))
				"rainbow_umbrella":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P038UmbrellaLeaf))
					if in_battle():
						Global.main_game.plant_cell_manager.refresh_all_umbrella_cells()
				"rainbow_grave_buster":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P012GraveBuster, 5))
				"ash_break_graves":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P016DoomShroom))
				"rainbow_split_pea":
					grants.append(grant_bonus_plant(CharacterRegistry.PlantType.P029SplitPea, 5))
	return grants


func draw_preferred_plants(pool: Array, count: int) -> Array:
	pool = pool.filter(can_receive_plant_reward)
	var missing := pool.filter(func(id: int): return id not in run_data.collection)
	var result := draw_distinct(missing, count)
	if result.size() < count:
		var rest := pool.filter(func(id: int): return id not in result)
		result.append_array(draw_distinct(rest, count - result.size()))
	return result


func draw_bonus_plants(pool: Array, count: int, level := 1) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	pool = pool.filter(can_receive_plant_reward)
	if pool.is_empty():
		return result
	for index in count:
		var preferred := pool.filter(func(id: int): return id not in run_data.collection)
		var candidates := pool if preferred.is_empty() else preferred
		var plant: int = candidates[rng.randi_range(0, candidates.size() - 1)]
		result.append(grant_bonus_plant(plant, level, false))
	return result


func removal_candidates() -> Array:
	if run_data.collection.size() <= 1:
		return []
	var candidates := run_data.collection.filter(func(id): return id in Rules.PLANTS and id not in [17, 34])
	var battle_capable := candidates.filter(func(id): return id not in [36] and id not in Global.character_registry.AllPrePlantPurple)
	if battle_capable.size() <= 1:
		for id in battle_capable:
			candidates.erase(id)
	return candidates


func complete_extra_plant_choice(id: String) -> Array[Dictionary]:
	var pool := Rules.PLANTS.keys().filter(can_receive_plant_reward)
	var limit := 1
	var title := "从植物库选择一张"
	var designate_support := id == "support_neighbor_discount"
	var specific := id == "choose_library"
	if designate_support:
		pool = run_data.collection.filter(func(plant): return Rules.PLANTS.has(plant))
		title = "选择一张已有植物，赋予相邻降价支援"
	elif id == "choose_two":
		pool = draw_preferred_plants(plant_reward_pool(), 5)
		limit = mini(2, pool.size())
		title = "植物卡 %d 选 %d" % [pool.size(), limit]
	elif id == "silver_remove":
		pool = draw_distinct(removal_candidates(), 3)
		title = "移除一张植物卡，获得 70～110 枚银币"
	if pool.is_empty():
		return []
	var picker := PlantChoice.new()
	plant_choice_panel = picker
	picker.use_original_style = true
	picker.minimum_width = 560.0 if id == "silver_remove" else (660.0 if id == "choose_two" else 810.0)
	get_tree().current_scene.add_child(picker)
	picker.layer = 97
	picker.offer(title, pool, limit, id == "silver_remove", designate_support, false, false, specific)
	var selected: Array = await picker.submitted
	plant_choice_panel = null
	picker.hide()
	picker.queue_free()
	if designate_support:
		run_data.support_discount_plant = int(selected[0])
		if battle_actions_running():
			Global.main_game.card_manager.card_slot_battle.refresh_expedition_prices()
			CombatModifiers.refresh_plants()
		return []
	if id == "silver_remove":
		for plant: int in selected:
			release_plant_grafts(plant)
			run_data.collection.erase(plant)
			run_data.loadout.erase(plant)
			run_data.plant_levels.erase(plant)
		add_silver(rng.randi_range(70, 110))
		if in_experiment():
			Global.main_game.card_manager.card_slot_battle.remove_expedition_cards(selected)
		return []
	var result: Array[Dictionary] = []
	for plant in selected:
		result.append(grant_bonus_plant(plant, 1, specific))
	return result


func draw_distinct(pool: Array, count: int) -> Array:
	var result := []
	while result.size() < count and not pool.is_empty():
		result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return result


func grant_bonus_plant(plant: int, minimum_level := 1, specific := true, bypass_prerequisite := false) -> Dictionary:
	if not bypass_prerequisite and not can_receive_plant_reward(plant):
		plant = Global.character_registry.AllPrePlantPurple[plant]
	var was_owned := plant in run_data.collection
	var old_level := plant_level(plant)
	var before_sun := run_data.next_level_sun
	var gets_minimum := plant not in Rules.FIXED_LEVEL_PLANTS and (not was_owned or can_upgrade_from_reward(plant, specific))
	apply_plant_reward(plant, specific, bypass_prerequisite)
	if gets_minimum and plant_level(plant) < minimum_level:
		run_data.plant_levels[plant] = mini(minimum_level, Rules.MAX_PLANT_LEVEL)
	var level := plant_level(plant)
	var status := "新卡 · %d 级" % level if level > 1 else "新卡"
	if was_owned:
		status = "升至 %d 级" % level if level > old_level else "已拥有"
		if run_data.next_level_sun > before_sun and level == old_level:
			status = "下关加 150 阳光"
	var grant := {"kind": "plant", "id": plant, "level": level, "status": status}
	if was_owned and level > old_level:
		grant.previous_level = old_level
	return grant


func upgrade_plant_level(plant: int, target: int, status := "") -> Dictionary:
	var before := plant_level(plant)
	var level := clampi(target, 1, Rules.MAX_PLANT_LEVEL)
	if not plant_can_upgrade(plant) or level <= before:
		return {}
	run_data.plant_levels[plant] = level
	if status.is_empty():
		status = "升至 %d 级" % level
	return {"kind": "plant", "id": plant, "level": level, "previous_level": before, "status": status}


func make_plant_drops() -> PlantDrops:
	var drops := PlantDrops.new()
	get_tree().current_scene.add_child(drops)
	return drops

func prepare_level_plant_drops() -> void:
	if is_instance_valid(plant_drops) or level_route_kind != "battle" or event_relic("event_delivered"):
		return
	plant_drops = make_plant_drops()
	plant_reward_ids.assign(roll_plants())

func drop_screen_position(world_pos: Vector2) -> Vector2:
	if world_pos == Vector2.ZERO:
		return get_viewport().get_visible_rect().size * Vector2(0.55, 0.55)
	return get_viewport().get_canvas_transform() * world_pos

func apply_plant_reward(plant: int, specific := false, bypass_prerequisite := false) -> void:
	if not bypass_prerequisite and not can_receive_plant_reward(plant):
		return
	if plant not in run_data.collection:
		run_data.collection.append(plant)
	elif can_upgrade_from_reward(plant, specific):
		run_data.plant_levels[plant] = plant_level(plant) + 1
	elif experiment_mode or uncollected_plants().is_empty():
		run_data.next_level_sun += 150

func choose_victory_upgrade(pool: Array) -> void:
	pool = pool.filter(plant_can_upgrade)
	if pool.is_empty():
		return
	var picker := PlantChoice.new()
	plant_choice_panel = picker
	picker.use_original_style = true
	picker.minimum_width = 810.0
	get_tree().current_scene.add_child(picker)
	picker.layer = 97
	var title := "困难战斗　%d 选一强化" % pool.size() if level_route_kind == "elite" else "首领奖励　选择一株植物强化"
	picker.offer(title, pool, 1, false, false, false, true)
	var selected: Array = await picker.submitted
	if not selected.is_empty() and selected[0] in pool:
		var plant: int = selected[0]
		var gain := upgrade_plant_level(plant, plant_level(plant) + 1)
		if not gain.is_empty():
			picker.confirm.disabled = true
			for option: Button in picker.buttons.values():
				option.disabled = true
			var animation := PlantUpgradeAnimation.play(picker.buttons[plant], gain.previous_level, gain.level)
			if animation != null:
				await animation.finished
	picker.hide()
	picker.queue_free()
	plant_choice_panel = null


func on_clear(world_pos: Vector2) -> void:
	if ending or reward_waiting:
		return
	if is_instance_valid(potion_belt):
		potion_belt.finish_pending_pity_drop(world_pos)
	reward_waiting = true
	var game: MainGameManager = Global.main_game
	game.celebrate_victory()
	var elapsed := floori((Time.get_ticks_msec() - level_started) / 1000.0)
	var reward_drop := LevelRewardDrop.new()
	reward_drop.name = "LevelRewardDrop"
	game.add_child(reward_drop)
	reward_drop.opening.connect(begin_reward_settlement.bind(game))
	reward_drop.drop_from(drop_screen_position(world_pos))
	await get_tree().create_timer(1.0, true, false, true).timeout
	if ending or not in_battle() or not is_instance_valid(game) or Global.main_game != game:
		return
	reward_drop.enable_pickup()
	var origin: Vector2 = await reward_drop.opened
	reward_drop.queue_free()
	if not in_battle() or not is_instance_valid(game) or Global.main_game != game:
		return
	run_data.next_level_sun = 0
	run_data.camp_sun_bonus = 0
	if run_data.character_id == Characters.WARRIOR:
		change_health(Characters.WARRIOR_RECOVERY)
	if level_route_kind == "boss":
		change_health(roundi(run_data.max_health * 0.7))
	var bounty_won := Bounties.fulfilled(run_data.route_bounty_choice, self, game)
	var outcome := event_flow.finish_battle(game.card_manager.card_slot_battle.sun_value, false)
	var entries := victory_reward_entries(bounty_won, outcome, origin)
	await show_reward_list(level_route_kind, entries, bounty_won)
	if is_instance_valid(potion_belt):
		await potion_belt.finish_battle()
	if level_route_kind == "boss":
		await choose_curse(Characters.boss_curse_choices(run_data.difficulty), "首领战诅咒")
	reward_open = false
	run_data.stats.spent += level_spent
	run_data.stats.seconds += elapsed
	run_data.stats.kills += level_kills
	advance_route()


func choose_curse(count: int, title: String) -> void:
	if count <= 0:
		return
	var upgraded := run_data.collection.filter(func(id: int):
		return id not in Rules.FIXED_LEVEL_PLANTS and int(run_data.plant_levels.get(id, 1)) > 1)
	var choice_seed := hash([run_data.run_seed, run_data.level_index, title])
	var options := Curses.choices(run_data.curses, count, choice_seed, not upgraded.is_empty(), run_data.silver > 0)
	if options.is_empty():
		return
	var screen := open_panel("%s　%d 选 1" % [title, options.size()], "", true)
	var cards := screen.row()
	for id: String in options:
		var curse: Array = Curses.ENTRIES[id]
		var card := screen.relic_frame(cards, 215)
		var caption := screen.line(card, curse[0], 20, Color("#f2a5a1"))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		screen.add_modifier_description(card, curse[1], 16)
		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(spacer)
		screen.button(card, "选择", func(): screen.submitted.emit(id))
	var selected: String = await screen.submitted
	close_panel()
	run_data.curses.append(selected)
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([choice_seed, selected])
	match selected:
		Curses.DOWNGRADE:
			var plant: int = upgraded[draw.randi_range(0, upgraded.size() - 1)]
			run_data.plant_levels[plant] -= 1
			var name := "%s降至 %d 级" % [Rules.PLANTS[plant], run_data.plant_levels[plant]]
			await show_curse_result(name)
		Curses.SILVER_LOSS:
			var loss := roundi(run_data.silver * draw.randf_range(0.30, 0.70))
			add_silver(-loss)
			await show_curse_result("失去 %d 银币" % loss)


func show_curse_result(description: String) -> void:
	var screen := open_panel("诅咒生效", description, true)
	screen.button(screen.row(), "确认", func(): screen.submitted.emit(true))
	await screen.submitted
	close_panel()


func reward_entry(icon: String, title: String, detail: String, action: Callable) -> Dictionary:
	return {"icon": icon, "title": title, "detail": detail, "action": action}


func silver_reward_entry(amount: int, action: Callable) -> Dictionary:
	return reward_entry("silver", "获得 %d 银币" % amount, "领取", action)


func show_reward_list(kind: String, entries: Array[Dictionary], bounty := false) -> void:
	if entries.is_empty():
		return
	var screen := RewardList.new()
	get_tree().current_scene.add_child(screen)
	screen.display(kind, entries, bounty)
	while true:
		var chosen: int = await screen.submitted
		if chosen == RewardList.CONTINUE:
			break
		var action: Callable = entries[chosen].action
		screen.hide()
		await action.call()
		screen.show()
		screen.complete(chosen)
	screen.hide()
	screen.queue_free()


func victory_reward_entries(bounty_won: bool, outcome: Dictionary, origin: Vector2) -> Array[Dictionary]:
	var silver := victory_silver_bonus(level_route_kind) + int(outcome.get("silver", 0))
	var entries: Array[Dictionary] = [silver_reward_entry(silver, add_silver.bind(silver))]
	var count := victory_box_count(level_route_kind)
	entries.append(reward_entry("modifier", "为你的植物获得一条词条", "词条匣 %d 选 1" % count,
		claim_victory_box.bind(count, String(current_route_node().get("box", "")))))
	if level_route_kind in ["elite", "boss"]:
		var pool := victory_upgrade_pool(level_route_kind)
		if not pool.is_empty():
			entries.append(reward_entry("upgrade", "强化一株植物", "%d 选 1" % pool.size(), choose_victory_upgrade.bind(pool)))
	elif not event_relic("event_delivered"):
		prepare_level_plant_drops()
		if not plant_reward_ids.is_empty():
			entries.append(reward_entry("plant", "获得一株植物", "%d 选 1" % plant_reward_ids.size(), claim_victory_plant.bind(origin)))
		elif is_instance_valid(plant_drops):
			plant_drops.queue_free()
			plant_drops = null
	var trial_plant := int(outcome.get("trial_plant", 0))
	if bounty_won:
		if Bounties.offers_graft(run_data.run_seed, run_data.level_index, run_data.route_lane) or bounty_plant_pool(trial_plant).is_empty():
			entries.append(reward_entry("graft", "额外一株嫁接苗", "悬赏奖励", claim_bounty_graft))
		else:
			entries.append(reward_entry("plant", "额外一株植物", "悬赏奖励", claim_bounty_plant.bind(trial_plant)))
	if level_route_kind == "boss":
		if capacity() < 12:
			entries.append(reward_entry("slot", "出战卡槽 +1", "领取", grant_boss_slot))
		if run_data.collection.any(func(id: int): return id in Grafts.LAB_DONORS):
			entries.append(reward_entry("plant", "将一株植物转换成嫁接苗", "每级 1 株", choose_boss_graft))
	if trial_plant != 0 or int(outcome.get("bonus_box_choices", 0)) > 0 or not outcome.cards.is_empty() or not outcome.boxes.is_empty():
		entries.append(reward_entry("modifier", "领取路边事件结算", "查看", claim_battle_event_rewards.bind(outcome)))
	return entries


func claim_victory_plant(origin: Vector2) -> void:
	var missing := uncollected_plants()
	if not missing.is_empty() and plant_reward_ids.any(func(id: int): return id not in missing):
		plant_reward_ids.assign(roll_plants())
	var count := plant_reward_ids.size()
	plant_drops.offer_choices("植物%d选一" % count, &"loadingbar_flower", count)
	for i in count:
		plant_drops.drop_card(plant_reward_ids[i], origin, (float(i) - (count - 1) * 0.5) * 104.0)
	var plant: int = await plant_drops.plant_chosen
	var before := plant_level(plant)
	apply_plant_reward(plant)
	if plant_level(plant) > before:
		await plant_drops.animate_upgrade(plant, before, plant_level(plant))
	plant_drops.hide()
	plant_drops.queue_free()
	plant_drops = null


func claim_victory_box(count: int, forced: String) -> void:
	var boxes := ModifierBoxes.roll(run_data.relics, capacity(), rng, count, forced, dream_interests())
	if boxes.is_empty():
		return
	var drops := ModifierBoxDrops.new()
	drops.name = "ModifierBoxDrops"
	get_tree().current_scene.add_child(drops)
	drops.offer_choices(boxes)
	var chosen: Dictionary = await drops.box_chosen
	drops.hide()
	drops.queue_free()
	await claim_modifier_box(chosen)


func bounty_plant_pool(trial_plant: int) -> Array:
	var pool := uncollected_plants()
	if pool.is_empty():
		pool = plant_reward_pool().filter(plant_can_upgrade)
	pool.erase(trial_plant)
	return pool


func claim_bounty_graft() -> void:
	var donor := draw_reward_graft(rng)
	if obtain_graft(donor):
		await reveal_bonus_cards([{"kind": "graft", "id": donor}])


func claim_bounty_plant(trial_plant: int) -> void:
	var pool := bounty_plant_pool(trial_plant)
	if pool.is_empty():
		await claim_bounty_graft()
		return
	var entry := grant_bonus_plant(pool[rng.randi_range(0, pool.size() - 1)], 1, false)
	entry.status = "悬赏完成 · " + String(entry.status)
	await reveal_bonus_cards([entry])


func claim_battle_event_rewards(outcome: Dictionary) -> void:
	if outcome.has("trial_plant"):
		await resolve_plant_trial(outcome)
	for choice in int(outcome.get("bonus_box_choices", 0)):
		await claim_victory_box(3, "")
	if not outcome.cards.is_empty():
		var cards: Array[Dictionary] = []
		cards.assign(outcome.cards)
		await reveal_bonus_cards(cards)
	if not outcome.boxes.is_empty():
		await event_flow.open_boxes({"id": "07_victory", "boxes": outcome.boxes}, false)


func resolve_plant_trial(outcome: Dictionary) -> void:
	var id := int(outcome.trial_plant)
	if not outcome.has("plant_trial"):
		var notice := open_panel("试种合同结束", "%s仅种下 %d 次，已收回借用卡。" % [Rules.PLANTS[id], battle_plantings.get(id, 0)], true)
		notice.button(notice.row(), "继续", func(): notice.submitted.emit(null))
		await notice.submitted
	else:
		var amount := int(outcome.plant_trial.silver)
		var choice := open_panel("试种合同完成", "借用卡已归还。选择一种报酬。", true)
		var actions := choice.row()
		choice.button(actions, "留下 1 级" + Rules.PLANTS[id], func(): choice.submitted.emit(true))
		choice.button(actions, "获得 %d 银币" % amount, func(): choice.submitted.emit(false))
		if await choice.submitted:
			var grants: Array[Dictionary] = [grant_bonus_plant(id, 1, false)]
			await reveal_bonus_cards(grants)
		else:
			add_silver(amount)
	close_panel()


func begin_reward_settlement(game: MainGameManager) -> void:
	reward_waiting = false
	ending = true
	reward_open = true
	game.main_game_progress = MainGameManager.E_MainGameProgress.GAME_OVER
	if game.game_para.is_day_sun:
		game.day_suns_manager.pause_day_sun()
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Reward)
	for coin in get_tree().get_nodes_in_group("expedition_coin"):
		coin.collect_at_expedition_clear()
	settle_silver_rewards()
	var cattail := CharacterRegistry.PlantType.P044Cattail
	if layer_count("shooter_cattail") > 0 and plant_can_upgrade(cattail):
		run_data.cattail_battles += 1
		if run_data.cattail_battles >= 5:
			run_data.cattail_battles -= 5
			upgrade_plant_level(cattail, plant_level(cattail) + 1)


func choose_boss_graft(title := "首领奖励　将一张植物卡换成嫁接苗") -> void:
	var eligible := run_data.collection.filter(func(id: int): return id in Grafts.LAB_DONORS)
	var selected := await choose_graft_conversion(title, eligible, true)
	if selected != 0:
		convert_boss_graft(selected)


func choose_graft_conversion(title: String, eligible: Array, show_quantity := false) -> int:
	if eligible.is_empty():
		return 0
	var picker := PlantChoice.new()
	plant_choice_panel = picker
	picker.use_original_style = true
	get_tree().current_scene.add_child(picker)
	picker.layer = 97
	picker.offer(title, eligible, 1, false, true, true)
	var instructions := "选择一株植物查看嫁接效果。转换后移除原卡。"
	var preview := picker.line(picker.box, instructions, 16)
	preview.name = "GraftConversionPreview"
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview.custom_minimum_size.y = 48
	picker.box.move_child(preview, picker.box.get_child_count() - 2)
	picker.selection_changed.connect(func():
		if picker.selection.is_empty():
			preview.text = instructions
			return
		var donor: int = picker.selection[0]
		preview.text = Grafts.description(donor)
		if show_quantity:
			preview.text = "可获得 %d 株%s嫁接苗\n%s" % [plant_level(donor), Rules.PLANTS[donor], preview.text]
	)
	picker.confirm.text = "确认转换"
	var selection: Array = await picker.submitted
	plant_choice_panel = null
	picker.hide()
	picker.queue_free()
	return int(selection[0]) if not selection.is_empty() and selection[0] in eligible else 0


func convert_boss_graft(plant: int) -> int:
	if plant not in Grafts.LAB_DONORS or plant not in run_data.collection:
		return 0
	var count := plant_level(plant)
	release_plant_grafts(plant)
	run_data.collection.erase(plant)
	run_data.loadout.erase(plant)
	run_data.plant_levels.erase(plant)
	run_data.hibernating_plants.erase(plant)
	for copy in count:
		run_data.graft_inventory.append(plant)
	return count


func grant_boss_slot() -> void:
	if capacity() < 12:
		run_data.extra_slots += 1


func claim_modifier_box(selected: Dictionary, apply_live := false, opening := false) -> void:
	var title: String = ModifierBoxes.BOXES[selected.id].title
	if opening:
		title += "　·　词条%d选一" % selected.options.size()
	if selected.options.is_empty():
		return
	if selected.id == "rainbow" and not selected.get("provisional", false):
		await reveal_rainbow_reward(title, selected.options[0], apply_live)
	else:
		var picked := await choose_relic(title, selected.options, &"snow_pea_sparkles", selected.get("hint", ""))
		await show_bonus_rewards(add_experiment_relic(picked) if apply_live else apply_relic(picked))


func reveal_rainbow_reward(title: String, id: String, apply_live := false) -> void:
	SoundManager.play_ui_sfx(&"snow_pea_sparkles")
	var screen := open_panel(title, "", true)
	var modifier: Dictionary = Rules.RELICS[id]
	var frame := screen.modifier_display(screen.row(), modifier.rarity, modifier.description, 580, 17)
	screen.add_modifier_coverage(frame.get_child(0), modifier)
	var next := screen.button(screen.row(), "继续", func(): screen.submitted.emit(null))
	next.name = "RainbowContinue"
	await screen.submitted
	close_panel()

	var grants := add_experiment_relic(id) if apply_live else apply_relic(id)
	var modifiers := grants.filter(func(grant: Dictionary): return grant.kind == "modifier")
	if not modifiers.is_empty():
		await reveal_bonus_cards(modifiers)
		grants = grants.filter(func(grant: Dictionary): return grant.kind != "modifier")
	await show_bonus_rewards(grants)

func toggle_modifier_library() -> void:
	if reward_modal_open():
		return
	if is_instance_valid(modifier_library):
		SoundManager.play_ui_sfx(&"buttonclick")
		close_modifier_library()
		return
	if not battle_actions_running() or get_tree().paused:
		return
	SoundManager.play_ui_sfx(&"buttonclick")
	modifier_library = ModifierLibrary.new()
	modifier_library.name = "ModifierLibrary"
	modifier_library.close_requested.connect(close_modifier_library)
	Global.main_game.add_child(modifier_library)
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Experiment)


func close_modifier_library() -> void:
	if not is_instance_valid(modifier_library) or reward_modal_open():
		return
	modifier_library.hide()
	modifier_library.queue_free()
	modifier_library = null
	TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Experiment)


func reward_modal_open() -> bool:
	return is_instance_valid(plant_choice_panel) or is_instance_valid(bonus_panel) or is_instance_valid(graft_panel) or shop_box_open


func show_bonus_rewards(grants: Array[Dictionary]) -> void:
	var visible_grants: Array[Dictionary] = []
	var boxes: Array[String] = []
	for grant in grants:
		match grant.kind:
			"choice":
				visible_grants.append_array(await complete_extra_plant_choice(grant.id))
			"graft_choose_five":
				var options: Array[int] = []
				options.assign(draw_distinct(Grafts.LAB_DONORS.duplicate(), 5))
				var picker := GraftPanel.new()
				get_tree().current_scene.add_child(picker)
				picker.layer = 97
				picker.offer(options)
				var donor: int = await picker.submitted
				picker.queue_free()
				obtain_graft(donor)
			"graft_convert":
				await choose_boss_graft("选择一张植物卡换成嫁接苗")
			"box":
				boxes.append(grant.id)
			_:
				visible_grants.append(grant)
	if not visible_grants.is_empty():
		await reveal_bonus_cards(visible_grants)
	for id in boxes:
		await open_bonus_box(id)


func reveal_bonus_cards(visible_grants: Array[Dictionary]) -> void:
	var screen := BonusRewardPanel.new()
	screen.name = "BonusRewardPanel"
	screen.minimum_width = 520.0 if visible_grants.size() == 1 else 880.0
	screen.use_original_style = true
	get_tree().current_scene.add_child(screen)
	screen.layer = 96
	bonus_panel = screen
	screen.reveal(visible_grants)
	await screen.submitted
	screen.hide()
	screen.queue_free()
	bonus_panel = null


func open_bonus_box(id: String) -> void:
	var parent := panel
	if is_instance_valid(parent):
		parent.hide()
		panel = null
	var previous_lock := shop_box_open
	shop_box_open = true
	var reward := ModifierBoxDrops.new()
	get_tree().current_scene.add_child(reward)
	reward.layer = 96
	var contents := ModifierBoxes.contents(id, run_data.relics, capacity(), rng, dream_interests())
	reward.offer_choices([contents], "获得" + ModifierBoxes.BOXES[id].title)
	var selection: Dictionary = await reward.box_chosen
	reward.queue_free()
	await claim_modifier_box(selection, battle_actions_running())
	if is_instance_valid(parent):
		panel = parent
		parent.show()
	shop_box_open = previous_lock


func abandon_run() -> void:
	mark_run_finished()
	to_menu()


func mark_run_finished() -> void:
	clock_tick_at = -1
	ending = true
	clear_checkpoint()
	run_data.finished = true

func finish_run() -> void:
	var plants: Array[Dictionary] = []
	for id: int in run_data.loadout:
		plants.append({"id": id, "level": int(final_battle_levels.get(id, plant_level(id)))})
	VictoryHistory.save_win(checkpoint_path().get_base_dir(), run_data, plants)
	mark_run_finished()
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Reward)
	var screen := open_panel("远征完成", "走完三层 38 个路线节点", true)
	var counts: Array[int] = [0, 0, 0, 0]
	var modifier_lines := PackedStringArray()
	for id in run_data.relics:
		var modifier: Dictionary = Rules.RELICS[id]
		var rarity := RunPanel.modifier_rarity_index(modifier.rarity)
		var count := layer_count(id)
		counts[rarity] += count
		modifier_lines.append("%s ×%d：%s" % [RunPanel.MODIFIER_RARITY_NAMES[rarity], count, modifier.description])
	for id: String in run_data.event_relics:
		var event_data: Dictionary = Events.EVENT_RELICS[id]
		counts[RunPanel.modifier_rarity_index(event_data.rarity)] += 1
		modifier_lines.append("事件词条　" + event_data.description)
	var summary := screen.row()
	screen.line(summary, "暂无词条" if modifier_lines.is_empty() else "词条")
	for rarity in counts.size():
		if counts[rarity] > 0:
			screen.modifier_rarity_label(summary, rarity, 17, " ×%d" % counts[rarity])
	var collection := RichTextLabel.new()
	collection.custom_minimum_size.x = 755
	collection.fit_content = true
	collection.scroll_active = false
	collection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	collection.add_theme_font_override("normal_font", RunPanel.EXPEDITION_FONT)
	collection.add_theme_font_size_override("normal_font_size", 16)
	collection.add_theme_color_override("font_outline_color", Color("#201a17"))
	collection.add_theme_constant_override("outline_size", 3)
	screen.box.add_child(collection)
	collection.add_text("收集植物　")
	var names := PackedStringArray()
	for id in run_data.collection:
		var level := plant_level(id)
		var plant_name := Rules.plant_level_name(Rules.PLANTS[id], level)
		if not names.is_empty():
			collection.add_text("、")
		names.append(plant_name)
		collection.push_color(Rules.plant_level_color(level))
		collection.add_text(plant_name)
		collection.pop()
	var stats := "总耗时 %d 秒　｜　花费 %d 阳光　｜　击杀 %d" % [
		play_time_seconds(), run_data.stats.spent, run_data.stats.kills]
	screen.line(screen.box, stats, 16)
	var actions := screen.row()
	screen.button(actions, "复制构筑", func():
		var modifiers := "暂无词条" if modifier_lines.is_empty() else "词条\n" + "\n".join(modifier_lines)
		DisplayServer.clipboard_set("肉鸽远征 30/30\n%s\n%s\n植物：%s" % [stats, modifiers, "、".join(names)])
	)
	screen.button(actions, "从第 1 关重开", choose_expedition_character)
	screen.button(actions, "返回主菜单", to_menu)


func fail_expedition() -> void:
	mark_run_finished()
	SoundManager.play_other_SFX(&"losemusic")
	var screen := open_panel("远征结束", "生命值已降至 0。", true)
	screen.button(screen.row(), "返回主菜单", to_menu)


func to_menu() -> void:
	if clock_tick_at >= 0:
		save_view_progress()
	clock_tick_at = -1
	while expedition_browser_open():
		close_expedition_browser()
	close_graft_panel()
	close_panel()
	experiment_mode = false
	run_data = null
	battle_data = null
	Global.game_para = null
	TreePauseManager.end_tree_pause_clear_all_pause_factors()
	Global.time_scale = 1.0
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.StartMenu])


func show_relic_inventory(menu: Control) -> void:
	if not in_battle() or not get_tree().paused or is_instance_valid(relic_inventory):
		return
	relic_inventory = RunPanel.new()
	relic_inventory.use_original_style = true
	relic_inventory.minimum_width = 820.0
	relic_inventory_menu = menu
	relic_inventory_menu.hide()
	Global.main_game.add_child(relic_inventory)
	relic_inventory.heading("本局词条")
	var owned := run_data.relics.duplicate()
	if Characters.CHARACTERS.has(run_data.character_id):
		var character: Dictionary = Characters.CHARACTERS[run_data.character_id]
		var trait_label := relic_inventory.line(relic_inventory.box, character.name + "　" + character["trait"], 16)
		trait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if run_data.extra_slots > 0:
		owned["slot"] = run_data.extra_slots
	if run_data.next_level_sun > 0:
		owned["sun"] = run_data.next_level_sun
	for id in run_data.event_relics:
		owned[id] = 1
	if owned.is_empty():
		relic_inventory.line(relic_inventory.box, "本局暂未获得词条。")
	else:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		var scroll := relic_inventory.scroll_region(relic_inventory.box, 300.0)
		scroll.add_child(grid)
		for id in owned:
			if Events.EVENT_RELICS.has(id):
				var event_data: Dictionary = Events.EVENT_RELICS[id]
				relic_inventory.modifier_display(grid, event_data.rarity, event_data.description, 219, 15, "　事件")
				continue
			var data: Dictionary = Rules.RELICS[id]
			var suffix := ""
			var effect: String = data.description
			if data.max_stack > 0:
				suffix = " ×%d" % owned[id]
			elif id == "slot":
				effect = "已增加 %d 个出战卡槽。" % owned[id]
			elif id == "sun":
				effect = "本关开局已额外获得 %d 阳光。" % owned[id]
			relic_inventory.modifier_display(grid, data.rarity, effect, 219, 15, suffix)
	relic_inventory.button(relic_inventory.row(), "返回暂停菜单", close_relic_inventory)

func close_relic_inventory() -> void:
	if is_instance_valid(relic_inventory):
		relic_inventory.hide()
		relic_inventory.queue_free()
	relic_inventory = null
	if is_instance_valid(relic_inventory_menu):
		relic_inventory_menu.show()
	relic_inventory_menu = null

func settle_silver_rewards() -> void:
	var bonus := 0
	if layer_count("silver_interest") > 0:
		@warning_ignore("integer_division")
		bonus += run_data.silver / Rules.SILVER_INTEREST_STEP
	var safe_reward := floori(run_data.silver * 0.12) if layer_count("silver_mower_safe") > 0 and not level_health_lost else 0
	var double_silver := layer_count("silver_no_eaten") > 0 and not level_plant_lost
	earn_silver(bonus)
	add_silver(safe_reward)
	if double_silver:
		add_silver(run_data.silver)


func on_butter_hit(position: Vector2) -> void:
	if battle_actions_running() and layer_count("silver_corn_kill") > 0:
		drop_silver(position, rng.randi_range(1, 3))


func drop_silver(position: Vector2, count: int) -> void:
	for i in count:
		EventBus.push_event("create_coin", [[1.0, 0.0, 0.0], position, Vector2((i - (count - 1) * 0.5) * 35.0, 70.0)])


func earn_silver(amount: int) -> void:
	if amount <= 0:
		return
	# Keep fractional bonus credit between grants so 1-silver drops get the same 20%.
	var pending_credit := run_data.silver_bonus_remainder + amount
	@warning_ignore("integer_division")
	var extra := pending_credit / Rules.SILVER_BONUS_DIVISOR
	run_data.silver_bonus_remainder = pending_credit % Rules.SILVER_BONUS_DIVISOR
	add_silver(amount + extra)


func add_silver(amount: int) -> void:
	if amount == 0:
		return
	run_data.silver += amount
	if is_instance_valid(silver_badge):
		silver_badge.set_amount(run_data.silver, amount > 0)
	silver_changed.emit()

func silver_coin_target() -> Vector2:
	return silver_badge.target() if is_instance_valid(silver_badge) else Vector2(975, 75)

func shop_price(price: int, kind := "") -> int:
	if free_route_shop():
		return 0
	var base_price := Rules.SLOT_PRICE if kind == "slot" else price
	var factor := 0.7 if kind != "slot" and layer_count("shop_discount") > 0 else 1.0
	if not experiment_mode and run_data != null and kind in ["slot", "plant", "relic", "box", "potion", "graft"]:
		factor *= Characters.shop_price_factor(run_data.difficulty)
	return 2 * roundi(base_price * factor)


func can_pay_shop_price(price: int) -> bool:
	return in_experiment() or run_data.silver >= price


func free_route_shop() -> bool:
	return not experiment_mode and run_data != null and run_data.route_shop_free


func show_shop() -> void:
	var laboratory := in_experiment()
	if laboratory and panel is ExpeditionShop:
		return
	if (laboratory or not run_data.route_service_started) and layer_count("silver_shop") > 0:
		add_silver(Rules.SILVER_SHOP_VISIT_REWARD)
	if not laboratory:
		if not run_data.route_service_started:
			run_data.route_shop_free = run_data.next_shop_free
			run_data.next_shop_free = false
		seed_shop()
		run_data.route_service_started = true
	close_panel()
	var shop := ExpeditionShop.new()
	panel = shop
	get_tree().current_scene.add_child(shop)
	if laboratory:
		TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Experiment)
	if not laboratory and not run_data.route_shop_stock.is_empty():
		shop_stock = restore_shop_stock()
	else:
		shop_stock = build_shop_stock()
	save_shop_progress()
	shop.display_stock(shop_stock, func(): return run_data.silver,
		purchase_shop_offer, refresh_shop_stock, laboratory, free_route_shop())
	await shop.submitted
	shop_stock.clear()
	close_panel()
	if laboratory:
		TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Experiment)

func seed_shop() -> void:
	rng.seed = hash([run_data.run_seed, run_data.level_index, "shop", run_data.shop_refreshes])


func shop_refresh_price() -> int:
	return Rules.SHOP_REFRESH_PRICE << clampi(run_data.shop_refreshes, 0, 57)


func refresh_shop_stock() -> bool:
	var price := shop_refresh_price()
	if free_route_shop() or shop_stock.is_empty() or reward_modal_open() or not can_pay_shop_price(price):
		return false
	if not in_experiment():
		run_data.shop_refreshes += 1
		seed_shop()
	var new_stock := build_shop_stock(shop_stock[0])
	shop_stock.assign(new_stock)
	if not in_experiment():
		add_silver(-price)
	save_shop_progress()
	return true

func build_shop_stock(retained_slot: Dictionary = {}) -> Array:
	var stock := []
	if not retained_slot.is_empty():
		stock.append(retained_slot.duplicate())
	elif capacity() < 12:
		stock.append(make_offer("slot", "slot", "卡槽", "出战卡槽 +1", "本局永久多一个卡槽，最多 12 个。", 0, Rules.SLOT_PRICE))
	else:
		stock.append(empty_shop_offer("卡槽"))

	stock.append_array(build_route_shop_goods())
	assign_shop_promotion(stock)
	return stock


func assign_shop_promotion(stock: Array) -> void:
	var eligible: Array[Dictionary] = []
	for offer: Dictionary in stock:
		offer.erase("promotion")
		if not offer.sold and offer.kind != "empty":
			update_offer_price(offer)
			if offer.price > 0:
				eligible.append(offer)
	if not eligible.is_empty():
		var promoted := eligible[rng.randi_range(0, eligible.size() - 1)]
		promoted.promotion = true
		update_offer_price(promoted)


func update_offer_price(offer: Dictionary) -> void:
	var price := shop_price(offer.base_price, offer.kind)
	offer.price = roundi(price * 0.5) if offer.get("promotion", false) else price


func build_route_shop_goods() -> Array:
	var plants: Array = []
	var boxes: Array = []
	var modifiers: Array = []
	var preview_level := mini(run_data.level_index + 1, LEVEL_COUNT - 1)
	var pool_for_guarantee := plant_reward_pool().filter(func(id: int):
		var tags := natural_plant_tags(id)
		return ("灰烬" in tags or "一次性" in tags) and (id not in run_data.collection or plant_can_upgrade(id)))
	var fresh := pool_for_guarantee.filter(func(id: int): return id not in run_data.collection)
	var guaranteed := draw_distinct(fresh if not fresh.is_empty() else pool_for_guarantee, 1)
	var plant_ids := draw_shop_plants(preview_level, 4)
	if not guaranteed.is_empty():
		plant_ids.erase(guaranteed[0])
		plant_ids.push_front(guaranteed[0])
		plant_ids = plant_ids.slice(0, 4)
	if plant_ids.size() < 4:
		var pool := uncollected_plants() if not uncollected_plants().is_empty() else plant_reward_pool().filter(plant_can_upgrade)
		plant_ids.append_array(draw_distinct(pool.filter(func(id): return id not in plant_ids), 4 - plant_ids.size()))
	for id: int in plant_ids:
		var rarity := 0
		for tier in Rules.PLANT_RARITIES.size():
			if id in Rules.PLANT_RARITIES[tier]:
				rarity = tier
				break
		var offer := make_offer("plant", id, "植物", Rules.PLANTS[id], "", rarity, Rules.PLANT_PRICE)
		if id in run_data.collection:
			offer.preview_level = reward_plant_level(id, id in guaranteed)
		offer.guaranteed_plant = id in guaranteed
		plants.append(offer)
	var box_ids := ModifierBoxes.BOXES.keys()
	if ModifierBoxes.rainbow_choices(run_data.relics, capacity()).is_empty():
		box_ids.erase("rainbow")
	for id: String in draw_distinct(box_ids, 2):
		var info: Dictionary = ModifierBoxes.BOXES[id]
		var offer := make_offer("box", id, "词条匣", info.title, "", 0, shop_box_base_price(id))
		offer.tint = info.color.to_html()
		boxes.append(offer)
	var pool := ModifierBoxes.eligible_ids(Rules.RELICS.keys(), run_data.relics, capacity()).filter(func(id):
		var definition: Dictionary = Rules.RELICS[id]
		return definition.max_stack > 0 and definition.rarity < Rules.RAINBOW_RARITY \
			and id not in Rules.SILVER_REWARDS_NOT_SOLD and (id != "silver_remove" or not removal_candidates().is_empty()))
	for id in ModifierBoxes.draw_options(pool, 2, rng):
		var info: Dictionary = Rules.RELICS[id]
		modifiers.append(make_offer("relic", id, "词条", "", info.description, info.rarity, Rules.relic_shop_price(info.rarity)))
	while plants.size() < 4:
		plants.append(empty_shop_offer("植物"))
	while modifiers.size() < 2:
		modifiers.append(empty_shop_offer("词条"))
	while boxes.size() < 2:
		boxes.append(empty_shop_offer("词条匣"))
	var goods := plants + modifiers + boxes
	for id: String in draw_distinct(PotionBelt.BOOK.keys(), 3):
		var potion: Array = PotionBelt.BOOK[id]
		goods.append(make_offer("potion", id, "药水", potion[0], potion[1], 0, shop_potion_base_price(id)))
	var donors: Array[int] = []
	if in_experiment():
		donors.assign(draw_distinct(Grafts.LAB_DONORS.duplicate(), 2))
	else:
		for index in 2:
			donors.append(Grafts.draw_donor(rng, Grafts.DONORS, donors))
	for id: int in donors:
		goods.append(make_offer("graft", id, "嫁接苗", Grafts.title(id), Grafts.description(id), 0, Rules.SHOP_GRAFT_PRICE))
	return goods


func shop_box_base_price(id: String) -> int:
	return roll_shop_price("shop-box-price", id, Rules.SHOP_BOX_MIN_PRICE, Rules.SHOP_BOX_MAX_PRICE)


func shop_potion_base_price(id: String) -> int:
	return roll_shop_price("shop-potion-price", id, Rules.SHOP_POTION_MIN_PRICE, Rules.SHOP_POTION_MAX_PRICE)


func roll_shop_price(source: String, id: String, minimum: int, maximum: int) -> int:
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([source, run_data.run_seed, run_data.level_index, run_data.shop_refreshes, id])
	return roll.randi_range(minimum, maximum)


func restore_shop_stock() -> Array:
	var saved := run_data.route_shop_stock.duplicate(true)
	if saved.size() != 14 or saved.filter(func(item): return item.category == "植物").size() != 4:
		var updated := build_shop_stock()
		for item: Dictionary in updated:
			item.erase("promotion")
		for offer: Dictionary in saved:
			if not offer.sold:
				continue
			var index := updated.find_custom(func(candidate: Dictionary):
				return candidate.category == offer.category and not candidate.sold)
			if index >= 0:
				updated[index] = offer
		saved = updated
	for index in saved.size():
		var offer: Dictionary = saved[index]
		if offer.kind == "relic" and not Rules.RELICS.has(offer.id):
			saved[index] = empty_shop_offer("词条")
			continue
		if offer.sold:
			continue
		match offer.kind:
			"slot":
				offer.base_price = Rules.SLOT_PRICE
			"plant":
				if offer.id in run_data.collection and not can_upgrade_from_reward(offer.id, offer.get("guaranteed_plant", false)):
					saved[index] = empty_shop_offer("植物")
					continue
				offer.base_price = Rules.PLANT_PRICE
			"potion":
				offer.base_price = shop_potion_base_price(offer.id)
			"box":
				if not ModifierBoxes.BOXES.has(offer.id):
					saved[index] = empty_shop_offer("词条匣")
					continue
				offer.base_price = shop_box_base_price(offer.id)
				offer.tint = ModifierBoxes.BOXES[offer.id].color.to_html()
			"relic":
				if not Rules.RELICS.has(offer.id) or offer.id in Rules.SILVER_REWARDS_NOT_SOLD:
					saved[index] = empty_shop_offer("词条")
					continue
				var relic: Dictionary = Rules.RELICS[offer.id]
				if relic.rarity == Rules.RAINBOW_RARITY:
					saved[index] = empty_shop_offer("词条")
					continue
				offer.rarity = relic.rarity
				offer.description = relic.description
				offer.base_price = Rules.relic_shop_price(relic.rarity)
		update_offer_price(offer)
	if not saved.any(func(offer): return offer.get("promotion", false)):
		assign_shop_promotion(saved)
	return saved


func save_shop_progress() -> void:
	if not in_experiment() and not shop_box_open:
		run_data.route_shop_stock = shop_stock.duplicate(true)
		checkpoint()


func open_purchased_box(id: String) -> void:
	shop_box_open = true
	var shop := panel
	panel = null
	shop.hide()
	await claim_modifier_box(ModifierBoxes.contents(id, run_data.relics, capacity(), rng, dream_interests()), in_experiment())
	panel = shop
	shop.show()
	shop_box_open = false
	for offer in shop_stock:
		if not offer.sold:
			update_offer_price(offer)
	save_shop_progress()
	silver_changed.emit()


func empty_shop_offer(category: String) -> Dictionary:
	return make_offer("empty", "", category, "暂时缺货", "", 0, 0)

func make_offer(kind: String, id: Variant, category: String, title: String, description: String, rarity: int, price: int) -> Dictionary:
	return {"kind":kind, "id":id, "category":category, "title":title, "description":description, "rarity":rarity, "price":shop_price(price, kind), "base_price":price, "sold":false}

func purchase_shop_offer(offer: Dictionary) -> bool:
	if offer not in shop_stock or offer.sold or offer.kind == "empty" or reward_modal_open() or not can_pay_shop_price(offer.price):
		return false
	var laboratory := in_experiment()
	var grants: Array[Dictionary] = []
	match offer.kind:
		"slot":
			if capacity() >= 12: return false
			run_data.extra_slots += 1
		"plant":
			if offer.id in run_data.collection and not can_upgrade_from_reward(offer.id, offer.get("guaranteed_plant", false)):
				return false
			var grant := grant_bonus_plant(offer.id, 1, offer.get("guaranteed_plant", false))
			if laboratory or grant.has("previous_level"):
				grants.append(grant)
			if laboratory:
				var game: MainGameManager = Global.main_game
				SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
					var type: int = plant.imitater_plant_type if plant is Plant999Imitater else plant.plant_type
					if type == grant.id:
						plant.update_expedition_level(grant.level)
				)
				game.card_manager.card_slot_battle.refresh_expedition_prices()
		"box":
			pass
		"potion":
			if run_data.potions.size() >= PotionBelt.CAPACITY:
				return false
			run_data.potions.append(offer.id)
			if is_instance_valid(potion_belt) and in_experiment():
				potion_belt.refresh_belt()
		"graft":
			run_data.graft_inventory.append(int(offer.id))
		"relic":
			var max_stack: int = Rules.RELICS[offer.id].max_stack
			if max_stack > 0 and layer_count(offer.id) >= max_stack: return false
			if offer.id == "silver_remove" and removal_candidates().is_empty(): return false
		_:
			return false
	offer.sold = true
	if not laboratory:
		add_silver(-offer.price)
		if offer.kind == "plant":
			save_shop_progress()
	if offer.kind == "relic":
		grants = add_experiment_relic(offer.id) if laboratory else apply_relic(offer.id)
		if offer.id == "shop_discount":
			for item in shop_stock:
				if not item.sold:
					update_offer_price(item)
	if offer.kind == "box":
		open_purchased_box(offer.id)
	else:
		await_shop_grants(grants)
	return true


func await_shop_grants(grants: Array[Dictionary]) -> void:
	await show_bonus_rewards(grants)
	save_shop_progress()


func permanent_plant_speed(plant: int, level: int) -> float:
	var factor := 1.0 / Rules.plant_interval_multiplier(level)
	factor += SunPlantModifiers.behavior_speed(plant, true) - 1.0
	var is_shooter := plant in CombatModifiers.shooter_types() or "射手" in plant_tags(plant)
	for bonus: float in CombatModifiers.relic_speed_parts(plant, is_shooter).values():
		factor += bonus
	for bonus: float in curse_speed_parts(plant).values():
		factor += bonus
	if plant == CharacterRegistry.PlantType.P029SplitPea and layer_count("rainbow_split_pea") > 0:
		factor += 0.50
	return factor


func almanac_plant_speed(plant: int, level: int) -> float:
	var tags := plant_tags(plant)
	var speed := permanent_plant_speed(plant, effective_card_level(plant, level)) + graft_relic_speed(grafts_for(plant).size())
	if in_battle() and is_instance_valid(Global.main_game.card_manager.card_slot_battle):
		var cards: Array[Card] = Global.main_game.card_manager.card_slot_battle.curr_cards
		var slot := cards.find_custom(func(card: Card): return card.card_plant_type == plant and not card.is_imitater)
		var is_shooter := plant in CombatModifiers.shooter_types() or "射手" in tags
		var support := SupportModifiers.speed_factors(cards)
		for bonus: float in CombatModifiers.loadout_speed_parts(tags, slot, is_shooter, support, CombatModifiers.threepeater_support(cards)).values():
			speed += bonus
		speed += SunPlantModifiers.behavior_speed(plant, false, tags) - SunPlantModifiers.behavior_speed(plant, true, tags)
		speed += 0.05 * sun_shroom_growths if slot >= 0 else 0.0
		speed += 0.20 * active_craters()
		speed += MushroomModifiers.scaredy_speed(Global.main_game) - 1.0
		speed += fleeting_modifiers.speed_factor(plant) - 1.0
		speed += ash_modifiers.temporary_speed_bonus()
		if is_shooter and layer_count("shooter_count") > 0:
			var shooters := CombatModifiers.shooter_types()
			var count := [0]
			SunPlantModifiers.visit_plants(Global.main_game, func(live: Plant000Base):
				if live.plant_type in shooters or "射手" in planted_tags(live):
					count[0] += 1
			)
			speed += count[0] * 0.01
	return maxf(0.01, speed)


func graft_preview_stats(plant: int, level: int) -> Dictionary:
	var base: float = Global.character_registry.get_plant_info(plant, CharacterRegistry.PlantInfoAttribute.CoolTime)
	var ratio := plant_cooldown(plant, base, level, -1, false, true) / base if base > 0.0 else 1.0
	return {"speed": permanent_plant_speed(plant, level) + graft_relic_speed(grafts_for(plant).size()), "mine": Grafts.mine_cooldown(ratio)}


func graft_mine_cooldown(plant: Plant000Base) -> float:
	var base: float = Global.character_registry.get_plant_info(plant.plant_type, CharacterRegistry.PlantInfoAttribute.CoolTime)
	if base <= 0.0:
		return Grafts.mine_cooldown(1.0)
	var slot := CombatModifiers.plant_slot(plant)
	var pesticide: bool = slot >= 0 and Global.main_game.card_manager.card_slot_battle.curr_cards[slot].pesticide_treated
	var level := plant.expedition_level(plant_level(plant.plant_type))
	var cooldown := plant_cooldown(plant.plant_type, base, level, slot, pesticide, false, planted_tags(plant))
	return Grafts.mine_cooldown(cooldown / base)


func plant_cooldown(plant: int, base: float, level: int, slot_index := -1, pesticide := false,
		permanent_only := false, tags: Variant = null) -> float:
	if experiment_zero_plant_cooldown and in_experiment():
		return 0.0
	var families: Array = plant_tags(plant) if tags == null else tags
	var factor := SunPlantModifiers.cooldown_factor(plant, families) - 1.0
	var seconds := 0.0
	if has_curse(Curses.LONG_COOLDOWN):
		factor += 0.10
	if not permanent_only and in_battle() and has_curse(Curses.REPEATED_PLANTING):
		factor += 0.02 * curse_plantings.get(plant, 0)
	if pesticide:
		factor -= 0.20
	if plant == 35 and layer_count("rainbow_butter") > 0:
		factor += 1.0
	if (plant in CombatModifiers.NUTS or "坚果" in families) and layer_count("nut_healthy") > 0:
		factor += 1.0
	if slot_index == 0 and layer_count("first_cooldown") > 0:
		factor -= 0.20
	if plant == CharacterRegistry.PlantType.P016DoomShroom and layer_count("mushroom_doom_crater") > 0:
		factor -= 0.20
	if plant == CharacterRegistry.PlantType.P020TangleKelp and layer_count("kelp_cooldown") > 0:
		factor -= 0.50
	if plant == CharacterRegistry.PlantType.P015IceShroom and layer_count("ice_shroom_cooldown") > 0:
		seconds -= 15.0
	if not permanent_only and plant == CharacterRegistry.PlantType.P003CherryBomb and layer_count("ash_cherry_trade") > 0:
		seconds -= AshModifiers.CHERRY_COOLDOWN_STEP * ash_modifiers.cherry_uses
	return maxf(0.1 if base > 0.0 else 0.0, Rules.plant_level_cooldown(base, level) + base * factor + seconds)


func plant_price(base: int, printed_price: int, slot_index: int, plant: int, preview: Array[Card] = [], permanent_only := false, assumed_level := 0, include_grafts := true) -> int:
	var minimum := 25 if has_curse(Curses.PRICE_FLOOR) else 0
	var extra := 25 if run_data.difficulty >= 14 and plant == CharacterRegistry.PlantType.P012GraveBuster else 0
	if (plant == 31 and layer_count("rainbow_pumpkin") > 0) or (slot_index == 0 and layer_count("priority_investment") > 0):
		return maxi(minimum, extra)
	if not permanent_only and planted_count < 2 and layer_count("first_two_free") > 0:
		return maxi(minimum, extra)
	var level := plant_level(plant) if assumed_level <= 0 else assumed_level
	if not permanent_only:
		level = effective_card_level(plant, level, preview, include_grafts)
	var price := Rules.plant_level_price(printed_price, level)
	if plant == CharacterRegistry.PlantType.P027Cactus and layer_count("shooter_cactus_pierce") > 0:
		price += 50
	if not permanent_only:
		price -= sun_shroom_growths * 5
	if slot_index == 0 and layer_count("investment_target") > 0:
		price -= 25
	if layer_count("low_cost_operations") > 0 and base <= 75:
		price -= 25
	if (plant in CombatModifiers.NUTS or "坚果" in plant_tags(plant, include_grafts)) and layer_count("nut_discount") > 0:
		price -= 50
	for rule in [[23, "rainbow_blue_torch", -75]]:
		if plant == rule[0] and layer_count(rule[1]) > 0:
			price += rule[2]
	if not permanent_only and plant == CharacterRegistry.PlantType.P003CherryBomb and layer_count("ash_cherry_trade") > 0:
		price += AshModifiers.CHERRY_PRICE_STEP * ash_modifiers.cherry_uses
	price -= SupportModifiers.neighbor_discount(slot_index, preview)
	if include_grafts:
		price -= 50 * grafts_for(plant).count(9)
	return maxi(minimum, price - SingleUseModifiers.ICE_PRICE_STEP * run_data.ice_shroom_activations + extra)


func record_curse_planting(plant: int) -> void:
	if has_curse(Curses.REPEATED_PLANTING):
		curse_plantings[plant] = curse_plantings.get(plant, 0) + 1
		Global.main_game.card_manager.card_slot_battle.refresh_expedition_prices(true, plant)


func on_plant_purchased(price: int, battle: CardSlotBattle, planting_position: Vector2, cell: PlantCell = null) -> bool:
	var paid := maxi(0, price)
	on_spent(paid, cell)
	planted_count += 1
	if cell != null:
		manual_plant_count += 1
		if manual_plant_count % 5 == 0 and has_battle_modifier("fleeting_grave_five"):
			drop_fleeting_card(CharacterRegistry.PlantType.P012GraveBuster, cell)
	var balance_before: int = battle.sun_value
	if planted_count % 3 == 0 and layer_count("third_plant_sun") > 0:
		battle.add_sun(50)
	var reset_cooldown := layer_count("dangerous_contract") > 0 and planted_count % 6 == 0
	if reset_cooldown:
		battle.add_sun(paid * 2)

	var reward: int = battle.sun_value - balance_before
	if reward > 0:
		var drops := Rules.refund_sun_values(reward)
		var visible_drops := drops.slice(0, 5)
		for remainder in drops.slice(visible_drops.size()):
			visible_drops[-1] += remainder
		spawn_sun_drops(visible_drops, planting_position, true, true)
	return reset_cooldown or (cell != null and manual_plant_count <= 5 and layer_count("free_cooldowns") > 0)

func on_clicked_sky_sun() -> void:
	if layer_count("sky_cooldown") == 0:
		return
	for card in Global.main_game.card_manager.card_slot_battle.curr_cards:
		card.reduce_remaining_cooldown(1.0)

func add_experiment_relic(id: String) -> Array[Dictionary]:
	if not Rules.RELICS.has(id):
		return []
	var limit: int = Rules.RELICS[id].max_stack
	if limit > 0 and layer_count(id) >= limit:
		return []
	var grants := apply_relic(id)
	var game: MainGameManager = Global.main_game
	var battle := game.card_manager.card_slot_battle
	match id:
		"sun":
			battle.add_sun(150)
			run_data.next_level_sun -= 150
		"startup_capital":
			battle.add_sun(200)
		"balance_interest":
			start_balance_interest(game)
		"rapid_start":
			start_rapid_start_window()
		"full_repayment":
			battle.add_sun(600)
			start_repayment(game)
		"fast_sky":
			game.day_suns_manager.change_production_interval()
		"sun_health", "sun_health_growth", "sun_action_speed", "sunflower_pair", "magnet_pair":
			SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
				if id in ["sunflower_pair", "magnet_pair"]:
					plant.update_expedition_level(plant_level(plant.plant_type))
				SunPlantModifiers.equip(plant, true)
			)
		"rainbow_blue_torch", "rainbow_seven_cards", "rainbow_butter", "cattail_sun_shot", "rainbow_pumpkin", "rainbow_umbrella", "rainbow_split_pea", "cactus_stack":
			SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
				plant.update_expedition_level(plant_level(plant.plant_type))
				if id == "rainbow_blue_torch" and plant is Plant023TorchWood:
					plant.refresh_flame()
				if id == "rainbow_split_pea" and plant is Plant029SplitPea:
					plant.refresh_split_speed()
			)
		"sun_peacetime_heal":
			start_peacetime_speed(game)
		"fleeting_timed":
			fleeting_modifiers.start_timer(game)
		"fleeting_purchase":
			fleeting_modifiers.show_purchase(game)
		"graft_purchase":
			fleeting_modifiers.show_purchase(game, FleetingModifiers.PurchaseButton.Kind.GRAFT)
		"pult_cabbage_purchase":
			fleeting_modifiers.show_purchase(game, FleetingModifiers.PurchaseButton.Kind.CABBAGE)
	if id in ["mushroom_sun_growth", "mushroom_puff_slow", "mushroom_puff_pierce",
			"mushroom_fume_day", "mushroom_magnet_field", "mushroom_cards", "mushroom_sea_fast",
			"mushroom_gloom_pair", "mushroom_scaredy_free"]:
		SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
			plant.update_expedition_level(plant_level(plant.plant_type))
			MushroomModifiers.equip_plant(plant)
		)
	if id in ["utility_pot_first", "utility_chomper_reach", "utility_plantern_field"]:
		SunPlantModifiers.visit_plants(game, UtilityModifiers.equip_plant)
	if id in ["utility_spike_tire", "utility_torch_health", "utility_plantern_field", "utility_garlic_health",
			"utility_umbrella_five", "utility_marigold", "utility_cards", "shooter_cattail"]:
		SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
			plant.update_expedition_level(plant_level(plant.plant_type))
		)
	if id == "z_slow":
		for zombie in game.zombie_manager.all_zombies_1d:
			equip_zombie(zombie)
	if id == "potato_safe_arming":
		for zombie in game.zombie_manager.all_zombies_1d:
			if not zombie.is_death:
				zombie.attack_component.detect_component.need_judge = true
	if id in ["nut_pay_heal", "nut_regen", "nut_tall", "shooter_pea_timed"]:
		SunPlantModifiers.visit_plants(game, CombatModifiers.equip_plant)
	if id in ["pult_solo_level", "shooter_as_pult", "pult_as_shooter", "pult_cards", "pult_cabbage_disarm", "ash_cob_pair"]:
		PultModifiers.refresh_plant_levels()
	CombatModifiers.refresh_plants()
	battle.refresh_expedition_prices()
	return grants

func grave_growth_interval() -> float:
	var interval := Characters.grave_interval(run_data.difficulty)
	return interval / 1.5 if level_elite_buff == Spawns.EliteBuff.GRAVES else interval


func start_growth_graves(game: MainGameManager) -> void:
	if not in_battle() or in_experiment():
		return
	var graves: TombStoneManager = game.plant_cell_manager.tomb_stone_manager
	if has_curse(Curses.GRAVE_ROW):
		graves.grow_expedition_grave_row(hash([run_data.run_seed, run_data.level_index, run_data.route_lane, Curses.GRAVE_ROW]), true)
	if level_elite_buff == Spawns.EliteBuff.GRAVE_ROW:
		graves.grow_expedition_grave_row(hash([run_data.run_seed, run_data.level_index, run_data.route_lane, "elite-grave-row"]))
	if run_data.difficulty > 0:
		graves.grow_expedition_graves(Characters.initial_graves(run_data.difficulty), false)


func start_economy_timers(game: MainGameManager) -> void:
	if is_instance_valid(health_badge):
		health_badge.show()
	if has_curse(Curses.OPENING_LOSS):
		lose_battle_health(2)
		if ending:
			return
	if not in_experiment() and run_data.difficulty > 0:
		var interval := grave_growth_interval()
		var graves: TombStoneManager = game.plant_cell_manager.tomb_stone_manager
		add_battle_timer(game, interval, func():
			if battle_actions_running():
				graves.grow_expedition_graves(1), interval - graves.GRAVE_WARNING_SECONDS)
	fleeting_modifiers.start_level(game)
	if layer_count("graft_purchase") > 0:
		fleeting_modifiers.show_purchase(game, FleetingModifiers.PurchaseButton.Kind.GRAFT)
	if layer_count("pult_cabbage_purchase") > 0:
		fleeting_modifiers.show_purchase(game, FleetingModifiers.PurchaseButton.Kind.CABBAGE)
	if event_relic("event_fleeting"):
		add_battle_timer(game, 10.0, func():
			if battle_actions_running():
				drop_random_fleeting_card(fleeting_modifiers.supply_cell()))
	if layer_count("rapid_start") > 0:
		start_rapid_start_window()
	if layer_count("balance_interest") > 0:
		start_balance_interest(game)
	if layer_count("full_repayment") > 0:
		start_repayment(game)
	if layer_count("sun_peacetime_heal") > 0:
		start_peacetime_speed(game)

func start_peacetime_speed(game: MainGameManager) -> void:
	var refresh := update_peacetime_speed.bind(game)
	if not game.zombie_manager.signal_curr_zombie_num_change.is_connected(refresh):
		game.zombie_manager.signal_curr_zombie_num_change.connect(refresh)
	refresh.call(game.zombie_manager.curr_zombie_num)


func update_peacetime_speed(enemy_count: int, game: MainGameManager) -> void:
	if not battle_actions_running() or Global.main_game != game:
		return
	var active := enemy_count == 0
	if sun_peacetime_speed_active != active:
		sun_peacetime_speed_active = active
		SunPlantModifiers.refresh_peacetime_speed(game)


func start_rapid_start_window() -> void:
	rapid_start_timer = get_tree().create_timer(30.0, false)

func start_balance_interest(game: MainGameManager) -> void:
	add_battle_timer(game, 45.0, func():
		if game.main_game_progress == MainGameManager.E_MainGameProgress.MAIN_GAME:
			var battle := game.card_manager.card_slot_battle
			battle.add_sun(floori(maxi(0, battle.sun_value) * 0.2))
	)

func start_repayment(game: MainGameManager) -> void:
	loan_remaining = 600 * layer_count("full_repayment")
	var repayment := Timer.new()
	repayment.wait_time = 30.0
	game.add_child(repayment)
	repayment.timeout.connect(func():
		if game.main_game_progress != MainGameManager.E_MainGameProgress.MAIN_GAME:
			return
		var battle := game.card_manager.card_slot_battle
		var payment := mini(loan_remaining, 50)
		battle.sun_value -= payment
		loan_remaining -= payment
		if loan_remaining == 0:
			repayment.queue_free()
	)
	repayment.start()

func add_battle_timer(game: MainGameManager, interval: float, tick: Callable, first_delay := -1.0) -> void:
	var timer := Timer.new()
	timer.wait_time = interval
	game.add_child(timer)
	timer.timeout.connect(tick)
	if first_delay > 0.0:
		timer.start(first_delay)
		timer.wait_time = interval
	else:
		timer.start()
