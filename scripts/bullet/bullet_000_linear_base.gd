extends Bullet000NormBase
class_name BulletLinear000Base

const BULLET_FROM_ZOMBIE := 1 << 7
const PLANT_HURT_BOX_REAL := 1 << 8
const WORLD := 1 << 0
const REFLECTABLE_PEAS := [
	BulletRegistry.BulletType.Bullet001Pea,
	BulletRegistry.BulletType.Bullet002PeaSnow,
	BulletRegistry.BulletType.Bullet006PeaFire,
]
## 直线移动子弹基类

## 线性移动组件
@onready var movement_component: BulletMovementLinear = $MovementComponent

## 对僵尸敌人造成伤害,直线类子弹重写
func _attack_zombie(zombie:Zombie000Base):
	## 从后面攻击僵尸的子弹，正常伤害类型子弹攻击类型修改为真实
	if direction.x < 0 and bullet_mode ==BulletRegistry.AttackMode.Norm:
		## 攻击敌人
		hit_zombie(zombie, damage_to_zombie(), BulletRegistry.AttackMode.Real, trigger_be_attack_sfx)
	else:
		## 攻击敌人
		hit_zombie(zombie, damage_to_zombie(), bullet_mode, trigger_be_attack_sfx)


func attack_once(enemy: Character000Base) -> void:
	if enemy is Zombie000Base and can_be_reflected_by(enemy):
		_attack_zombie(enemy)
		reflect_from_screen_door(enemy)
		return
	super(enemy)


func can_be_reflected_by(zombie: Zombie000Base) -> bool:
	return bullet_camp == CharacterRegistry.CharacterType.Plant and bullet_type in REFLECTABLE_PEAS \
		and not is_queued_for_deletion() and direction.x > 0.0 \
		and zombie.zombie_type == CharacterRegistry.ZombieType.Z007ScreenDoor \
		and not zombie.is_death and not zombie.is_hypno and zombie.hp_component.curr_hp_armor2 > 0


func reflect_from_screen_door(zombie: Zombie000Base) -> void:
	bullet_camp = CharacterRegistry.CharacterType.Zombie
	direction = Vector2.LEFT
	body.rotation = direction.angle()
	start_pos = global_position
	lane = zombie.lane
	is_activate_lane = true
	is_can_up = false
	max_attack_num = 1
	curr_attack_num = 0
	attack_value = roundi(attack_value * expedition_plant_power)
	graft_hit = {}
	graft_targets.clear()
	var tracking := get_node_or_null(^"GraftTrackingFlight")
	if is_instance_valid(tracking):
		tracking.set_physics_process(false)
		tracking.queue_free()
		set_physics_process(true)
		area_2d_attack.set_deferred("monitoring", true)
	area_2d_attack.set_deferred("collision_layer", BULLET_FROM_ZOMBIE)
	area_2d_attack.set_deferred("collision_mask", WORLD | PLANT_HURT_BOX_REAL)
	SoundManager.play_bullet_attack_SFX(type_bullet_SFX)


func _physics_process(delta: float) -> void:
	## 调用移动组件控制移动
	movement_component.physics_process_bullet_move(delta)

	## 移动超过最大距离后销毁，部分子弹有限制
	if global_position.distance_to(start_pos) > max_distance:
		queue_free()

## 改变y位置(三线调用)
func change_y(target_y:float):
	var tween = create_tween()
	var start_y = global_position.y
	tween.tween_method(func(y):
		global_position.y = y,
		start_y,
		target_y,
		0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## 子弹与敌人碰撞,直线子弹检测是否有斜面,判断是否与斜面碰撞
func _on_area_2d_attack_area_entered(area: Area2D) -> void:
	## 线性子弹判断是否攻击到斜坡,非穿透子弹
	if area.owner is Slope:
		#if bullet_mode !=BulletRegistry.AttackMode.Penetration:
		var slope:Slope = area.owner
		## 如果方向与斜面法向量夹角小于90度
		if direction.dot(slope.normal_vector_slope) < 0:
			attack_once(null)
		return
	elif area.owner is Character000Base:
		#print("碰撞到角色")
		super(area)

## 直线子弹先对壳类进行攻击
func get_first_be_hit_plant_in_cell(plant:Plant000Base)->Plant000Base:
	## shell
	if is_instance_valid(plant.plant_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Shell]):
		return plant.plant_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Shell]
	elif is_instance_valid(plant.plant_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Norm]):
		return plant.plant_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Norm]
	elif is_instance_valid(plant.plant_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Down]):
		return plant.plant_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Down]
	else:
		printerr("当前植物格子没有检测到可以攻击的植物")
		return null
