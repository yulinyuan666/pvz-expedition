extends RefCounted

const PLANT = CharacterRegistry.PlantType


static func equip_plant(plant: Plant000Base) -> void:
	if plant is Plant010SunShroom and RoguelikeRun.has_battle_modifier("mushroom_sun_growth"):
		plant.update_grow_speed(plant.behavior_speed())
	elif plant is Plant009Puff and RoguelikeRun.has_battle_modifier("mushroom_puff_pierce"):
		expand_attack_row(plant, plant.attack_component)
	elif plant is Plant014ScaredyShroom and RoguelikeRun.has_battle_modifier("mushroom_scaredy_free"):
		plant.attack_component.attack_bullet_type = BulletRegistry.BulletType.Bullet004Fume
		expand_attack_row(plant, plant.attack_component)
	elif plant is Plant011FumeShroom and RoguelikeRun.has_battle_modifier("mushroom_fume_day"):
		plant.enable_daylight_combat()
	elif plant is Plant032MagnetShroom and RoguelikeRun.has_battle_modifier("mushroom_magnet_field"):
		plant.magnet_component.enable_battlefield_range()


static func scaredy_speed(game: MainGameManager) -> float:
	if not RoguelikeRun.has_battle_modifier("mushroom_scaredy_aura"):
		return 1.0
	var frightened := 0
	for mushroom in game.get_tree().get_nodes_in_group("expedition_scaredy"):
		if not mushroom.is_death:
			frightened += 1
	return 1.0 + 0.10 * frightened


static func permanent_speed(type: int) -> float:
	var speed := 1.0
	match type:
		PLANT.P025SeaShroom:
			if RoguelikeRun.layer_count("mushroom_sea_fast") > 0:
				speed += 1.0
		PLANT.P043GloomShroom:
			if RoguelikeRun.layer_count("mushroom_gloom_pair") > 0:
				speed += 0.20
	return speed


static func speed_factor(plant: Plant000Base, frightened_bonus: float) -> float:
	var speed := permanent_speed(plant.plant_type)
	if frightened_bonus > 1.0:
		speed += frightened_bonus - 1.0
	return speed

static func expand_attack_row(plant: Plant000Base, attack: AttackComponentBulletBase) -> void:
	var hitbox := attack.detect_component.get_node_or_null("Area2D/CollisionShape2D") as CollisionShape2D
	if hitbox == null or not hitbox.shape is RectangleShape2D:
		return
	var bounds := hitbox.shape.duplicate() as RectangleShape2D
	var left := hitbox.position.x - bounds.size.x * 0.5
	var row: Array = Global.main_game.plant_cell_manager.all_plant_cells[plant.row_col.x]
	var last: PlantCell = row.back()
	var local_right := (hitbox.get_parent() as Node2D).to_local(Vector2(last.get_global_rect().end.x + last.size.x, hitbox.global_position.y)).x
	bounds.size.x = maxf(bounds.size.x, local_right - left)
	hitbox.position.x = left + bounds.size.x * 0.5
	hitbox.shape = bounds
	attack.detect_component.need_judge = true
