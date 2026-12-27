extends RefCounted

const NutHealEffect = preload("res://scripts/roguelike/nut_heal_effect.gd")

const NUTS := [4, 24, 31]
const SHOOTERS := [1, 6, 8, 19, 27, 29, 30, 41, 44]
const SPEED = Character000Base.E_Influence_Speed_Factor
const PLACE = CharacterRegistry.PlacePlantInCell
const INFO = CharacterRegistry.PlantInfoAttribute


static func plant_slot(plant: Plant000Base) -> int:
	var manager: CardManager = Global.main_game.card_manager
	if manager.card_slot_battle == null:
		return -1
	var cards: Array[Card] = manager.card_slot_battle.curr_cards
	for i in cards.size():
		if cards[i].card_plant_type == plant.plant_type and cards[i].is_imitater == plant.is_imitater_material:
			return i
	return -1


static func refresh_plants() -> void:
	if not RoguelikeRun.battle_actions_running() or not has_dynamic_plant_effect():
		return
	var game: MainGameManager = Global.main_game
	var shooters := shooter_types()
	var shooter_count := 0
	var nut_count := 0
	var families: Dictionary[Plant000Base, Array] = {}
	RoguelikeRun.SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
		families[plant] = RoguelikeRun.planted_tags(plant)
	)
	for plant: Plant000Base in families:
		var tags := families[plant]
		shooter_count += int(plant.plant_type in shooters or "射手" in tags)
		nut_count += int(is_nut(plant, tags))
	var mushroom_buff := RoguelikeRun.MushroomModifiers.scaredy_speed(game)
	var support_factors := RoguelikeRun.SupportModifiers.speed_factors(game.card_manager.card_slot_battle.curr_cards)
	var threepeater := threepeater_support(game.card_manager.card_slot_battle.curr_cards)
	for plant: Plant000Base in families:
		var slot := plant_slot(plant)
		var tags := families[plant]
		var mushroom_speed := RoguelikeRun.MushroomModifiers.permanent_speed(plant.plant_type)
		var is_shooter := plant.plant_type in shooters or "射手" in tags
		var parts := relic_speed_parts(plant.plant_type, is_shooter)
		parts.merge(RoguelikeRun.curse_speed_parts(plant.plant_type))
		parts.merge(loadout_speed_parts(tags, slot, is_shooter, support_factors, threepeater))
		parts.merge({
			"阳光成长": RoguelikeRun.SunPlantModifiers.individual_speed(plant),
			"阳光菇成长": RoguelikeRun.sun_shroom_growths * 0.05 if slot >= 0 else 0.0,
			"毁灭菇土坑": 0.20 * RoguelikeRun.active_craters(),
			"嫁接词条": RoguelikeRun.graft_relic_speed(int(plant.get_meta(RoguelikeRun.Grafts.SNAPSHOT, []).size())),
			"睡莲加速": RoguelikeRun.UtilityModifiers.lily_speed(plant),
			"樱桃炸弹加速": RoguelikeRun.ash_modifiers.temporary_speed_bonus(),
			"胆小菇加速": RoguelikeRun.MushroomModifiers.speed_factor(plant, mushroom_buff) - mushroom_speed,
			"转瞬同名加速": RoguelikeRun.fleeting_modifiers.speed_factor(plant.plant_type) - 1.0,
		})
		if is_shooter:
			parts["场上射手数量"] = shooter_count * 0.01 if RoguelikeRun.layer_count("shooter_count") > 0 else 0.0
			parts["左列射手"] = 0.20 if plant.row_col.y == 0 and RoguelikeRun.layer_count("shooter_left") > 0 else 0.0
		plant.update_combined_speed_factor(SPEED.ExpeditionFamilies, parts)
		refresh_plant_health(plant, nut_count, slot, tags)


static func relic_speed_parts(type: int, is_shooter: bool) -> Dictionary:
	return {
		"玉米加农炮词条": RoguelikeRun.AshModifiers.permanent_speed(type) - 1.0,
		"菇类词条": RoguelikeRun.MushroomModifiers.permanent_speed(type) - 1.0,
		"西瓜投手词条": RoguelikeRun.PultModifiers.permanent_speed(type) - 1.0,
		"射手词条": 0.10 if is_shooter and RoguelikeRun.layer_count("shooter_speed") > 0 else 0.0,
	}


static func loadout_speed_parts(tags: Array, slot: int, is_shooter: bool, support: Dictionary, threepeater: bool) -> Dictionary:
	return {
		"射手支援": support.shooter,
		"全体支援": support.everyone,
		"阳光支援": support.sun if "阳光" in tags else 0.0,
		"咖啡豆支援": support.mushrooms if "菇" in tags else 0.0,
		"首位卡槽": 0.20 if slot == 0 and RoguelikeRun.layer_count("first_speed") > 0 else 0.0,
		"三线射手支援": 0.20 if is_shooter and threepeater else 0.0,
	}


static func threepeater_support(cards: Array[Card]) -> bool:
	return RoguelikeRun.layer_count("shooter_support") > 0 and cards.any(
		func(card: Card): return card.card_plant_type == CharacterRegistry.PlantType.P019ThreePeater
	)


static func has_dynamic_plant_effect() -> bool:
	if RoguelikeRun.has_curse(RoguelikeRun.Curses.SLOW_PLANTS) or RoguelikeRun.has_curse(RoguelikeRun.Curses.NIGHT_SUN):
		return true
	for id in ["first_health", "first_speed", "shooter_count", "shooter_speed", "shooter_left",
			"shooter_support", "support_shooter_speed", "support_sun_speed", "support_coffee", "support_all_speed",
			"pult_cherry", "fleeting_homonym_speed", "nut_healthy", "nut_sparse", "nut_ash", "ash_cob_pair", "ash_cherry_speed",
			"utility_lily_health", "utility_torch_health", "utility_garlic_health", "utility_lily_guard",
			"sun_health_growth", "mushroom_sun_silver", "mushroom_doom_crater", "graft_speed", "graft_three_speed",
			"mushroom_puff_pierce", "mushroom_scaredy_aura", "mushroom_sea_fast", "mushroom_scaredy_free", "mushroom_gloom_pair"]:
		if RoguelikeRun.layer_count(id) > 0:
			return true
	return false


static func shooter_types() -> Array:
	return SHOOTERS + RoguelikeRun.PultModifiers.PULTS if RoguelikeRun.layer_count("pult_as_shooter") > 0 else SHOOTERS


static func is_nut(plant: Plant000Base, tags: Variant = null) -> bool:
	var families: Array = RoguelikeRun.planted_tags(plant) if tags == null else tags
	return plant.plant_type in NUTS or "坚果" in families


static func refresh_plant_health(plant: Plant000Base, nut_count: int, slot: int, tags: Variant = null) -> void:
	var factor := RoguelikeRun.UtilityModifiers.health_factor(plant.plant_type)
	if slot == 0 and RoguelikeRun.layer_count("first_health") > 0:
		factor *= 1.50
	if is_nut(plant, tags):
		if RoguelikeRun.layer_count("nut_healthy") > 0:
			factor *= 1.70
		if nut_count <= 3 and RoguelikeRun.layer_count("nut_sparse") > 0:
			factor *= 2.0
		var ash_stacks: int = plant.get_meta(&"ash_hardened", 0)
		factor *= 1.0 + 0.15 * ash_stacks
	var hp := plant.hp_component
	var previous: float = plant.get_meta(&"expedition_family_hp", 1.0)
	var old_bonus := int(plant.get_meta(&"expedition_utility_hp", 0))
	var bonus := RoguelikeRun.UtilityModifiers.bonus_health(plant.plant_type)
	if not is_equal_approx(previous, factor) or bonus != old_bonus:
		plant.set_meta(&"expedition_family_hp", factor)
		plant.set_meta(&"expedition_utility_hp", bonus)
		var graft_hp := int(plant.get_meta(RoguelikeRun.Grafts.HEALTH_BONUS, 0)) * RoguelikeRun.SunPlantModifiers.graft_growth_factor(plant)
		var maximum := roundi((hp.max_hp - graft_hp - old_bonus) / previous * factor + graft_hp + bonus)
		var difference := maximum - hp.max_hp
		hp.max_hp = maximum
		hp.curr_hp = clampi(hp.curr_hp + difference, 1, maximum)


static func on_entry(plant: Plant000Base) -> void:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.SunPlantModifiers.is_live(plant):
		return
	if is_instance_valid(RoguelikeRun.character_skill):
		RoguelikeRun.character_skill.equip_plant(plant)
	if is_instance_valid(RoguelikeRun.potion_belt):
		RoguelikeRun.potion_belt.equip_speed(plant)
	if RoguelikeRun.layer_count("nut_fleeting") > 0 and not plant.is_from_fleeting_card and is_nut(plant):
		RoguelikeRun.fleeting_modifiers.drop_group(plant.plant_cell, RoguelikeRun.rng.randi_range(1, 3))
	equip_plant(plant)
	RoguelikeRun.MushroomModifiers.equip_plant(plant)
	refresh_plants()


static func equip_plant(plant: Plant000Base) -> void:
	var type := plant.plant_type
	if is_nut(plant):
		if RoguelikeRun.layer_count("nut_pay_heal") > 0:
			RoguelikeRun.SunPlantModifiers.start_plant_timer(plant, "NutPaidRecovery", 0.25, on_plant_hit.bind(plant), false)
		if RoguelikeRun.layer_count("nut_regen") > 0:
			RoguelikeRun.SunPlantModifiers.start_plant_timer(plant, "NutRecovery", 1.0, on_nut_regen_tick.bind(plant), false)
		if type == 4 and RoguelikeRun.layer_count("nut_tall") > 0:
			RoguelikeRun.SunPlantModifiers.start_plant_timer(plant, "NutGrowth", 30.0, evolve.bind(plant, 24, true), true)
	if type == 1 and RoguelikeRun.layer_count("shooter_pea_timed") > 0:
		RoguelikeRun.SunPlantModifiers.start_plant_timer(plant, "PeaGrowth", 30.0, evolve.bind(plant, 8), true)


static func evolve(plant: Plant000Base, target: int, full_health := false, level_override := 0) -> void:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.SunPlantModifiers.is_live(plant):
		return
	var cell := plant.plant_cell
	if cell.plant_in_cell[PLACE.Norm] != plant:
		return
	var fraction := float(plant.hp_component.curr_hp) / plant.hp_component.max_hp
	var paid: int = plant.get_meta(&"roguelike_paid_sun", 0)
	var ash_stacks: int = plant.get_meta(&"ash_hardened", 0)
	var from_fleeting := plant.is_from_fleeting_card
	var imitater := plant.is_imitater_material
	var carried_level := level_override if level_override > 0 else plant.expedition_level_override
	var carried_utility := RoguelikeRun.UtilityModifiers.snapshot(plant)
	var previous_speed := plant.behavior_speed()
	var inherited_grafts := plant.graft_inheritance()
	plant.is_can_death_language = false
	plant.replace_with_plant()
	# 格子通常等旧植物释放后才视为空，成长需要在同一帧换株。
	cell.plant_in_cell[PLACE.Norm] = null
	var grown := cell.create_plant(target, false, true, imitater, false, true, from_fleeting, carried_level,
		carried_utility, plant.potion_awake, false, previous_speed, inherited_grafts)
	if not is_instance_valid(grown):
		return
	grown.set_meta(&"roguelike_paid_sun", paid)
	if ash_stacks > 0:
		grown.set_meta(&"ash_hardened", ash_stacks)
	refresh_plants()
	if not full_health:
		grown.hp_component.curr_hp = maxi(1, roundi(grown.hp_component.max_hp * fraction))


static func on_shot(plant: Plant000Base) -> void:
	var is_repeater := plant.plant_type == 8
	var id := "shooter_double_grow" if is_repeater else "shooter_pea_grow"
	var chance := 0.01 if is_repeater else 0.008
	if plant.plant_type in [1, 8] and RoguelikeRun.has_battle_modifier(id) and RoguelikeRun.rng.randf() < chance:
		evolve.call_deferred(plant, 41)


static func transform_split(plant: Plant000Base) -> void:
	if not RoguelikeRun.SunPlantModifiers.is_live(plant):
		return
	var cell := plant.plant_cell
	var pool := shooter_types().filter(func(id):
		var condition: ResourcePlantCondition = Global.character_registry.get_plant_info(id, INFO.PlantConditionResource)
		if id == 44:
			return is_instance_valid(cell.plant_in_cell[PLACE.Down]) and cell.plant_in_cell[PLACE.Down].plant_type == 17
		return id != 29 and (condition.plant_condition & cell.curr_condition) != 0)
	if not pool.is_empty():
		var source_level := plant.expedition_level(RoguelikeRun.plant_level(plant.plant_type))
		var target_level := mini(source_level + RoguelikeRun.rng.randi_range(0, 3), RoguelikeRun.Rules.MAX_PLANT_LEVEL)
		evolve(plant, pool[RoguelikeRun.rng.randi_range(0, pool.size() - 1)], false, target_level)


static func plant_attack_factor(plant: Plant000Base) -> float:
	if not RoguelikeRun.battle_actions_running():
		return 1.0
	var factor := 1.50 if RoguelikeRun.watcher_wrathed() else 1.0
	if RoguelikeRun.layer_count("silver_power") > 0:
		factor *= RoguelikeRun.Rules.silver_attack_multiplier(RoguelikeRun.run_data.silver)
	if RoguelikeRun.layer_count("first_attack") > 0 and plant_slot(plant) == 0:
		factor *= 1.25
	return factor * (1.0 + 0.30 * plant.graft_count(16)) * RoguelikeRun.Grafts.tracking_damage_factor(plant.graft_count(44))


static func plant_damage(plant: Plant000Base, damage: int) -> int:
	if plant is Plant012GraveBuster and RoguelikeRun.has_battle_modifier("rainbow_grave_buster"):
		return 0
	var factor := 10.0 if RoguelikeRun.has_curse(RoguelikeRun.Curses.FRAGILE) and plant.hp_component.curr_hp < 500 else 1.0
	if RoguelikeRun.watcher_wrathed():
		factor *= 2.0
	if is_nut(plant):
		var nut_factor := RoguelikeRun.SupportModifiers.nut_damage_factor()
		if RoguelikeRun.has_battle_modifier("nut_armor") and plant.hp_component.curr_hp > plant.hp_component.max_hp * 0.4:
			nut_factor = maxf(0.0, nut_factor - 0.30)
		factor *= nut_factor
	return roundi(damage * factor * (1.0 - minf(0.90, 0.40 * plant.graft_count(31))))


static func on_plant_hit(plant: Plant000Base) -> void:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.SunPlantModifiers.is_live(plant):
		return
	if RoguelikeRun.layer_count("nut_pay_heal") == 0 or not is_nut(plant):
		return
	var hp := plant.hp_component
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	if hp.curr_hp >= hp.max_hp * 0.7 or plant.has_meta(&"nut_heal_pending") or battle.sun_value < 25:
		return
	plant.set_meta(&"nut_heal_pending", true)
	battle.sun_value -= 25
	RoguelikeRun.on_spent(25, plant.plant_cell)
	RoguelikeRun.SunPlantModifiers.heal(plant, 0.30)
	play_nut_heal_effect(plant, true)
	await plant.get_tree().create_timer(15.0, false).timeout
	if is_instance_valid(plant):
		plant.remove_meta(&"nut_heal_pending")


static func on_nut_bitten(plant: Plant000Base, attacker: Zombie000Base) -> void:
	if not RoguelikeRun.has_battle_modifier("nut_bite_cooldown") or not RoguelikeRun.battle_actions_running():
		return
	if not is_instance_valid(attacker) or attacker.is_hypno or plant.is_death \
			or plant.has_meta(&"expedition_protected") or not is_nut(plant):
		return
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	var cooling := battle.curr_cards.filter(func(card: Card): return card._cool_timer > 0.0)
	if not cooling.is_empty():
		cooling[RoguelikeRun.rng.randi_range(0, cooling.size() - 1)].reduce_and_flash_cooldown(0.5)


static func on_nut_regen_tick(plant: Plant000Base) -> void:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.SunPlantModifiers.is_live(plant):
		return
	var before := plant.hp_component.curr_hp
	RoguelikeRun.SunPlantModifiers.heal(plant, 0.01)
	if plant.hp_component.curr_hp > before:
		play_nut_heal_effect(plant, false)


static func play_nut_heal_effect(plant: Plant000Base, paid: bool) -> void:
	var effect := NutHealEffect.new()
	effect.name = "NutSunAbsorb" if paid else "NutRegen"
	effect.position = Vector2(0, -33)
	plant.add_child(effect)
	effect.play(paid)


static func ash_harden(affects_plant: Callable) -> void:
	if not RoguelikeRun.has_battle_modifier("nut_ash"):
		return
	RoguelikeRun.SunPlantModifiers.visit_plants(Global.main_game, func(plant: Plant000Base):
		if is_nut(plant) and affects_plant.call(plant):
			var stacks: int = plant.get_meta(&"ash_hardened", 0)
			plant.set_meta(&"ash_hardened", stacks + 1)
	)
	refresh_plants()


static func zombie_col(zombie: Zombie000Base) -> int:
	var rows: Array = Global.main_game.plant_cell_manager.all_plant_cells
	if zombie.lane < 0 or zombie.lane >= rows.size():
		return -100
	var cells: Array = rows[zombie.lane]
	var best := 0
	var distance := INF
	for i in cells.size():
		var delta := absf(cells[i].get_global_rect().get_center().x - zombie.global_position.x)
		if delta < distance:
			distance = delta
			best = i
	return best


static func neighbors(zombie: Zombie000Base, radius: int) -> int:
	var count := 0
	var column := zombie_col(zombie)
	var rows: Array = Global.main_game.zombie_manager.all_zombies_2d
	for lane in range(maxi(0, zombie.lane - radius), mini(rows.size(), zombie.lane + radius + 1)):
		for other: Zombie000Base in rows[lane]:
			if is_instance_valid(other) and not other.is_death and not other.is_hypno and absi(zombie_col(other) - column) <= radius:
				count += 1
	return count


static func crowded_bite_factor(zombie: Zombie000Base) -> float:
	if zombie.is_hypno or not RoguelikeRun.has_battle_modifier("z_crowded"):
		return 1.0
	var column := zombie_col(zombie)
	if column < 0:
		return 1.0
	var cell: PlantCell = Global.main_game.plant_cell_manager.all_plant_cells[zombie.lane][column]
	var bounds := cell.get_global_rect()
	if zombie.global_position.x < bounds.position.x or zombie.global_position.x >= bounds.end.x:
		return 1.0
	var count := 0
	for other: Zombie000Base in Global.main_game.zombie_manager.all_zombies_2d[zombie.lane]:
		if not is_instance_valid(other) or other.is_death or other.is_hypno:
			continue
		if other.global_position.x >= bounds.position.x and other.global_position.x < bounds.end.x:
			count += 1
			if count >= 5:
				return 0.60
	return 1.0


static func zombie_damage(zombie: Zombie000Base, damage: int) -> int:
	if damage <= 0 or zombie.is_hypno or zombie.is_death or not RoguelikeRun.battle_actions_running():
		return damage
	var factor := 1.12 if RoguelikeRun.layer_count("z_damage") > 0 else 1.0
	if zombie is Zombie024Gargantuar and RoguelikeRun.layer_count("z_no_imp") > 0:
		factor *= 1.25
	if RoguelikeRun.layer_count("z_isolated") > 0 and neighbors(zombie, 1) <= 1:
		factor *= 1.36
	if RoguelikeRun.layer_count("z_chilled_damage") > 0:
		for key in [SPEED.IceDecelerateSpeed, SPEED.IceFreezeSpeed, SPEED.ExpeditionZombie, SPEED.ExpeditionPlantLost, SPEED.ExpeditionBitePause, SPEED.ExpeditionGarlicSlow, SPEED.Butter]:
			if zombie.influence_speed_factors.get(key, 1.0) < 1.0:
				factor *= 1.15
				break
	return roundi(damage * factor)


static func first_bite(zombie: Zombie000Base) -> void:
	if zombie.is_hypno or zombie.has_meta(&"expedition_first_bite") or not RoguelikeRun.has_battle_modifier("z_bite_pause"):
		return
	zombie.set_meta(&"expedition_first_bite", true)
	zombie.update_speed_factor(0.0, SPEED.ExpeditionBitePause)
	zombie.body.body_light()
	await zombie.get_tree().create_timer(3.0, false).timeout
	if is_instance_valid(zombie):
		zombie.update_speed_factor(1.0, SPEED.ExpeditionBitePause)
