extends RefCounted

const PlantType = CharacterRegistry.PlantType
const SUN_PLANTS := [PlantType.P002SunFlower, PlantType.P010SunShroom,
	PlantType.P042TwinSunFlower, PlantType.P046GoldMagnet]
const NUT_PLANTS := [PlantType.P004WallNut, PlantType.P024TallNut,
	PlantType.P031Pumpkin]
const BASE_HP := &"expedition_sun_base_hp"
const GROWTH_HP := &"expedition_sun_growth_hp"
const BITE_COUNT := &"expedition_sun_bites"
const PAID_SUN := &"roguelike_paid_sun"


static func equip(plant: Plant000Base, refresh_live := false) -> void:
	var tags := RoguelikeRun.planted_tags(plant)
	if not is_sun(plant.plant_type, tags):
		return
	var kind := Character000Base.E_Influence_Speed_Factor.ExpeditionSun
	if refresh_live:
		plant.update_combined_speed_factor(kind, speed_sources(plant.plant_type, false, tags))
	else:
		plant.speed_source_parts[kind] = speed_sources(plant.plant_type, false, tags)
		plant.influence_speed_factors[kind] = behavior_speed(plant.plant_type, false, tags)

	if RoguelikeRun.layer_count("sun_health") > 0:
		update_max_hp(plant)
	if RoguelikeRun.layer_count("sun_health_growth") > 0:
		start_plant_timer(plant, "SunHealthGrowthTimer", 15.0, grow_speed.bind(plant), false)
	if plant.plant_type == PlantType.P002SunFlower and RoguelikeRun.event_relic("event_fast_twins"):
		start_plant_timer(plant, "SunEvolutionTimer", 1.0, evolve_sunflower.bind(plant), true)


static func on_planting(plant: Plant000Base) -> void:
	if plant.plant_type != PlantType.P002SunFlower or not plant.has_meta(PAID_SUN):
		return
	if RoguelikeRun.layer_count("right_side_twins") > 0 and RoguelikeRun.rng.randf() < 0.25:
		evolve_sunflower(plant)


static func is_sun(id: int, tags: Variant = null) -> bool:
	var families: Array = RoguelikeRun.plant_tags(id) if tags == null else tags
	return id in SUN_PLANTS or "阳光" in families


static func behavior_speed(id: int, permanent_only := false, tags: Variant = null) -> float:
	var speed := 1.0
	for bonus: float in speed_sources(id, permanent_only, tags).values():
		speed += bonus
	return speed


static func speed_sources(id: int, permanent_only := false, tags: Variant = null) -> Dictionary:
	if not is_sun(id, tags):
		return {}
	return {
		"阳光植物词条": 0.20 if RoguelikeRun.layer_count("sun_action_speed") > 0 else 0.0,
		"场上无僵尸": 1.0 if not permanent_only and RoguelikeRun.sun_peacetime_speed_active else 0.0,
		"吸金菇词条": 1.0 / 0.85 - 1.0 if id == PlantType.P046GoldMagnet and RoguelikeRun.layer_count("magnet_pair") > 0 else 0.0,
	}


static func cooldown_factor(id: int, tags: Variant = null) -> float:
	var factor := 0.7 if RoguelikeRun.layer_count("sun_plant_cooldown") > 0 and is_sun(id, tags) else 1.0
	if id == PlantType.P042TwinSunFlower and RoguelikeRun.layer_count("sunflower_pair") > 0:
		factor -= 0.20
	return factor


static func start_plant_timer(plant: Plant000Base, timer_name: String, interval: float, action: Callable,
		one_shot: bool) -> void:
	if plant.has_node(timer_name):
		return
	var timer := Timer.new()
	timer.name = timer_name
	timer.one_shot = one_shot
	timer.wait_time = interval
	plant.add_child(timer)
	timer.timeout.connect(action)
	timer.start()


static func is_live(plant: Plant000Base) -> bool:
	return is_instance_valid(plant) and not plant.is_death and not plant.is_queued_for_deletion()


static func visit_plants(game: MainGameManager, action: Callable) -> void:
	for row in game.plant_cell_manager.all_plant_cells:
		for cell: PlantCell in row:
			for plant in cell.plant_in_cell.values():
				if is_instance_valid(plant) and is_live(plant):
					action.call(plant)


static func base_hp(plant: Plant000Base) -> int:
	if not plant.has_meta(BASE_HP):
		var graft_hp: int = plant.get_meta(RoguelikeRun.Grafts.HEALTH_BONUS, 0)
		plant.set_meta(BASE_HP, roundi((plant.hp_component.max_hp / graft_growth_factor(plant) - graft_hp) / float(plant.get_meta(&"expedition_family_hp", 1.0))))
	return int(plant.get_meta(BASE_HP))


static func graft_growth_factor(plant: Plant000Base) -> float:
	return 1.0 + 0.5 * int(plant.get_meta(&"graft_growth", 0))


static func update_max_hp(plant: Plant000Base) -> void:
	var hp := plant.hp_component
	var bonus := 3000 if RoguelikeRun.layer_count("sun_health") > 0 else 0
	var family_factor: float = plant.get_meta(&"expedition_family_hp", 1.0)
	var graft_hp: int = plant.get_meta(RoguelikeRun.Grafts.HEALTH_BONUS, 0)
	var new_max := roundi(((base_hp(plant) + bonus) * family_factor + graft_hp) * graft_growth_factor(plant))
	var extra := new_max - hp.max_hp
	if extra == 0:
		return
	hp.max_hp = new_max
	hp.curr_hp = clampi(hp.curr_hp + extra, 1, new_max)


static func grow_speed(plant: Plant000Base) -> void:
	if not is_live(plant) or not RoguelikeRun.battle_actions_running():
		return
	plant.set_meta(GROWTH_HP, int(plant.get_meta(GROWTH_HP, 0)) + 1)
	RoguelikeRun.CombatModifiers.refresh_plants()


static func individual_speed(plant: Plant000Base) -> float:
	return 0.05 * int(plant.get_meta(GROWTH_HP, 0))


static func evolve_sunflower(plant: Plant000Base) -> void:
	if not is_live(plant) or not RoguelikeRun.battle_actions_running():
		return
	var cell := plant.plant_cell
	if cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Norm] != plant:
		return
	var health_fraction := float(plant.hp_component.curr_hp) / plant.hp_component.max_hp
	var growth := int(plant.get_meta(GROWTH_HP, 0))
	var paid := int(plant.get_meta(PAID_SUN, 0))
	var utility := RoguelikeRun.UtilityModifiers.snapshot(plant)
	var evolved := cell.create_plant(PlantType.P042TwinSunFlower, false, true, plant.is_imitater_material,
		false, true, plant.is_from_fleeting_card, plant.expedition_level_override, utility)
	if not is_instance_valid(evolved):
		return
	evolved.set_meta(GROWTH_HP, growth)
	evolved.set_meta(PAID_SUN, paid)
	update_max_hp(evolved)
	evolved.hp_component.curr_hp = maxi(1, roundi(evolved.hp_component.max_hp * health_fraction))


static func on_bite(plant: Plant000Base) -> void:
	if RoguelikeRun.layer_count("sun_bite_drop") == 0 or not is_sun(plant.plant_type, RoguelikeRun.planted_tags(plant)) or not is_live(plant):
		return
	var bites := int(plant.get_meta(BITE_COUNT, 0)) + 1
	plant.set_meta(BITE_COUNT, bites % 3)
	if bites == 3:
		RoguelikeRun.spawn_sun_drops([25], plant.global_position, false)


static func heal_nuts(game: MainGameManager, pulses: int) -> void:
	visit_plants(game, func(plant: Plant000Base):
		if plant.plant_type in NUT_PLANTS or "坚果" in RoguelikeRun.planted_tags(plant):
			heal(plant, 0.01, pulses)
	)


static func refresh_peacetime_speed(game: MainGameManager) -> void:
	visit_plants(game, func(plant: Plant000Base):
		var tags := RoguelikeRun.planted_tags(plant)
		if is_sun(plant.plant_type, tags):
			plant.update_combined_speed_factor(Character000Base.E_Influence_Speed_Factor.ExpeditionSun, speed_sources(plant.plant_type, false, tags))
	)


static func heal(plant: Plant000Base, fraction: float, pulses := 1) -> void:
	var hp := plant.hp_component
	if hp.curr_hp >= hp.max_hp:
		return
	hp.curr_hp = mini(hp.max_hp, hp.curr_hp + roundi(hp.max_hp * fraction) * pulses)
	hp.signal_hp_loss.emit(hp.curr_hp, false)
