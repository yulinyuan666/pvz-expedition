extends Node
class_name ExpeditionGraftCombat

const MINE := CharacterRegistry.PlantType.P005PotatoMine
const BULLET = BulletRegistry.BulletType
const GRAFTS = preload("res://scripts/roguelike/expedition_grafts.gd")
const GLOOM_PUFF := preload("res://assets/image/particles/bullet/PuffShroom_puff1.png")
const SHOT_DELAY := 0.3
const SHOT_ADD_ONS := {
	1: BULLET.Bullet001Pea, 6: BULLET.Bullet002PeaSnow, 33: BULLET.Bullet009Cabbage,
	40: BULLET.Bullet012Melon, 45: BULLET.Bullet015WinterMelon,
}
const CooldownDisplay := preload("res://scripts/roguelike/graft_cooldown_display.gd")


class TrackingFlight extends Node:
	var bullet: Bullet000NormBase
	var target_ref: WeakRef
	var hit: Dictionary[int, bool] = {}
	var travelled := 0.0

	func _physics_process(delta: float) -> void:
		var target := target_ref.get_ref() as Zombie000Base if target_ref != null else null
		if not ExpeditionGraftCombat.valid_tracking_target(target, bullet.can_attack_zombie_status):
			target = ExpeditionGraftCombat.tracking_target(bullet.global_position, bullet.can_attack_zombie_status, hit)
			if target == null:
				bullet.queue_free()
				return
			target_ref = weakref(target)
		var destination := ExpeditionGraftCombat.tracking_hit_point(target)
		var step := bullet.speed * delta
		var distance := bullet.global_position.distance_to(destination)
		if distance <= step:
			bullet.global_position = destination
			hit[target.get_instance_id()] = true
			bullet.lane = target.lane
			bullet.attack_once(target)
			target_ref = null
		else:
			bullet.direction = bullet.global_position.direction_to(destination)
			bullet.body.rotation = bullet.direction.angle()
			bullet.global_position += bullet.direction * step
		travelled += minf(distance, step)
		if travelled >= 2000.0:
			bullet.queue_free()


static func valid_tracking_target(zombie: Zombie000Base, statuses: int) -> bool:
	return is_instance_valid(zombie) and not zombie.is_queued_for_deletion() \
		and not zombie.is_death and not zombie.is_hypno and (zombie.curr_be_attack_status & statuses) != 0


static func tracking_hit_point(zombie: Zombie000Base) -> Vector2:
	var hurtbox := zombie.hurt_box_component.hurt_box_real
	var shape := hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null and shape.shape != null:
		return shape.to_global(shape.shape.get_rect().get_center())
	return hurtbox.global_position


static func tracking_target(origin: Vector2, statuses: int, hit := {}) -> Zombie000Base:
	var nearest: Zombie000Base
	var distance := INF
	for row: Array in Global.main_game.zombie_manager.all_zombies_2d:
		for candidate in row:
			if not is_instance_valid(candidate) or not valid_tracking_target(candidate, statuses) or hit.has(candidate.get_instance_id()):
				continue
			var current := tracking_hit_point(candidate).distance_squared_to(origin)
			if current < distance:
				distance = current
				nearest = candidate
	return nearest

var plant: Plant000Base
const ATTR = Bullet000NormBase.E_InitParasAttr
var grafts: Array[Dictionary] = []
var attacks := 0
var native_type := 0
var silver_produced := 0
var cooldown_display: CooldownDisplay


func equip(host: Plant000Base, donors: Array[int], inherited: Dictionary = {}) -> void:
	plant = host
	plant.add_child(self)
	silver_produced = int(inherited.get("silver", 0))
	var entries: Array = inherited.get("entries", [])
	for slot in donors.size():
		var donor := donors[slot]
		if slot < entries.size() and entries[slot].id == donor:
			grafts.append(entries[slot])
			continue
		var period: float = RoguelikeRun.Grafts.PERIODS.get(donor, 0.0)
		if donor == 39:
			period = randf_range(GRAFTS.MARIGOLD_SECONDS.x, GRAFTS.MARIGOLD_SECONDS.y)
		var graft := {"id": donor, "elapsed": 0.0, "cooldown": 0.0, "period": period}
		if donor == 19:
			start_cooldown(graft)
		grafts.append(graft)
		match donor:
			3, 21:
				explode.call_deferred(donor, plant.global_position, plant.lane, plant_attack_power() * 0.5)
	if grafts.any(func(graft: Dictionary): return GRAFTS.COOLDOWNS.has(graft.id) or GRAFTS.PERIODS.has(graft.id)):
		cooldown_display = CooldownDisplay.new()
		plant.add_child(cooldown_display)
		cooldown_display.refresh(grafts, plant.behavior_speed())
		plant.signal_character_death.connect(cooldown_display.hide)
	var attack := plant.get_node_or_null("AttackComponent") as AttackComponentBulletBase
	if attack != null:
		native_type = attack.attack_bullet_type
		if 44 in donors:
			attack.enable_graft_tracking()
	elif plant is Plant048CobCannon:
		native_type = 16
	if 23 in donors:
		install_torch()
	if 24 in donors and not plant is Plant024TallNut:
		install_jump_guard()
	if 26 in donors:
		var fog: Fog = Global.main_game.background_manager.fog
		if is_instance_valid(fog):
			fog.add_battlefield_light(plant)
		for cell: PlantCell in plant.plant_cell.get_plant_cell_surrounding():
			if is_instance_valid(cell.pot):
				cell.pot.add_plant_can_look_pot(plant)
	if int(inherited.get("growth", 0)) > 0 or (25 in donors and plant.plant_cell.curr_condition & (8 | 16)):
		update_graft_speed()


func _process(delta: float) -> void:
	if not RoguelikeRun.battle_actions_running() or plant.is_death:
		return
	var advance := 0.0 if plant.is_sleeping else delta * plant.behavior_speed()
	for graft: Dictionary in grafts:
		graft.cooldown = maxf(0.0, float(graft.cooldown) - delta)
		if advance <= 0.0 or graft.period <= 0.0:
			continue
		graft.elapsed += advance
		if graft.elapsed >= graft.period:
			graft.elapsed = minf(graft.elapsed, graft.period)
			if trigger_periodic(graft):
				graft.elapsed = 0.0
	if is_instance_valid(cooldown_display):
		cooldown_display.refresh(grafts, plant.behavior_speed())


func trigger_periodic(graft: Dictionary) -> bool:
	match int(graft.id):
		2:
			SoundManager.play_character_SFX(&"Throw1")
			RoguelikeRun.spawn_sun_drops([25], plant.global_position, false)
		10:
			graft.period = 0.0
			var growth := int(plant.get_meta(&"graft_growth", 0)) + 1
			plant.set_meta(&"graft_growth", growth)
			var hp := plant.hp_component
			var previous_factor := 1.0 + 0.5 * (growth - 1)
			var maximum := roundi(hp.max_hp / previous_factor * (1.0 + 0.5 * growth))
			hp.curr_hp += maximum - hp.max_hp
			hp.max_hp = maximum
			SoundManager.play_plant_growth_sfx()
			plant.body.set_resting_scale(plant.body.resting_scale() * (1.0 + 0.30 * growth) / (1.0 + 0.30 * (growth - 1)))
			update_graft_speed()
		11:
			fire(4)
		15:
			EventBus.push_event("ice_all_zombie", [3.0, 5.0])
			SoundManager.play_character_SFX(&"Frozen")
			var scene: PackedScene = Global.character_registry.get_plant_info(15, CharacterRegistry.PlantInfoAttribute.PlantScenes)
			var original := scene.instantiate()
			play_bomb_effect(original.get_node("BombComponent"), plant.global_position)
			original.free()
		22:
			for zombie: Zombie000Base in Global.main_game.zombie_manager.all_zombies_1d.duplicate():
				if not active_target(zombie):
					continue
				var dx := (zombie.global_position.x - plant.global_position.x) / plant.plant_cell.size.x
				if Vector2(dx, zombie.lane - plant.lane).length_squared() <= 1.25 * 1.25:
					zombie.be_attacked_bullet(roundi(20 * plant_attack_power()), BulletRegistry.AttackMode.Penetration)
		29:
			if not has_lane_target(false):
				return false
			fire(1, Vector2.LEFT)
			fire(1, Vector2.LEFT, 0, -12.0)
		30:
			for direction: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.DOWN,
					Vector2(1, -0.65).normalized(), Vector2(1, 0.65).normalized()]:
				fire(8, direction, 0, 0.0, false)
		32:
			pull_metal()
		39:
			if RoguelikeRun.reward_waiting or not RoguelikeRun.battle_actions_running():
				return false
			var marigold := plant as Plant039MariGold
			var produced := marigold.silver_produced if marigold != null else silver_produced
			var amount := mini(3, 100 - produced)
			if amount > 0:
				if marigold != null:
					marigold.silver_produced += amount
				else:
					silver_produced += amount
				RoguelikeRun.drop_silver(plant.global_position, amount)
			graft.period = randf_range(GRAFTS.MARIGOLD_SECONDS.x, GRAFTS.MARIGOLD_SECONDS.y) \
				if produced + amount < 100 else 0.0
	return true


func update_graft_speed() -> void:
	var sea := 0.0
	if plant.plant_cell.curr_condition & (8 | 16):
		sea = 0.4 * plant.graft_count(25)
	plant.update_combined_speed_factor(Character000Base.E_Influence_Speed_Factor.ExpeditionGraft,
		{"阳光菇嫁接苗": 0.30 * int(plant.get_meta(&"graft_growth", 0)), "海喷菇嫁接苗": sea})


func zombies_in_lane(lane: int) -> Array:
	var rows: Array = Global.main_game.zombie_manager.all_zombies_2d
	return rows[lane] if lane >= 0 and lane < rows.size() else []


func active_target(zombie: Zombie000Base) -> bool:
	return is_instance_valid(zombie) and not zombie.is_death and not zombie.is_hypno


func has_lane_target(forward: bool) -> bool:
	for zombie: Zombie000Base in zombies_in_lane(plant.lane):
		if active_target(zombie) and zombie.curr_be_attack_status == Zombie000Base.E_BeAttackStatusZombie.IsNorm \
				and (zombie.global_position.x >= plant.global_position.x) == forward:
			return true
	return false


func fire(type: int, direction := Vector2.RIGHT, row := 0, offset := 0.0, lane_only := true,
		lob_target: Zombie000Base = null, inherit := true, delay := 0.0, source_shot: Dictionary = {}) -> void:
	var battle: MainGameManager = Global.main_game
	var lane := plant.lane + row
	if lane < 0 or lane >= battle.plant_cell_manager.row_col.x:
		return
	var cells := battle.plant_cell_manager.all_plant_cells
	var y_offset: float = cells[lane][plant.row_col.y].global_position.y - plant.plant_cell.global_position.y
	var origin := plant.global_position + Vector2(12 * signf(direction.x) + offset, -48 + y_offset)
	var params: Dictionary[Bullet000NormBase.E_InitParasAttr, Variant] = {
		ATTR.IsActivateLane: lane_only, ATTR.BulletLane: lane, ATTR.Direction: direction,
		ATTR.Position: battle.bullets.to_local(origin), ATTR.PlantPower: plant_attack_power(),
	}
	if source_shot.has(ATTR.Position):
		origin = battle.bullets.to_global(source_shot[ATTR.Position]) + Vector2(offset, y_offset)
		params[ATTR.Position] = battle.bullets.to_local(origin)
		for key in [ATTR.CanAttackZombieState, ATTR.VisualLaunchOffset]:
			if source_shot.has(key):
				params[key] = source_shot[key]
	var inherited := native_type if inherit and native_type > 0 else type
	var patterned := type in [BULLET.Bullet004Fume, BULLET.Bullet008Star]
	var tracking := plant.graft_count(44) > 0
	var uses_arc := inherited in [9, 10, 11, 12, 15]
	if patterned and tracking:
		# Homing would replace the piercing line or fold all five rays into one path.
		tracking = false
		if uses_arc or inherited == BULLET.Bullet016CobCannon:
			inherited = type
			uses_arc = false
	if tracking and not active_target(lob_target):
		lob_target = tracking_target(origin, int(params.get(ATTR.CanAttackZombieState, 1)))
	if uses_arc and not active_target(lob_target):
		lob_target = closest_target(lane, direction)
	if is_instance_valid(lob_target):
		params[ATTR.Enemy] = lob_target
		params[ATTR.EnemyGloPos] = lob_target.global_position
	elif uses_arc:
		params[ATTR.EnemyGloPos] = origin + direction * 240.0
	if inherited == 16:
		var destination := Vector2(params.get(ATTR.EnemyGloPos, origin + direction * 240.0))
		var launch := spawn_cannon.bind(origin, destination, lane, passive_hit_data(), plant_attack_power())
		if delay > 0.0:
			schedule_follow_up(launch, delay)
		else:
			launch.call()
		return
	params[ATTR.GraftHit] = passive_hit_data()
	var fume_range := plant.plant_cell.size.x * 3.75 if type == BULLET.Bullet004Fume else 0.0
	if delay > 0.0:
		schedule_follow_up(release_shot.bind(inherited, params, tracking, fume_range), delay)
	else:
		release_shot(inherited, params, tracking, fume_range)


func closest_target(lane: int, direction: Vector2) -> Zombie000Base:
	var target: Zombie000Base
	var distance := INF
	for candidate: Zombie000Base in zombies_in_lane(lane):
		if not active_target(candidate):
			continue
		var dx := (candidate.global_position.x - plant.global_position.x) * direction.x
		if dx >= 0.0 and dx < distance:
			distance = dx
			target = candidate
	return target


static func schedule_follow_up(launch: Callable, delay := SHOT_DELAY) -> void:
	var battle: MainGameManager = Global.main_game
	if not is_instance_valid(battle):
		return
	await battle.get_tree().create_timer(delay, false).timeout
	if is_instance_valid(battle) and Global.main_game == battle and RoguelikeRun.battle_actions_running() and not RoguelikeRun.reward_waiting:
		launch.call()


static func release_shot(type: int, params: Dictionary, tracking: bool, fume_range := 0.0) -> void:
	if not is_instance_valid(params.get(ATTR.Enemy)):
		params.erase(ATTR.Enemy)
	var projectile := spawn_bullet(type, params)
	if fume_range > 0.0:
		projectile.max_attack_num = -1
		projectile.bullet_mode = BulletRegistry.AttackMode.Penetration
		projectile.max_distance = minf(projectile.max_distance, fume_range)
		var sprite := projectile.body.get_node("BulletBody") as Sprite2D
		if sprite.texture == null:
			sprite.texture = GLOOM_PUFF
			sprite.scale = Vector2.ONE * 0.85
	if projectile.graft_sun_drop > 0:
		projectile.attack_value = GRAFTS.SUN_SHOT_DAMAGE
		projectile.show_graft_sun()
	if tracking:
		enable_tracking(projectile, params.get(ATTR.Enemy) as Zombie000Base)


static func spawn_bullet(type: int, params: Dictionary) -> Bullet000NormBase:
	var projectile := Global.bullet_registry.get_bullet_scenes(type).instantiate() as Bullet000NormBase
	projectile.init_bullet(params)
	Global.main_game.bullets.add_child(projectile)
	return projectile


func passive_hit_data() -> Dictionary:
	var gloom := plant.graft_count(43)
	var armor := plant.graft_count(46)
	if gloom == 0 and armor == 0:
		return {}
	return {"count": {43: gloom, 46: armor}, "execute": false}


func on_contact_attack(target: Zombie000Base) -> void:
	if not RoguelikeRun.battle_actions_running() or not active_target(target):
		return
	var direction := Vector2.LEFT if target.global_position.x < plant.global_position.x else Vector2.RIGHT
	var battle: MainGameManager = Global.main_game
	for graft: Dictionary in grafts:
		var id: int = graft.id
		if SHOT_ADD_ONS.has(id) and RoguelikeRun.rng.randf() < GRAFTS.ADD_ON_CHANCE:
			fire(SHOT_ADD_ONS[id], direction, 0, 0.0, true, target, false, SHOT_DELAY)
		elif id == 42:
			var params: Dictionary[Bullet000NormBase.E_InitParasAttr, Variant] = {
				ATTR.Position: battle.bullets.to_local(plant.global_position + Vector2(0, -40)),
				ATTR.Direction: direction, ATTR.BulletLane: plant.lane, ATTR.Enemy: target,
			}
			launch_sun_shot(params)


func direct_hit(zombie: Zombie000Base, damage: int, mode: BulletRegistry.AttackMode, hit_sfx := true) -> void:
	var pos := zombie.global_position
	var before: int = zombie.hp_component.get_all_hp()
	var enemy := active_target(zombie)
	zombie.be_attacked_bullet(damage, mode, true, hit_sfx, armor_factor(plant.graft_count(46)))
	if enemy and before > zombie.hp_component.get_all_hp():
		trigger_gloom(plant.graft_count(43), pos, zombie.lane, plant.graft_count(44))


static func enable_tracking(projectile: Bullet000NormBase, target: Zombie000Base) -> void:
	projectile.set_physics_process(false)
	projectile.area_2d_attack.set_deferred("monitoring", false)
	projectile.z_index = 4000
	var flight := TrackingFlight.new()
	flight.name = &"GraftTrackingFlight"
	flight.bullet = projectile
	if is_instance_valid(target):
		flight.target_ref = weakref(target)
	projectile.add_child(flight)


func launch_sun_shot(params: Dictionary) -> void:
	var extra := params.duplicate()
	extra[ATTR.GraftHit] = passive_hit_data()
	extra[ATTR.SunDrop] = GRAFTS.SUN_SHOT_VALUE
	extra[ATTR.PlantPower] = GRAFTS.tracking_damage_factor(plant.graft_count(44))
	extra[ATTR.Position] = Vector2(extra[ATTR.Position]) + Vector2(-6.0, -12.0)
	schedule_follow_up(release_shot.bind(BULLET.Bullet001Pea, extra, plant.graft_count(44) > 0))


func launch_gatling(type: int, params: Dictionary) -> void:
	var extra := params.duplicate()
	extra[ATTR.GraftHit] = passive_hit_data()
	var gap := maxf(0.1, 0.12 / plant.behavior_speed())
	var tracking := plant.graft_count(44) > 0
	for index in 3:
		schedule_follow_up(release_shot.bind(type, extra.duplicate(true), tracking), SHOT_DELAY + gap * index)


func ready_copy(graft: Dictionary, id: int) -> bool:
	return graft.id == id and graft.cooldown <= 0.0


func start_cooldown(graft: Dictionary) -> void:
	graft.cooldown = RoguelikeRun.graft_mine_cooldown(plant) * RoguelikeRun.Grafts.COOLDOWNS[graft.id] / 30.0


func on_damage(attacker: Character000Base, lethal: bool) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	var afflicted := false
	for graft: Dictionary in grafts:
		if ready_copy(graft, 5):
			start_cooldown(graft)
			explode.call_deferred(MINE, plant.global_position, plant.lane, plant_attack_power())
		elif ready_copy(graft, 13) and not afflicted and attacker is Zombie000Base and active_target(attacker):
			start_cooldown(graft)
			attacker.be_hypno()
			afflicted = true
		elif lethal and graft.id == 18:
			squash.call_deferred(plant.lane, plant.global_position, plant_attack_power(), attacker)


func squash(lane: int, origin: Vector2, power: float, attacker: Character000Base) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	var target_x := origin.x
	if attacker is Zombie000Base and active_target(attacker) and attacker.lane == lane:
		target_x = attacker.global_position.x
	for zombie: Zombie000Base in zombies_in_lane(lane).duplicate():
		if active_target(zombie) and absf(zombie.global_position.x - target_x) <= 44.0:
			zombie.be_squash(roundi(zombie.SQUASH_DAMAGE * power))
	SoundManager.play_character_SFX(&"gargantuar_thump")


func pull_metal() -> void:
	var rows: Array = Global.main_game.plant_cell_manager.all_plant_cells
	for lane in range(maxi(0, plant.lane - 2), mini(rows.size(), plant.lane + 3)):
		for zombie: Zombie000Base in zombies_in_lane(lane):
			if active_target(zombie) and absf(zombie.global_position.x - plant.global_position.x) <= 240.0:
				var iron := MagnetComponent.pull_iron(zombie, plant, 0.5)
				if is_instance_valid(iron):
					iron.get_tree().create_timer(0.6, false).timeout.connect(iron.queue_free)
					SoundManager.play_character_SFX(&"magnetshroom")
					return
		for cell: PlantCell in rows[lane]:
			if is_instance_valid(cell.ladder) and absf(cell.global_position.x - plant.global_position.x) <= 240.0:
				var iron := MagnetComponent.pull_iron(cell.ladder, plant, 0.5)
				if is_instance_valid(iron):
					iron.get_tree().create_timer(0.6, false).timeout.connect(iron.queue_free)
					SoundManager.play_character_SFX(&"magnetshroom")
					return


func install_jump_guard() -> void:
	var scene: PackedScene = Global.character_registry.get_plant_info(24, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var original := scene.instantiate()
	var guard := original.get_node("Area2DStopJump") as Area2D
	var detection := Area2D.new()
	detection.position = guard.position
	detection.collision_layer = 0
	detection.collision_mask = guard.collision_mask
	detection.monitorable = false
	for shape: Node in guard.get_children():
		detection.add_child(shape.duplicate())
	detection.area_entered.connect(func(area: Area2D):
		var zombie := area.owner as Zombie000Base
		if is_instance_valid(zombie) and zombie.is_trigger_tall_nut_stop_jump:
			zombie.jump_be_stop(plant))
	plant.add_child(detection)
	original.free()


func install_torch() -> void:
	var area := Area2D.new()
	area.position = Vector2(0, -43)
	area.collision_layer = 0
	area.collision_mask = 8
	area.monitorable = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(44, 88)
	shape.shape = box
	area.add_child(shape)
	area.area_entered.connect(torch_pea)
	plant.add_child(area)


func torch_pea(area: Area2D) -> void:
	var old := area.owner as Bullet000NormBase
	if not is_instance_valid(old) or old.is_queued_for_deletion() or old.bullet_type not in [1, 2] or old.graft_sun_drop > 0 \
			or (old.is_activate_lane and old.lane != plant.lane):
		return
	var projectile := Global.bullet_registry.get_bullet_scenes(6).instantiate() as Bullet000NormBase
	projectile.init_bullet(old.get_bullet_paras())
	projectile.max_attack_num = old.max_attack_num
	projectile.curr_attack_num = old.curr_attack_num
	projectile.graft_targets = old.graft_targets
	Global.main_game.bullets.add_child.call_deferred(projectile)
	old.queue_free()


func plant_attack_power() -> float:
	return RoguelikeRun.CombatModifiers.plant_attack_factor(plant)


func explode(donor: int, origin: Vector2, lane: int, power: float) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	if donor == 21:
		EventBus.push_event("jalapeno_bomb_effect", [lane])
		EventBus.push_event("jalapeno_bomb_item_lane", [lane])
		for zombie: Zombie000Base in zombies_in_lane(lane).duplicate():
			if active_target(zombie):
				zombie.be_bomb(roundi(1800 * power), true)
		SoundManager.play_character_SFX(&"Jalapeno")
		return
	var scene: PackedScene = Global.character_registry.get_plant_info(donor, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var original := scene.instantiate()
	var bomb := original.get_node(^"BombComponent") as BombComponentNorm
	var area := bomb.get_node(^"Area2DBomb") as Area2D
	var shape := area.get_node(^"CollisionShape2D") as CollisionShape2D
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape.shape
	query.transform = Transform2D(0.0, origin) * bomb.transform * area.transform * shape.transform
	query.collision_mask = area.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var battle: MainGameManager = Global.main_game
	var candidates := 64
	for row: Array in battle.zombie_manager.all_zombies_2d:
		candidates += row.size() * 3
	var hit_areas := battle.get_world_2d().direct_space_state.intersect_shape(query, candidates)
	var hit_nodes: Array[Node] = []
	var damage := roundi(bomb.bomb_value * power)
	SoundManager.play_character_SFX(bomb.bomb_sfx)
	for hit: Dictionary in hit_areas:
		var collider := hit.collider as Area2D
		if not is_instance_valid(collider) or not collider.monitorable:
			continue
		var target := collider.owner
		if not is_instance_valid(target) or target in hit_nodes:
			continue
		hit_nodes.append(target)
		if target is Zombie000Base and not target.is_death and not target.is_hypno \
			and target.curr_be_attack_status & bomb.can_attack_zombie_status \
			and absi(target.lane - lane) <= bomb.bomb_lane:
			target.be_bomb(damage, bomb.is_cherry_bomb)
		elif target is Ladder and absi(target.lane - lane) <= bomb.bomb_lane:
			target.ladder_death()
	play_bomb_effect(bomb, origin)
	original.free()


func play_bomb_effect(bomb: Node2D, origin: Vector2) -> void:
	var effect := bomb.get_node(^"BombEffect") as BombEffectBase
	for part: Node in effect.find_children("*", "", true, false):
		part.owner = null
	effect.owner = null
	bomb.remove_child(effect)
	var battle: MainGameManager = Global.main_game
	effect.position += battle.to_local(origin)
	battle.add_child(effect)
	effect.activate_bomb_effect()


func prepare_projectile(type: int, params: Dictionary, first: bool) -> Dictionary:
	if type != 16 or plant is Plant048CobCannon:
		native_type = type
	var data := {"count": {}, "execute": false, "source": weakref(self)}
	var counts: Dictionary = data.count
	var cannon_aim: Variant = params.get(ATTR.EnemyGloPos) if type == BULLET.Bullet016CobCannon else null
	var target: Zombie000Base = params.get(ATTR.Enemy) as Zombie000Base
	if not active_target(target):
		for candidate: Zombie000Base in zombies_in_lane(plant.lane):
			if active_target(candidate) and candidate.global_position.x >= plant.global_position.x:
				if target == null or candidate.global_position.x < target.global_position.x:
					target = candidate
	if plant.graft_count(44) > 0 and not active_target(target):
		target = tracking_target(plant.global_position, int(params.get(ATTR.CanAttackZombieState, 1)))
	if active_target(target):
		params[ATTR.Enemy] = target
		params[ATTR.EnemyGloPos] = target.global_position
	if first:
		attacks += 1
	var doubles := 0
	var cannon_bursts := 0
	for graft: Dictionary in grafts:
		var id := int(graft.id)
		counts[id] = int(counts.get(id, 0)) + 1
		match id:
			7, 8, 19:
				if not first or not ready_copy(graft, id) or (id == 7 and data.execute):
					continue
				start_cooldown(graft)
				match id:
					7: data.execute = true
					8: doubles += 1
					19:
						for row in [-1, 0, 1]:
							fire(1, Vector2.RIGHT, row, 0.0, true, null, true, SHOT_DELAY, params)
			14:
				if RoguelikeRun.rng.randf() < 0.50:
					fire(BULLET.Bullet003Puff, params.get(ATTR.Direction, Vector2.RIGHT), 0, 0.0, true, target, false, SHOT_DELAY)
			1, 6, 33, 40, 45:
				if first and RoguelikeRun.rng.randf() < GRAFTS.ADD_ON_CHANCE:
					fire(SHOT_ADD_ONS[id], params.get(ATTR.Direction, Vector2.RIGHT), 0, 0.0, true, target, false, SHOT_DELAY)
			41:
				if first and RoguelikeRun.rng.randf() < GRAFTS.GATLING_CHANCE:
					if type == BULLET.Bullet016CobCannon:
						cannon_bursts += 1
					else:
						launch_gatling(type, params)
			42:
				if first:
					launch_sun_shot(params)
			48:
				if RoguelikeRun.rng.randf() < GRAFTS.MINI_COB_CHANCE:
					var origin: Vector2 = Global.main_game.bullets.to_global(params[ATTR.Position])
					var destination: Vector2 = params.get(ATTR.EnemyGloPos, origin + Vector2(params.get(ATTR.Direction, Vector2.RIGHT)) * 240.0)
					var lane := target.lane if active_target(target) else plant.lane
					if cannon_aim != null:
						destination = cannon_aim
						lane = nearest_lane(destination)
					schedule_follow_up(spawn_mini_bomb.bind(origin, destination, lane, plant.graft_count(44)))
	params[ATTR.GraftHit] = data
	if active_target(target) and counts.has(35) and RoguelikeRun.rng.randf() < minf(1.0, 0.25 * counts[35]):
		type = 11
		params[ATTR.Enemy] = target
		params[ATTR.EnemyGloPos] = target.global_position
	return {"type": type, "duplicates": doubles, "cannon_bursts": cannon_bursts}


func native_projectile(type: int, params: Dictionary, first: bool) -> Bullet000NormBase:
	var prepared := prepare_projectile(type, params, first)
	type = prepared.type
	for index in int(prepared.duplicates):
		var extra := params.duplicate()
		extra[ATTR.GraftHit] = passive_hit_data()
		extra[ATTR.Position] = Vector2(extra[ATTR.Position]) - Vector2(extra.get(ATTR.Direction, Vector2.RIGHT)) * (12.0 * (index + 1))
		schedule_follow_up(release_shot.bind(type, extra, plant.graft_count(44) > 0))
	var projectile := spawn_bullet(type, params)
	if plant.graft_count(44) > 0:
		enable_tracking(projectile, params.get(ATTR.Enemy) as Zombie000Base)
	return projectile


static func spawn_cannon(origin: Vector2, destination: Vector2, lane: int, graft_hit: Dictionary, power: float) -> void:
	var scene: PackedScene = Global.bullet_registry.get_bullet_scenes(16)
	var shell := scene.instantiate() as Bullet016CobCannon
	var battle: MainGameManager = Global.main_game
	shell.init_lob(origin, destination, lane, 0)
	shell.position = battle.bullets.to_local(destination)
	shell.expedition_plant_power = power
	shell.graft_hit = graft_hit
	battle.bullets.add_child(shell)


func launch_cannon_burst(origin: Vector2, destination: Vector2, count: int) -> void:
	var gap := maxf(0.1, 0.12 / plant.behavior_speed())
	for index in count * 3:
		schedule_follow_up(spawn_cannon.bind(origin, destination, plant.lane, passive_hit_data(), plant_attack_power()),
			SHOT_DELAY + gap * index)


func modify_cannon(shell: Bullet016CobCannon, origin: Vector2, destination: Vector2) -> bool:
	var params: Dictionary[Bullet000NormBase.E_InitParasAttr, Variant] = {
		ATTR.BulletLane: plant.lane, ATTR.Position: Global.main_game.bullets.to_local(origin),
		ATTR.PlantPower: plant_attack_power(), ATTR.Direction: Vector2.RIGHT, ATTR.EnemyGloPos: destination,
	}
	var prepared := prepare_projectile(16, params, true)
	for index in int(prepared.duplicates):
		schedule_follow_up(spawn_cannon.bind(origin - Vector2((index + 1) * 14.0, 0), destination, plant.lane,
			passive_hit_data(), plant_attack_power()))
	if prepared.cannon_bursts > 0:
		launch_cannon_burst(origin, destination, prepared.cannon_bursts)
	if prepared.type == 11:
		spawn_bullet(11, params)
		return false
	shell.graft_hit = params[ATTR.GraftHit]
	if plant.graft_count(44) > 0:
		var target := tracking_target(destination, 1)
		if is_instance_valid(target):
			shell.graft_tracking_target = weakref(target)
	return true


func ready_push_count() -> int:
	var count := 0
	for graft: Dictionary in grafts:
		if ready_copy(graft, 28):
			start_cooldown(graft)
			count += 1
	return count


static func apply_hit(data: Dictionary, zombie: Zombie000Base) -> bool:
	var counts: Dictionary = data.count
	if data.execute and zombie.hp_component.get_all_hp() < 1200:
		data.execute = false
		zombie.be_chomper_eat(zombie.hp_component.get_all_hp())
		return true
	if counts.has(28):
		var shooter: Node = data.source.get_ref()
		if is_instance_valid(shooter):
			var distance: float = shooter.plant.plant_cell.size.x * 0.1 * shooter.ready_push_count()
			if distance > 0.0:
				zombie.move_component.push_back(distance)
	if counts.has(20) and zombie.is_swimming \
			and RoguelikeRun.rng.randf() < minf(1.0, 0.10 * counts[20]):
		if not zombie.has_meta(&"graft_grabbed"):
			zombie.set_meta(&"graft_grabbed", true)
			grab_zombie.call_deferred(zombie)
		return true
	return false


static func armor_factor(count: int) -> float:
	return 1.0 + GRAFTS.ARMOR_BONUS * count


static func trigger_gloom(copies: int, position: Vector2, lane: int, tracking_copies := 0) -> void:
	if copies <= 0 or not RoguelikeRun.battle_actions_running():
		return
	var game: MainGameManager = Global.main_game
	var rows := game.zombie_manager.all_zombies_2d
	var radius: float = game.plant_cell_manager.all_plant_cells[lane][0].size.x * 1.5
	var damage := roundi(Plant043GloomShroom.DAMAGE_PER_PULSE * GRAFTS.GLOOM_POWER * copies * GRAFTS.tracking_damage_factor(tracking_copies))
	show_gloom_burst(game, position)
	for row in range(maxi(0, lane - 1), mini(rows.size(), lane + 2)):
		for other: Zombie000Base in rows[row].duplicate():
			if valid_tracking_target(other, 1) and absf(other.global_position.x - position.x) <= radius:
				other.be_attacked_bullet(damage, BulletRegistry.AttackMode.Penetration)


static func show_gloom_burst(game: MainGameManager, center: Vector2) -> void:
	var pulse := Node2D.new()
	game.bullets.add_child(pulse)
	pulse.global_position = center + Vector2(0, -34)
	pulse.z_index = 800
	var fade := pulse.create_tween().set_parallel()
	for index in 8:
		var puff := Sprite2D.new()
		puff.texture = GLOOM_PUFF
		puff.scale = Vector2.ONE * 0.65
		puff.modulate = Color(0.86, 0.59, 0.92, 0.62)
		pulse.add_child(puff)
		var direction := Vector2.RIGHT.rotated(TAU * index / 8.0)
		fade.tween_property(puff, "position", direction * Vector2(70, 44), 0.30)
		fade.tween_property(puff, "modulate:a", 0.0, 0.30)
	fade.chain().tween_callback(pulse.queue_free)


static func nearest_lane(destination: Vector2) -> int:
	var rows: Array = Global.main_game.plant_cell_manager.all_plant_cells
	var lane := 0
	var nearest := INF
	for row: Array in rows:
		for cell: PlantCell in row:
			var distance := cell.get_global_rect().get_center().distance_squared_to(destination)
			if distance < nearest:
				nearest = distance
				lane = int(cell.row_col.x)
	return lane


static func spawn_mini_bomb(origin: Vector2, destination: Vector2, lane: int, tracking_copies: int) -> void:
	if not RoguelikeRun.battle_actions_running():
		return
	var battle: MainGameManager = Global.main_game
	var shell: Bullet016CobCannon = Global.bullet_registry.get_bullet_scenes(BULLET.Bullet016CobCannon).instantiate()
	shell.init_lob(origin, destination, lane, 0)
	shell.is_graft_mini = true
	shell.expedition_plant_power = GRAFTS.MINI_COB_POWER * GRAFTS.tracking_damage_factor(tracking_copies)
	shell.position = battle.bullets.to_local(destination)
	battle.bullets.add_child(shell)


static func grab_zombie(zombie: Zombie000Base) -> void:
	if not is_instance_valid(zombie) or zombie.is_death:
		return
	var scene: PackedScene = Global.character_registry.get_plant_info(20, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var original := scene.instantiate()
	var grap := original.get_node("GrapComponent") as GrapComponent
	for child: Node in grap.find_children("*", "", true, false):
		child.owner = null
	grap.owner = null
	original.remove_child(grap)
	original.free()
	zombie.add_child(grap)
	grap.activate_it_to_grap_zombie(zombie)
