extends RefCounted

const PLANT = CharacterRegistry.PlantType


static func is_support(type: int, include_grafts := true) -> bool:
	var data := RoguelikeRun.run_data
	if data == null or type == PLANT.Null:
		return false
	if include_grafts and 36 in RoguelikeRun.grafts_for(type):
		return true
	if type == data.support_discount_plant or data.support_sun_plants.has(type):
		return true
	if RoguelikeRun.layer_count("support_all_speed") > 0:
		return true
	if RoguelikeRun.layer_count("support_shooter_speed") > 0 and "射手" in RoguelikeRun.plant_tags(type):
		return true
	match type:
		PLANT.P019ThreePeater:
			return RoguelikeRun.layer_count("shooter_support") > 0
		PLANT.P048CobCannon:
			return RoguelikeRun.layer_count("ash_cob_support") > 0
		PLANT.P035CornPult, PLANT.P040MelonPult:
			return RoguelikeRun.layer_count("pult_cabbage_support") > 0
		PLANT.P036CoffeeBean:
			return RoguelikeRun.layer_count("support_coffee") > 0
	return false


static func affects(source: int, target: int) -> bool:
	var tags := RoguelikeRun.plant_tags(target)
	if 36 in RoguelikeRun.grafts_for(source) and "菇" in tags:
		return true
	if RoguelikeRun.layer_count("support_all_speed") > 0:
		return true
	if RoguelikeRun.layer_count("support_shooter_speed") > 0 and "射手" in RoguelikeRun.plant_tags(source):
		return true
	if RoguelikeRun.layer_count("support_sun_speed") > 0 and "阳光" in tags:
		return true
	if RoguelikeRun.layer_count("support_nut_guard") > 0 and "坚果" in tags:
		return true
	match source:
		PLANT.P019ThreePeater: return RoguelikeRun.layer_count("shooter_support") > 0 and "射手" in tags
		PLANT.P048CobCannon: return RoguelikeRun.layer_count("ash_cob_support") > 0 and target == PLANT.P035CornPult
		PLANT.P035CornPult, PLANT.P040MelonPult: return RoguelikeRun.layer_count("pult_cabbage_support") > 0 and target == PLANT.P033CabbagePult
		PLANT.P036CoffeeBean: return RoguelikeRun.layer_count("support_coffee") > 0 and "菇" in tags
	return false


static func count_supports(cards: Array[Card]) -> int:
	var count := 0
	for card in cards:
		if is_support(card.card_plant_type, not card.is_fleeting):
			count += 1
	return count


static func speed_factors(cards: Array[Card]) -> Dictionary:
	var shooters := 0
	if RoguelikeRun.layer_count("support_shooter_speed") > 0:
		for card in cards:
			if "射手" in RoguelikeRun.plant_tags(card.card_plant_type, not card.is_fleeting):
				shooters += 1
	var everyone := cards.size() * 0.02 if RoguelikeRun.layer_count("support_all_speed") > 0 else 0.0
	var sun := count_supports(cards) * 0.10 if RoguelikeRun.layer_count("support_sun_speed") > 0 else 0.0
	var mushrooms := 0.25 if RoguelikeRun.layer_count("support_coffee") > 0 \
		and cards.any(func(card: Card): return card.card_plant_type == PLANT.P036CoffeeBean) else 0.0
	return {"shooter": shooters * 0.10, "everyone": everyone, "sun": sun, "mushrooms": mushrooms}


static func nut_damage_factor() -> float:
	if not RoguelikeRun.has_battle_modifier("support_nut_guard"):
		return 1.0
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	return maxf(0.0, 1.0 - count_supports(battle.curr_cards) * 0.10)


static func neighbor_discount(slot_index: int, preview: Array[Card] = []) -> int:
	if slot_index < 0 or not RoguelikeRun.has_battle_modifier("support_neighbor_discount"):
		return 0
	var type := RoguelikeRun.run_data.support_discount_plant
	if type == PLANT.Null:
		return 0
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	var cards := battle.curr_cards if preview.is_empty() else preview
	var discount := 0
	for neighbor in [slot_index - 1, slot_index + 1]:
		if neighbor >= 0 and neighbor < cards.size() and cards[neighbor].card_plant_type == type:
			discount += 25
	return discount


static func starting_sun_bonus(cards: Array[Card]) -> int:
	var grants := RoguelikeRun.run_data.support_sun_plants
	var total := 0
	for card in cards:
		total += int(grants.get(card.card_plant_type, 0))
	return total
