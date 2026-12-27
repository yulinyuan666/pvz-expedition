extends Plant000Base
class_name Plant026Plantern

var illuminates_battlefield := false

func ready_norm():
	super()
	var all_plant_cells_surrounding:Array[PlantCell] = plant_cell.get_plant_cell_surrounding()
	for curr_plant_cell:PlantCell in all_plant_cells_surrounding:
		if is_instance_valid(curr_plant_cell.pot):
			curr_plant_cell.pot.add_plant_can_look_pot(self)


func illuminate_battlefield() -> void:
	if illuminates_battlefield:
		return
	illuminates_battlefield = true
	var game: MainGameManager = Global.main_game
	var fog := game.background_manager.fog
	if is_instance_valid(fog):
		fog.add_battlefield_light(self)
	for row in game.plant_cell_manager.all_plant_cells:
		for cell: PlantCell in row:
			if is_instance_valid(cell.pot):
				cell.pot.add_plant_can_look_pot(self)
