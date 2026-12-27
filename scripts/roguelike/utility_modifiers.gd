extends RefCounted

const PLANT = CharacterRegistry.PlantType
const PLACE = CharacterRegistry.PlacePlantInCell
const SPEED = Character000Base.E_Influence_Speed_Factor
const FIRST_ON_POT := &"utility_first_on_pot"
const POT_USED := &"utility_pot_used"
const COFFEE_SPEED := 1.20


static func health_factor(type: int) -> float:
	match type:
		PLANT.P037Garlic:
			return 2.0 if RoguelikeRun.has_battle_modifier("utility_garlic_health") else 1.0
	return 1.0


static func bonus_health(type: int) -> int:
	if type == PLANT.P017LilyPad and RoguelikeRun.has_battle_modifier("utility_lily_health"):
		return 2000
	if type == PLANT.P023TorchWood and RoguelikeRun.has_battle_modifier("utility_torch_health"):
		return 4000
	return 0


static func snapshot(plant: Plant000Base) -> Dictionary:
	var carried := {
		"pot_first": plant.get_meta(FIRST_ON_POT, false),
		"coffee_speed": plant.influence_speed_factors.get(SPEED.ExpeditionCoffee, 1.0),
	}
	return carried


static func on_plant_created(plant: Plant000Base, layer: CharacterRegistry.PlacePlantInCell, carried: Dictionary) -> void:
	var coffee: float = carried.get("coffee_speed", 1.0)
	if coffee > 1.0:
		plant.update_speed_factor(coffee, SPEED.ExpeditionCoffee)
	if layer in [PLACE.Norm, PLACE.Shell]:
		var base: Plant000Base = plant.plant_cell.plant_in_cell.get(PLACE.Down)
		if RoguelikeRun.SunPlantModifiers.is_live(base):
			if base.plant_type == PLANT.P034FlowerPot:
				if carried.get("pot_first", false) or not base.has_meta(POT_USED):
					base.set_meta(POT_USED, true)
					plant.set_meta(FIRST_ON_POT, true)
	equip_plant(plant)


static func equip_plant(plant: Plant000Base) -> void:
	if plant.get_meta(FIRST_ON_POT, false) and RoguelikeRun.has_battle_modifier("utility_pot_first") and not plant.influence_speed_factors.has(SPEED.ExpeditionFlowerPot):
		plant.update_speed_factor(1.20, SPEED.ExpeditionFlowerPot)
	if plant is Plant026Plantern and RoguelikeRun.has_battle_modifier("utility_plantern_field"):
		plant.illuminate_battlefield()


static func lily_speed(plant: Plant000Base) -> float:
	if not RoguelikeRun.has_battle_modifier("utility_lily_guard"):
		return 0.0
	var base: Plant000Base = plant.plant_cell.plant_in_cell.get(PLACE.Down)
	return 0.20 if plant != base and RoguelikeRun.SunPlantModifiers.is_live(base) and base.plant_type == PLANT.P017LilyPad else 0.0


static func coffee_can_upgrade(target: Plant000Base) -> bool:
	return RoguelikeRun.has_battle_modifier("utility_coffee_speed") and not target.coffee_being_applied \
		and target.influence_speed_factors.get(SPEED.ExpeditionCoffee, 1.0) <= 1.0
