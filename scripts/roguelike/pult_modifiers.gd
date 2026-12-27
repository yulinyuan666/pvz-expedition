extends RefCounted

const CABBAGE_START_PRICE := 1000
const PLANT = CharacterRegistry.PlantType
const PULTS := [PLANT.P033CabbagePult, PLANT.P035CornPult, PLANT.P040MelonPult, PLANT.P045WinterMelon]


static func permanent_speed(plant: int) -> float:
	return 0.7 if plant == PLANT.P040MelonPult and RoguelikeRun.layer_count("pult_cherry") > 0 else 1.0


static func buy_cabbage_upgrade(battle: CardSlotBattle) -> bool:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.has_battle_modifier("pult_cabbage_purchase") or battle.get_tree().paused:
		return false
	var price: int = RoguelikeRun.cabbage_upgrade_price
	if battle.sun_value < price:
		return false
	battle.sun_value -= price
	RoguelikeRun.cabbage_bonus_throws += 1
	RoguelikeRun.cabbage_upgrade_price = ceili(price * 1.5)
	RoguelikeRun.on_spent(price)
	return true


static func cabbage_support_count() -> int:
	if not RoguelikeRun.has_battle_modifier("pult_cabbage_support"):
		return 0
	var cards: Array[Card] = Global.main_game.card_manager.card_slot_battle.curr_cards
	var count := 0
	for supporter in [PLANT.P035CornPult, PLANT.P040MelonPult]:
		if cards.any(func(card: Card): return card.card_plant_type == supporter):
			count += 1
	return count


static func effective_level(plant: int, base_level: int, preview: Array[Card] = []) -> int:
	if plant in RoguelikeRun.Rules.FIXED_LEVEL_PLANTS:
		return 1
	if not RoguelikeRun.has_battle_modifier("pult_solo_level") or "投手" not in RoguelikeRun.plant_tags(plant):
		return base_level
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	if not is_instance_valid(battle):
		return base_level
	var matching := false
	for card in (battle.curr_cards if preview.is_empty() else preview):
		var type: int = card.card_plant_type
		if type == plant:
			matching = true
		elif "投手" in RoguelikeRun.plant_tags(type):
			return base_level
	return mini(base_level + 3, RoguelikeRun.Rules.MAX_PLANT_LEVEL) if matching else base_level


static func refresh_plant_levels() -> void:
	if not RoguelikeRun.has_battle_modifier("pult_solo_level"):
		return
	RoguelikeRun.SunPlantModifiers.visit_plants(Global.main_game, func(plant: Plant000Base):
		plant.update_expedition_level(RoguelikeRun.plant_level(plant.plant_type))
	)


static func on_shot(plant: Plant000Base) -> void:
	if plant.plant_type == PLANT.P040MelonPult and RoguelikeRun.has_battle_modifier("pult_melon_grow") \
			and RoguelikeRun.rng.randf() < 0.05:
		RoguelikeRun.CombatModifiers.evolve.call_deferred(plant, PLANT.P045WinterMelon)


static func before_hit(source: int, zombie: Zombie000Base) -> void:
	if source == PLANT.P033CabbagePult and RoguelikeRun.has_battle_modifier("pult_cabbage_disarm") \
			and (zombie.hp_component.curr_hp_armor1 > 0 or zombie.hp_component.curr_hp_armor2 > 0) \
			and RoguelikeRun.rng.randf() < 0.18:
		zombie.hp_component.break_outer_armor()


static func after_hit(source: int, position: Vector2, damage: int, from_fleeting := false) -> void:
	if source <= 0 or damage <= 0 or not RoguelikeRun.in_battle() or RoguelikeRun.reward_open:
		return
	var sun_reward := RoguelikeRun.layer_count("pult_hit_sun") > 0
	var card_reward := not from_fleeting and RoguelikeRun.layer_count("fleeting_pult_hit") > 0
	if not (sun_reward or card_reward) or "投手" not in RoguelikeRun.plant_tags(source, not from_fleeting):
		return
	if sun_reward and RoguelikeRun.rng.randf() < 0.10:
		RoguelikeRun.spawn_sun_drops([15], position, false)
	if card_reward and RoguelikeRun.rng.randf() < 0.05:
		RoguelikeRun.fleeting_modifiers.drop_at_world(position)
