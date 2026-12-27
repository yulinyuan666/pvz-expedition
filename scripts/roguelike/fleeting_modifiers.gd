extends RefCounted

const GraftVisual = preload("res://scripts/roguelike/expedition_graft_visual.gd")
const PurchaseButton = preload("res://scripts/roguelike/fleeting_purchase_button.gd")
const SPEND_STEP := 400
const COPY_LIMIT := 3
const TIMER_INTERVAL := 25.0
const SPEED_FACTOR := 3.0
const PURCHASE_PRICE := 100
const LANDING_FAN := [
	Vector2(-0.47, -0.32), Vector2(0.47, -0.32),
	Vector2(-0.34, 0.33), Vector2(0.34, 0.33), Vector2(0.12, 0.02),
]

var boosted_types: Dictionary[int, bool] = {}
var reward_timer: Timer
var purchase_button: PurchaseButton
var graft_button: PurchaseButton
var cabbage_button: PurchaseButton
var opening_processed := false


func reset_level() -> void:
	boosted_types.clear()
	reward_timer = null
	purchase_button = null
	graft_button = null
	cabbage_button = null
	opening_processed = false


func start_level(game: MainGameManager) -> void:
	if RoguelikeRun.layer_count("fleeting_timed") > 0:
		start_timer(game)
	if RoguelikeRun.layer_count("fleeting_purchase") > 0:
		show_purchase(game)
	if not opening_processed:
		opening_processed = true
		var cell := supply_cell()
		if RoguelikeRun.run_data.character_id == RoguelikeRun.Characters.ROBOT and is_instance_valid(cell):
			var count := 2 + RoguelikeRun.Route.act(RoguelikeRun.run_data.level_index)
			for index in count:
				RoguelikeRun.drop_fleeting_card(CharacterRegistry.PlantType.P024TallNut, cell, false, LANDING_FAN[index])
		if RoguelikeRun.layer_count("fleeting_opening_silver") > 0 and RoguelikeRun.run_data.silver >= 10 \
				and is_instance_valid(cell):
			RoguelikeRun.add_silver(-10)
			drop_group(cell, 5)
		if RoguelikeRun.has_battle_modifier("fleeting_opening_walls") and is_instance_valid(cell):
			for index in 3:
				RoguelikeRun.drop_fleeting_card(CharacterRegistry.PlantType.P004WallNut, cell, false, LANDING_FAN[index])


func start_timer(game: MainGameManager) -> void:
	if is_instance_valid(reward_timer):
		return
	reward_timer = Timer.new()
	reward_timer.name = "FleetingRewardTimer"
	reward_timer.wait_time = TIMER_INTERVAL
	game.add_child(reward_timer)
	reward_timer.timeout.connect(func():
		if RoguelikeRun.battle_actions_running():
			RoguelikeRun.drop_random_fleeting_card(supply_cell()))
	reward_timer.start()


func show_purchase(game: MainGameManager, kind := PurchaseButton.Kind.FLEETING) -> void:
	var menu_button := game.get_node("%MainGameMenuButton") as Control
	var button_name: String = PurchaseButton.NAMES[kind]
	if menu_button.has_node(button_name):
		return
	var button := PurchaseButton.new()
	button.name = button_name
	button.shop = self
	button.battle = game.card_manager.card_slot_battle
	button.kind = kind
	match kind:
		PurchaseButton.Kind.GRAFT: graft_button = button
		PurchaseButton.Kind.FLEETING: purchase_button = button
		PurchaseButton.Kind.CABBAGE: cabbage_button = button
	menu_button.add_child(button)


func buy_graft(battle: CardSlotBattle, price: int) -> bool:
	if not RoguelikeRun.battle_actions_running() or battle.get_tree().paused or battle.sun_value < price:
		return false
	var graft := RoguelikeRun.draw_graft_donor()
	if not RoguelikeRun.obtain_graft(graft):
		return false
	battle.sun_value -= price
	RoguelikeRun.on_spent(price)
	graft_button.flash_purchase(graft)
	return true


func on_graft_drop(position: Vector2) -> void:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.has_battle_modifier("graft_zombie_drop") \
			or RoguelikeRun.rng.randf() >= 0.0035:
		return
	var donor := RoguelikeRun.draw_graft_donor()
	var parent: Node = RoguelikeRun.potion_belt if is_instance_valid(RoguelikeRun.potion_belt) else Global.main_game
	var drop := Button.new()
	drop.name = "DroppedGraft"
	drop.flat = true
	drop.icon = GraftVisual.texture_for(donor)
	drop.expand_icon = true
	drop.size = Vector2(46, 46)
	drop.tooltip_text = RoguelikeRun.Rules.PLANTS[donor] + "嫁接苗"
	drop.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(drop)
	drop.position = (RoguelikeRun.drop_screen_position(position) - drop.size * 0.5).clamp(
		Vector2(15, 137), drop.get_viewport_rect().size - drop.size - Vector2(14, 14))
	drop.pressed.connect(func():
		if RoguelikeRun.battle_actions_running() and RoguelikeRun.obtain_graft(donor):
			drop.disabled = true
			drop.queue_free()
			SoundManager.play_ui_sfx(&"ceramic"))


func buy_card(battle: CardSlotBattle) -> bool:
	if not RoguelikeRun.battle_actions_running() or battle.get_tree().paused or battle.sun_value < PURCHASE_PRICE:
		return false
	var cell := supply_cell()
	if not is_instance_valid(cell):
		return false
	battle.sun_value -= PURCHASE_PRICE
	RoguelikeRun.on_spent(PURCHASE_PRICE, cell)
	RoguelikeRun.drop_random_fleeting_card(cell)
	return true


func on_spent(paid: int, cell: PlantCell) -> void:
	if paid <= 0 or not RoguelikeRun.has_battle_modifier("fleeting_spend"):
		return
	RoguelikeRun.run_data.fleeting_spent_remainder += paid
	var drop_cell := cell if is_instance_valid(cell) else supply_cell()
	while RoguelikeRun.run_data.fleeting_spent_remainder >= SPEND_STEP:
		RoguelikeRun.run_data.fleeting_spent_remainder -= SPEND_STEP
		RoguelikeRun.drop_random_fleeting_card(drop_cell)


func on_fleeting_plant(plant: Plant000Base, card: Card) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	var data := RoguelikeRun.run_data
	if card != null and RoguelikeRun.layer_count("fleeting_copy") > 0 and data.fleeting_copies_used < COPY_LIMIT:
		data.fleeting_copies_used += 1
		RoguelikeRun.drop_fleeting_card(card.card_plant_type, plant.plant_cell, false, Vector2.ZERO,
			true, card.potion_awake)
	if RoguelikeRun.layer_count("fleeting_homonym_speed") > 0 and not boosted_types.has(plant.plant_type):
		boosted_types[plant.plant_type] = true
		RoguelikeRun.CombatModifiers.refresh_plants()
	if RoguelikeRun.layer_count("fleeting_plant_sun") > 0:
		var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
		var before: int = battle.sun_value
		battle.add_sun(RoguelikeRun.capacity() * 15)
		var drops := RoguelikeRun.Rules.refund_sun_values(battle.sun_value - before)
		RoguelikeRun.spawn_sun_drops(drops, plant.global_position, true, true)


func speed_factor(plant: int) -> float:
	return SPEED_FACTOR if boosted_types.has(plant) else 1.0


func on_zombie_death(position: Vector2) -> void:
	if RoguelikeRun.battle_actions_running() and RoguelikeRun.layer_count("fleeting_zombie_death") > 0 \
			and RoguelikeRun.rng.randf() < 0.04:
		drop_at_world(position)


func drop_at_world(position: Vector2) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	var closest: PlantCell
	var distance := INF
	for row in Global.main_game.plant_cell_manager.all_plant_cells:
		for cell: PlantCell in row:
			var candidate := cell.get_global_rect().get_center().distance_squared_to(position)
			if candidate < distance:
				closest = cell
				distance = candidate
	RoguelikeRun.drop_random_fleeting_card(closest)


func supply_cell() -> PlantCell:
	var rows: Array = Global.main_game.plant_cell_manager.all_plant_cells
	if rows.is_empty():
		return null
	@warning_ignore("integer_division")
	var row: Array = rows[rows.size() / 2]
	return row[mini(2, row.size() - 1)] if not row.is_empty() else null


func on_crush(plant: Plant000Base) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	if RoguelikeRun.has_curse(RoguelikeRun.Curses.CRUSH_GRAVE):
		var graves: TombStoneManager = Global.main_game.plant_cell_manager.tomb_stone_manager
		graves.grow_crush_grave.call_deferred(plant.plant_cell)
	if RoguelikeRun.has_battle_modifier("fleeting_crush_drop"):
		drop_group(plant.plant_cell, 3)


func drop_group(cell: PlantCell, count: int) -> void:
	if not is_instance_valid(cell):
		return
	var mirror := -1.0 if RoguelikeRun.rng.randf() < 0.5 else 1.0
	for index in count:
		var offset: Vector2 = LANDING_FAN[index % LANDING_FAN.size()]
		if index >= LANDING_FAN.size():
			offset = offset.rotated(1.1) * 1.8
		offset.x *= mirror
		RoguelikeRun.drop_random_fleeting_card(cell, false, offset)
