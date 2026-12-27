extends RefCounted

const Rules = preload("res://scripts/roguelike/roguelike_rules.gd")
const BOXES_PER_LEVEL := 3
const DEFAULT_CHOICES := 3
const DREAM_CATEGORIES := {"阳光": "sun", "功能": "utility", "射手": "shooter", "坚果": "wall",
	"灰烬": "explosive", "菇": "mushroom", "一次性": "single_use", "支援": "support", "投手": "pult"}

# Add IDs from RoguelikeRules.RELICS to a themed box's "ids" list.
# Unconfigured or exhausted themes use standard modifiers as provisional choices.
const BOXES := {
	"sun": {
		"title": "阳光词条匣", "color": Color("#ffdd73"),
		"ids": [
		"startup_capital", "cashback", "shovel_refund", "sky_sun_bonus", "balance_interest",
		"sky_cooldown", "fast_sky", "dangerous_contract", "full_repayment", "rapid_start",
		"first_two_free", "right_side_twins", "third_plant_sun", "sun_heals_nuts", "sun_health",
		"sun_bite_drop", "sun_action_speed", "sun_peacetime_heal", "sun_plant_cooldown", "sun_health_growth",
		"sunflower_pair", "magnet_pair", "fleeting_plant_sun", "support_sun_pair", "support_sun_trade",
	]},
	"silver": {"title": "银币词条匣", "color": Color("#ccd7e7"), "ids": [
		"fleeting_first_mower", "silver_interest", "silver_spending", "silver_mower_safe", "silver_fifteen",
		"silver_garg", "silver_no_eaten", "silver_graves", "silver_remove", "silver_double",
		"silver_shop", "silver_power", "silver_corn_kill",
	]},
	"zombie": {"title": "僵尸词条匣", "color": Color("#b9cf9a"), "ids": [
		"fleeting_zombie_death", "z_plant_slow", "z_damage", "z_isolated", "z_bite_pause",
		"z_crowded", "z_projectile", "z_slow", "z_no_imp", "z_chilled_damage",
		"z_spore",
	]},
	"utility": {
		"title": "功能词条匣", "color": Color("#f0b38c"),
		"ids": [
		"fleeting_grave_five", "shooter_cattail", "utility_pot_first", "utility_lily_guard", "utility_chomper_sun",
		"utility_chomper_reach", "utility_spike_tire", "utility_lily_health", "utility_cards", "utility_torch_health",
		"utility_plantern_field", "utility_coffee_speed", "utility_garlic_health", "utility_garlic_slow", "utility_umbrella_five",
		"utility_marigold",
	]},
	"general": {"title": "通用词条匣", "color": Color("#b5e69e")},
	"dream": {"title": "梦幻词条匣", "color": Color("#b4dcff"), "ids": []},
	"shooter": {"title": "射手词条匣", "color": Color("#bce184"), "ids": [
		"shooter_as_pult",
		"shooter_cattail", "cactus_stack", "shooter_cactus_pierce", "shooter_seed_four", "shooter_count", "shooter_speed",
		"shooter_left", "shooter_double_grow", "shooter_pea_grow", "shooter_pea_timed", "shooter_gatling",
		"shooter_ice", "shooter_support", "shooter_cards", "shooter_split", "shooter_star",
		"shooter_starburst", "shooter_star_cycle",
	]},
	"wall": {"title": "坚果词条匣", "color": Color("#e6bd88"), "ids": [
		"sun_heals_nuts", "nut_tall", "nut_cards", "nut_healthy", "nut_pay_heal",
		"nut_discount", "nut_ash", "nut_bite_cooldown", "nut_regen", "nut_armor",
		"nut_sparse", "nut_fleeting",
	]},
	"explosive": {"title": "灰烬词条匣", "color": Color("#f3ad8b"), "ids": [
		"fleeting_ash", "ash_break_graves", "ash_plant_on_grave", "ash_cooldown", "ash_no_crater",
		"ash_doom_sun", "ash_corn_shell", "ash_cob_pair", "ash_chili_copy", "ash_cards",
		"ash_chili_cooldown", "ash_cherry_trade", "ash_cherry_speed", "ash_cob_sun", "ash_cob_support",
		"ash_cherry_mine", "ash_cherry_fleeting", "nut_ash",
	]},
	"mushroom": {"title": "菇词条匣", "color": Color("#d2b7f2"), "ids": [
		"magnet_pair", "ash_break_graves", "ash_doom_sun", "fleeting_puff_entry", "hypno_enhanced",
		"hypno_cooldown_speed", "ice_shroom_cooldown", "ice_shroom_discount", "mushroom_puff_slow", "mushroom_sun_growth",
		"mushroom_puff_pierce", "mushroom_sun_silver", "mushroom_fume_push", "mushroom_fume_day", "mushroom_cards",
		"mushroom_scaredy_aura", "mushroom_sea_fast", "mushroom_scaredy_free", "mushroom_doom_crater", "mushroom_gloom_pair",
		"mushroom_magnet_field",
	]},
	"single_use": {"title": "一次性词条匣", "color": Color("#f4bbab"), "ids": [
		"ash_cherry_mine", "hypno_enhanced", "hypno_cooldown_speed", "ice_shroom_cooldown", "ice_shroom_discount",
		"potato_kill_refresh", "potato_safe_arming", "squash_kill_refresh", "squash_longest_cooldown", "single_use_cards",
		"kelp_cooldown", "blover_butter",
	]},
	"fleeting": {
		"title": "转瞬词条匣", "color": Color("#b7dcdb"),
		"ids": [
		"pult_melon_pair", "fleeting_copy", "fleeting_grave_drop", "fleeting_crush_drop", "fleeting_potion_drop", "fleeting_opening_walls",
		"fleeting_plant_sun", "fleeting_first_mower", "fleeting_single_use", "fleeting_spend", "fleeting_timed",
		"fleeting_opening_silver", "fleeting_homonym_speed", "fleeting_pult_hit", "fleeting_purchase", "fleeting_ash",
		"fleeting_puff_entry", "fleeting_zombie_death", "fleeting_grave_five", "shooter_seed_four",
	]},
	"support": {"title": "支援词条匣", "color": Color("#eed2a9"), "ids": [
		"support_sun_pair", "support_sun_trade", "ash_cob_support", "shooter_support", "support_neighbor_discount",
		"support_shooter_speed", "support_sun_speed", "support_nut_guard", "support_coffee", "support_all_speed",
		"pult_cabbage_support",
	]},
	"pult": {"title": "投手词条匣", "color": Color("#f2d78e"), "ids": [
		"pult_melon_pair",
		"silver_corn_kill", "ash_cob_pair", "pult_cabbage_support", "pult_cabbage_purchase", "pult_cherry", "pult_cards",
		"pult_cabbage_butter", "pult_hit_sun", "pult_melon_grow", "pult_as_shooter", "pult_solo_level",
		"pult_cabbage_disarm",
	]},
	"special": {"title": "特殊词条匣", "color": Color("#d2b7f2"), "ids": [
		"slot", "low_cost_operations", "investment_target", "first_mower_sun", "cheap_plants",
		"free_cooldowns", "shovel_cooldown", "slot_two", "four_boxes", "shop_discount",
		"choose_two", "choose_library", "purple_six", "plant_level_three", "plant_level_four",
		"first_cooldown", "first_speed", "first_health", "first_attack",
	]},
	"graft": {"title": "嫁接词条匣", "color": Color("#a9cf80"), "ids": [
		"graft_two_distinct",
		"graft_choose_five",
		"graft_purchase",
		"graft_two_same",
		"graft_speed",
		"graft_health_loss",
		"graft_zombie_drop",
		"graft_capacity",
		"graft_three_speed",
		"graft_three_level",
		"graft_convert",
	]},
	"rainbow": {"title": "彩虹词条匣", "color": Color("#e6b4ff"), "ids": []},
}


static func roll(stacks: Dictionary, capacity: int, rng: RandomNumberGenerator, box_count := BOXES_PER_LEVEL,
		forced := "", interests: Dictionary = {}) -> Array[Dictionary]:
	var types := BOXES.keys()
	if rainbow_choices(stacks, capacity).is_empty():
		types.erase("rainbow")
	var result: Array[Dictionary] = []
	if forced in BOXES:
		types.erase(forced)
		result.append(contents(forced, stacks, capacity, rng, interests))
	while result.size() < box_count and not types.is_empty():
		var id: String = types.pop_at(rng.randi_range(0, types.size() - 1))
		result.append(contents(id, stacks, capacity, rng, interests))
	return result


static func rainbow_choices(stacks: Dictionary, capacity: int) -> Array:
	return eligible_ids(Rules.RELICS.keys().filter(
		func(id): return Rules.RELICS[id].rarity == Rules.RAINBOW_RARITY), stacks, capacity)


static func contents(id: String, stacks: Dictionary, capacity: int, rng: RandomNumberGenerator,
		interests: Dictionary = {}) -> Dictionary:
	if id == "dream":
		return {"id": id, "options": dream_options(stacks, capacity, rng, interests),
			"hint": dream_hint(stacks, capacity, interests), "provisional": false}
	var ids := category_ids(id)
	var pool := rainbow_choices(stacks, capacity) if id == "rainbow" else eligible_ids(ids, stacks, capacity)
	var provisional := pool.is_empty()
	var count := 1 if id == "rainbow" and not provisional else (4 if id == "general" else DEFAULT_CHOICES)
	var options := draw_standard(stacks, capacity, rng, count) if provisional else draw_options(pool, count, rng)
	return {"id": id, "options": options, "provisional": provisional}


static func opening_contents(id: String, stacks: Dictionary, capacity: int, rng: RandomNumberGenerator,
		interests: Dictionary = {}) -> Dictionary:
	var box := contents(id, stacks, capacity, rng, interests)
	if box.options.size() < DEFAULT_CHOICES:
		var eligible := draw_standard(stacks, capacity, rng, DEFAULT_CHOICES)
		for modifier in eligible:
			if box.options.size() == DEFAULT_CHOICES:
				break
			if modifier not in box.options:
				box.options.append(modifier)
	return box


static func category_ids(id: String) -> Array:
	if id in ["general", "dream"]:
		return Rules.RELICS.keys()
	if id == "rainbow":
		return Rules.RELICS.keys().filter(func(key): return Rules.RELICS[key].rarity == Rules.RAINBOW_RARITY)
	return BOXES[id].ids.duplicate()


static func dream_options(stacks: Dictionary, capacity: int, rng: RandomNumberGenerator, interests: Dictionary) -> Array:
	var pool := dream_pool(stacks, capacity)
	var weights := PackedFloat32Array()
	for id in pool:
		var interest := 0
		for category: String in interests:
			if id in BOXES[category].ids:
				interest = maxi(interest, interests[category])
		weights.append(Rules.WEIGHTS[Rules.RELICS[id].rarity] * (1.0 + 2.0 * interest))
	return Rules.draw(pool, weights, rng, DEFAULT_CHOICES)


static func dream_pool(stacks: Dictionary, capacity: int) -> Array:
	return eligible_ids(Rules.RELICS.keys().filter(
		func(id): return Rules.RELICS[id].rarity < Rules.RAINBOW_RARITY), stacks, capacity)


static func dream_hint(stacks: Dictionary, capacity: int, interests: Dictionary) -> String:
	var pool := dream_pool(stacks, capacity)
	var categories := DREAM_CATEGORIES.keys().filter(func(tag: String):
		var id: String = DREAM_CATEGORIES[tag]
		return interests.get(id, 0) > 0 and BOXES[id].ids.any(func(modifier: String): return modifier in pool))
	categories.sort_custom(func(a: String, b: String):
		var first: int = interests[DREAM_CATEGORIES[a]]
		var second: int = interests[DREAM_CATEGORIES[b]]
		return first > second if first != second else a < b)
	if categories.is_empty():
		return "当前无偏向"
	return "当前偏向：" + "、".join(categories.slice(0, 2))


static func draw_standard(stacks: Dictionary, capacity: int, rng: RandomNumberGenerator, count: int) -> Array:
	var pool := eligible_ids(Rules.RELICS.keys().filter(
		func(id): return Rules.RELICS[id].rarity < Rules.RAINBOW_RARITY and Rules.RELICS[id].max_stack > 0
	), stacks, capacity)
	var options := draw_options(pool, count, rng)
	var reserves := eligible_ids(["sun", "slot"], stacks, capacity)
	while options.size() < count and not reserves.is_empty():
		options.append(reserves.pop_at(rng.randi_range(0, reserves.size() - 1)))
	return options


static func eligible_ids(ids: Array, stacks: Dictionary, capacity: int) -> Array:
	var pool := []
	for id in ids:
		var definition: Dictionary = Rules.RELICS.get(id, {})
		if definition.is_empty() or id in pool:
			continue
		if definition.max_stack > 0 and int(stacks.get(id, 0)) >= definition.max_stack:
			continue
		if id in ["slot", "slot_two"] and capacity >= 12:
			continue
		pool.append(id)
	return pool


static func draw_options(pool: Array, choices: int, rng: RandomNumberGenerator) -> Array:
	var weights := PackedFloat32Array()
	for id in pool:
		weights.append(Rules.WEIGHTS[Rules.RELICS[id].rarity])
	return Rules.draw(pool, weights, rng, choices)
