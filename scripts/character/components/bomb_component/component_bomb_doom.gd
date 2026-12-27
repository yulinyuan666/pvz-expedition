extends BombComponentNorm

const GRID_RADIUS := 2


func _bomb_all_enemy() -> void:
	var game: MainGameManager = Global.main_game
	var cells := game.plant_cell_manager.all_plant_cells
	var center: Vector2i = owner.row_col
	var damage := explosion_damage()
	for lane in range(maxi(0, center.x - GRID_RADIUS), mini(cells.size(), center.x + GRID_RADIUS + 1)):
		var row: Array = cells[lane]
		var first_col := maxi(0, center.y - GRID_RADIUS)
		var last_col := mini(row.size() - 1, center.y + GRID_RADIUS)
		var first_cell: PlantCell = row[first_col]
		var last_cell: PlantCell = row[last_col]
		var left := first_cell.get_global_rect().position.x
		var right := last_cell.get_global_rect().end.x
		for column in range(first_col, last_col + 1):
			var cell: PlantCell = row[column]
			if RoguelikeRun.has_battle_modifier("ash_break_graves"):
				game.plant_cell_manager.tomb_stone_manager.remove_grave(cell)
			if is_instance_valid(cell.ladder):
				cell.ladder.ladder_death()
		# 伤害可能当场把僵尸从本行移除，使用快照避免跳过目标。
		for zombie: Zombie000Base in game.zombie_manager.all_zombies_2d[lane].duplicate():
			if not is_instance_valid(zombie) or zombie.is_death or not (zombie.curr_be_attack_status & can_attack_zombie_status):
				continue
			var x := zombie.shadow.global_position.x
			if left <= x and x < right:
				hit_zombie(zombie, damage, is_cherry_bomb)


func affects_ash_plant(plant: Plant000Base) -> bool:
	var delta: Vector2i = plant.row_col - owner.row_col
	return absi(delta.x) <= GRID_RADIUS and absi(delta.y) <= GRID_RADIUS
