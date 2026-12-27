extends RefCounted

const CherryBadge = preload("res://scripts/roguelike/cherry_speed_badge.gd")
const PLANT = CharacterRegistry.PlantType
const ASH_PLANTS := [PLANT.P003CherryBomb, PLANT.P016DoomShroom, PLANT.P021Jalapeno, PLANT.P048CobCannon]
const CHERRY_SPEED_TIME := 15.0
const CHERRY_COOLDOWN_STEP := 10.0
const CHERRY_PRICE_STEP := 50
const CORN_SHELL_CHANCE := 0.015

var cherry_uses := 0
var cherry_timer: Timer


func reset_level() -> void:
	cherry_uses = 0
	cherry_timer = null


func temporary_speed_bonus() -> float:
	return 0.20 if is_instance_valid(cherry_timer) and not cherry_timer.is_stopped() else 0.0


static func permanent_speed(plant: int) -> float:
	return 1.10 if plant == PLANT.P048CobCannon and RoguelikeRun.layer_count("ash_cob_pair") > 0 else 1.0


func butter_chance(base: float) -> float:
	if RoguelikeRun.has_battle_modifier("rainbow_butter"):
		return 1.0
	if RoguelikeRun.has_battle_modifier("ash_cob_support"):
		var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
		if battle.curr_cards.any(func(card: Card): return card.card_plant_type == PLANT.P048CobCannon):
			return minf(1.0, base + 0.25)
	return base


func on_ability(plant: Plant000Base) -> void:
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	match plant.plant_type:
		PLANT.P021Jalapeno:
			if RoguelikeRun.has_battle_modifier("ash_chili_cooldown"):
				for card in battle.curr_cards:
					if card.card_plant_type != PLANT.P021Jalapeno:
						card.reduce_and_flash_cooldown(card._cool_timer * 0.25)
			if not plant.is_from_fleeting_card and RoguelikeRun.has_battle_modifier("ash_chili_copy") and RoguelikeRun.rng.randf() < 0.5:
				RoguelikeRun.drop_fleeting_card(PLANT.P021Jalapeno, plant.plant_cell)
		PLANT.P003CherryBomb:
			if RoguelikeRun.has_battle_modifier("ash_cherry_mine"):
				leave_cherry_mine.call_deferred(plant.plant_cell, Global.main_game)
			if RoguelikeRun.has_battle_modifier("ash_cherry_trade"):
				cherry_uses += 1
				battle.refresh_expedition_prices(true, PLANT.P003CherryBomb)
				for card in battle.curr_cards:
					if card.card_plant_type == PLANT.P003CherryBomb:
						card.flash_cooldown_change()
			if RoguelikeRun.has_battle_modifier("ash_cherry_speed"):
				start_cherry_speed(battle)


func leave_cherry_mine(cell: PlantCell, game: MainGameManager) -> void:
	if not is_instance_valid(cell) or not is_instance_valid(game) or Global.main_game != game \
			or not RoguelikeRun.in_battle() or RoguelikeRun.reward_open:
		return
	const NORMAL := CharacterRegistry.PlacePlantInCell.Norm
	var previous: Plant000Base = cell.plant_in_cell[NORMAL]
	if is_instance_valid(previous):
		if previous.plant_type != PLANT.P003CherryBomb or not previous.is_death:
			return
		cell.plant_in_cell[NORMAL] = null
	var mine := cell.create_plant(PLANT.P005PotatoMine, false, false) as Plant005PotatoMine
	if is_instance_valid(mine):
		mine.arm_immediately()


func start_cherry_speed(battle: CardSlotBattle) -> void:
	if not is_instance_valid(cherry_timer):
		cherry_timer = Timer.new()
		cherry_timer.one_shot = true
		battle.add_child(cherry_timer)
		cherry_timer.timeout.connect(RoguelikeRun.CombatModifiers.refresh_plants)
		var badge := CherryBadge.new()
		badge.timer = cherry_timer
		var card_root: CardSlotRoot = Global.main_game.card_manager.card_slot_root
		card_root.add_child(badge)
		badge.global_position = Vector2(battle.global_position.x + 10.0, battle.get_global_rect().end.y + 5.0)
	cherry_timer.start(CHERRY_SPEED_TIME)
	RoguelikeRun.CombatModifiers.refresh_plants()


func on_impact(source: int, kills: Array[Vector2], from_fleeting: bool, is_cannon_shell: bool) -> void:
	if not RoguelikeRun.in_battle() or RoguelikeRun.reward_open:
		return
	if is_cannon_shell and RoguelikeRun.has_battle_modifier("ash_cob_sun"):
		produce_sun()
	if kills.is_empty() or (source not in ASH_PLANTS and "灰烬" not in RoguelikeRun.plant_tags(source, not from_fleeting)):
		return
	if RoguelikeRun.has_battle_modifier("ash_cooldown"):
		var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
		var fraction := minf(0.45, 0.015 * kills.size())
		for card in battle.curr_cards:
			if card.card_plant_type == source:
				card.reduce_and_flash_cooldown(card._cool_timer * fraction)
	if source == PLANT.P016DoomShroom and RoguelikeRun.has_battle_modifier("ash_doom_sun"):
		for position in kills:
			RoguelikeRun.spawn_sun_drops([25], position, false)
	if source == PLANT.P003CherryBomb and not from_fleeting and RoguelikeRun.has_battle_modifier("ash_cherry_fleeting"):
		drop_kill_cards(kills)


func produce_sun() -> void:
	var game: MainGameManager = Global.main_game
	RoguelikeRun.SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
		if not RoguelikeRun.SunPlantModifiers.is_sun(plant.plant_type, RoguelikeRun.planted_tags(plant)):
			return
		if plant is Plant046GoldMagnet:
			plant.produce_bonus_sun()
			return
		var producer := plant.get_node_or_null("CreateSunComponent") as CreateSunComponent
		if is_instance_valid(producer):
			producer._spawn_sun()
		elif 2 in plant.get_meta(RoguelikeRun.Grafts.SNAPSHOT, []):
			RoguelikeRun.spawn_sun_drops([25], plant.global_position, false)
	)


func drop_kill_cards(kills: Array[Vector2]) -> void:
	var cells: Array[PlantCell] = []
	var rows: Array = Global.main_game.plant_cell_manager.all_plant_cells
	for row in rows:
		cells.append_array(row)
	var available := cells.duplicate()
	for position in kills:
		if available.is_empty():
			available = cells.duplicate()
		var best := 0
		var distance := INF
		for i in available.size():
			var cell: PlantCell = available[i]
			var next_distance := cell.get_global_rect().get_center().distance_squared_to(position)
			if next_distance < distance:
				best = i
				distance = next_distance
		RoguelikeRun.drop_random_fleeting_card(available.pop_at(best), true)
