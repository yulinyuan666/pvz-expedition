extends Bullet000Base
class_name Bullet000NormBase

@onready var area_2d_attack: Area2D = $Area2DAttack

## 子弹击中特效
@onready var bullet_effect: BulletEffect000Base = $BulletEffect
## 子弹基类
@export_group("子弹基础属性")
## 子弹是否旋转
@export var is_rotate := false
## 最大攻击次数(-1表示可以无限攻击)
@export var max_attack_num:=1
## 当前攻击次数
var curr_attack_num:=0
## 子弹伤害
@export var attack_value := 20
## 子弹默认移动速度
@export var speed: float = 300.0
## 子弹默认移动方向
@export var direction: Vector2 = Vector2.RIGHT
## 子弹伤害模式：普通，穿透，真实
@export var bullet_mode : BulletRegistry.AttackMode
## 子弹移动离出生点最大距离，超过自动销毁
@export var max_distance := 2000.0
## 子弹初始位置
var start_pos: Vector2
## 默认是否激活行属性，激活后只能攻击本行的僵尸
@export var default_is_activate_lane:=true
var is_activate_lane:bool
## 子弹行属性
var lane :int = -1
@export_subgroup("子弹音效相关")
## 是否触发受击音效(火焰豌豆就不触发)
@export var trigger_be_attack_sfx := true
## 子弹本身音效
@export var type_bullet_SFX :SoundManagerClass.TypeBulletSFX =  SoundManagerClass.TypeBulletSFX.Pea


@export_group("子弹攻击相关")
## 可以攻击的敌人状态
@export_flags("1 正常", "2 悬浮", "4 地刺", "8 低矮植物") var can_attack_plant_status:int = 1
@export_flags("1 正常", "2 跳跃", "4 水下", "8 空中", "16 地下") var can_attack_zombie_status:int = 1

@export_group("子弹升级相关")
## 是否可以升级子弹
@export var is_can_up:=false


func _ready() -> void:
	body.rotation = direction.angle()

	if is_rotate:
		var tween = create_tween()
		tween.set_loops()
		tween.tween_property(body, "rotation", TAU, 1.0).as_relative()

## 子弹初始化参数种类
enum E_InitParasAttr{
	IsActivateLane,		## 是否激活行属性
	BulletLane, 		## 子弹所在行
	Position,			## 子弹起始位置
	Direction,			## 子弹起始方向
	CanAttackPlantState,	## 子弹可以攻击的敌人(植物)状态
	CanAttackZombieState,	## 子弹可以攻击的敌人(僵尸)状态

	## 抛物线子弹\追踪子弹额外属性
	Enemy,				## 子弹选中的敌人
	EnemyGloPos,		## 敌人位置(发射子弹时敌人若已经消失,抛物线依旧可以攻击)
	VisualLaunchOffset,
	PlantPower,
	SourcePlant,
	SourceWasFleeting,
	GraftHit,
	SunDrop,
}

var expedition_plant_power := 1.0
var expedition_source_plant := 0
var expedition_from_fleeting := false
var graft_hit: Dictionary = {}
var graft_sun_drop := 0
var graft_targets: Dictionary = {}

## 初始化子弹属性
func init_bullet(bullet_paras:Dictionary):
	expedition_plant_power = bullet_paras.get(E_InitParasAttr.PlantPower, 1.0)
	expedition_source_plant = bullet_paras.get(E_InitParasAttr.SourcePlant, 0)
	expedition_from_fleeting = bullet_paras.get(E_InitParasAttr.SourceWasFleeting, false)
	graft_hit = bullet_paras.get(E_InitParasAttr.GraftHit, {})
	graft_sun_drop = bullet_paras.get(E_InitParasAttr.SunDrop, 0)
	if not graft_hit.is_empty() and max_attack_num > 0:
		max_attack_num += int(graft_hit.count.get(27, 0))
	## 子弹行
	self.is_activate_lane = bullet_paras.get(E_InitParasAttr.IsActivateLane, default_is_activate_lane)
	self.lane = bullet_paras.get(E_InitParasAttr.BulletLane, -1)
	z_index = self.lane * 50 + 45

	self.start_pos = bullet_paras.get(E_InitParasAttr.Position, Vector2.ZERO)
	position = self.start_pos

	self.direction = bullet_paras.get(E_InitParasAttr.Direction, Vector2.RIGHT)
	self.can_attack_plant_status = bullet_paras.get(E_InitParasAttr.CanAttackPlantState, can_attack_plant_status)
	self.can_attack_zombie_status = bullet_paras.get(E_InitParasAttr.CanAttackZombieState, can_attack_zombie_status)


## 获取子弹属性
func get_bullet_paras()->Dictionary[E_InitParasAttr,Variant]:
	return {
		E_InitParasAttr.IsActivateLane : self.is_activate_lane,
		E_InitParasAttr.BulletLane : self.lane,
		E_InitParasAttr.Position : position,
		E_InitParasAttr.PlantPower : expedition_plant_power,
		E_InitParasAttr.SourcePlant : expedition_source_plant,
		E_InitParasAttr.SourceWasFleeting : expedition_from_fleeting,
		E_InitParasAttr.GraftHit : graft_hit,
		E_InitParasAttr.SunDrop : graft_sun_drop,
		E_InitParasAttr.Direction : self.direction,
		E_InitParasAttr.CanAttackPlantState : self.can_attack_plant_status,
		E_InitParasAttr.CanAttackZombieState : self.can_attack_zombie_status,
	}

## 子弹与敌人碰撞
func _on_area_2d_attack_area_entered(area: Area2D) -> void:
	var enemy:Character000Base = area.owner
	## TODO:攻击植物子弹
	if enemy is Plant000Base:
		## 子弹阵营为植物
		if bullet_camp == CharacterRegistry.CharacterType.Plant:
			return
		if not enemy.curr_be_attack_status & can_attack_plant_status:
			return
	elif enemy is Zombie000Base:
		## 子弹阵营为植物
		if bullet_camp == CharacterRegistry.CharacterType.Zombie:
			return
		## 如果不是可攻击状态敌人
		if not enemy.curr_be_attack_status & can_attack_zombie_status:
			#print("敌人状态：", enemy.curr_be_attack_status, "可以攻击敌人状态：", can_attack_zombie_status)
			return
	else:
		push_error("敌人不是植物,不是僵尸")
	## 子弹没有攻击次数
	if max_attack_num != -1 and curr_attack_num >= max_attack_num:
		return

	## 如果子弹有行属性
	if is_activate_lane:
		if enemy.occupies_lane(lane):
			attack_once(enemy)
	else:
		attack_once(enemy)


## 对敌人造成伤害
func _attack_enemy(enemy:Character000Base):
	if enemy is Zombie000Base:
		_attack_zombie(enemy)
	elif enemy is Plant000Base:
		_attack_plant(enemy)

## 对僵尸敌人造成伤害,直线类子弹重写
func _attack_zombie(zombie:Zombie000Base):
	var butter_hit := bullet_type == BulletRegistry.BulletType.Bullet011Butter and not zombie.is_death and not zombie.is_hypno
	var position_before_hit := zombie.global_position
	hit_zombie(zombie, damage_to_zombie(), bullet_mode, trigger_be_attack_sfx)
	if butter_hit:
		RoguelikeRun.on_butter_hit(position_before_hit)


func hit_zombie(zombie: Zombie000Base, damage: int, mode: BulletRegistry.AttackMode, hit_sfx: bool) -> void:
	if zombie.immune_to_ash_source(expedition_source_plant, expedition_from_fleeting):
		return
	var was_enemy := not zombie.is_death and not zombie.is_hypno
	if was_enemy and not graft_hit.is_empty() and Plant000Base.GraftCombat.apply_hit(graft_hit, zombie):
		return
	var before := 0
	var at := zombie.global_position
	if was_enemy and damage > 0 and expedition_source_plant > 0 and RoguelikeRun.in_battle():
		before = zombie.hp_component.get_all_hp()
		RoguelikeRun.PultModifiers.before_hit(expedition_source_plant, zombie)
	var armor := 1.0
	var graft_counts: Dictionary = graft_hit.get("count", {})
	if was_enemy:
		armor = Plant000Base.GraftCombat.armor_factor(graft_counts.get(46, 0))
		if not graft_hit.is_empty():
			before = zombie.hp_component.get_all_hp()
		if graft_sun_drop > 0 and RoguelikeRun.battle_actions_running():
			RoguelikeRun.spawn_sun_drops([graft_sun_drop], at, false)
	zombie.be_attacked_bullet(damage, mode, true, hit_sfx, armor)
	if before > 0 and before > zombie.hp_component.get_all_hp():
		Plant000Base.GraftCombat.trigger_gloom(graft_counts.get(43, 0), at, zombie.lane, graft_counts.get(44, 0))
	if before > 0 and expedition_source_plant > 0:
		RoguelikeRun.PultModifiers.after_hit(expedition_source_plant, at,
			before - zombie.hp_component.get_all_hp(), expedition_from_fleeting)


func show_graft_sun() -> void:
	var sprite := body.get_node_or_null("BulletBody") as Sprite2D
	if sprite != null:
		sprite.texture = preload("res://assets/reanim/Sun1.png")
		sprite.scale = Vector2.ONE * 0.42
		var rays := Sprite2D.new()
		rays.texture = preload("res://assets/reanim/Sun2.png")
		rays.scale = Vector2.ONE * 0.52
		rays.show_behind_parent = true
		body.add_child(rays)


func damage_to_zombie(base_damage := -1) -> int:
	if graft_sun_drop > 0:
		return attack_value
	var damage := (attack_value if base_damage < 0 else base_damage) * expedition_plant_power
	if RoguelikeRun.has_battle_modifier("z_projectile"):
		damage *= 1.3
	if RoguelikeRun.has_battle_modifier("z_spore"):
		var source := scene_file_path.get_file()
		if source.begins_with("bullet_003") or source.begins_with("bullet_004") or source.begins_with("bullet_005"):
			damage *= 1.35
	return roundi(damage)


## 对植物敌人造成伤害
func _attack_plant(plant:Plant000Base):
	plant = get_first_be_hit_plant_in_cell(plant)
	if not is_instance_valid(plant) or (bullet_type == BulletRegistry.BulletType.Bullet013Basketball and plant.graft_count(38) > 0):
		return
	## 攻击敌人
	plant.be_attacked_bullet(attack_value, bullet_mode, true, trigger_be_attack_sfx)


## 直线子弹先对壳类进行攻击
## 抛物线子弹先对Norm进行攻击
func get_first_be_hit_plant_in_cell(plant:Plant000Base)->Plant000Base:
	return plant

## 攻击一次
func attack_once(enemy:Character000Base):
	if is_instance_valid(enemy) and not graft_hit.is_empty() and graft_hit.count.has(27):
		if graft_targets.has(enemy.get_instance_id()):
			return
		graft_targets[enemy.get_instance_id()] = true
	curr_attack_num += 1
	if max_attack_num != -1 and curr_attack_num > max_attack_num:
		return
	## 对敌人造成伤害
	_attack_enemy(enemy)
	## 是否有音效
	if type_bullet_SFX != SoundManagerClass.TypeBulletSFX.Null:
		SoundManager.play_bullet_attack_SFX(type_bullet_SFX)
	## 如果有子弹特效
	if is_instance_valid(bullet_effect) and bullet_effect.is_bullet_effect:
		var effect := bullet_effect
		if max_attack_num == -1 or curr_attack_num < max_attack_num:
			effect = bullet_effect.duplicate() as BulletEffect000Base
			add_child(effect)
			effect.owner = self
			effect.transform = bullet_effect.transform
		if enemy is Character000Base:
			effect.global_position.x = enemy.hurt_box_component.global_position.x
		effect.activate_bullet_effect()

	## 判断是否进入删除队列
	if max_attack_num != -1 and curr_attack_num >= max_attack_num:
		queue_free()
