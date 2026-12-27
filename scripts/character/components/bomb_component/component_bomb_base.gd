extends ComponentNormBase
class_name BombComponentBase

## 爆炸检测区域,部分爆炸组件(火爆辣椒\寒冰菇)没有
## 爆炸检测区域检测敌人的受击检测框而不是受击真实框,角色移动y时,更新爆炸组件位置,更新检测框位置
@onready var area_2d_bomb: Area2D = get_node_or_null("Area2DBomb")

## 爆炸的行范围，-1 表示所有行，0表示当前行，1表示包含上下一行
@export var bomb_lane:int=-1
## 爆炸伤害
@export var bomb_value:int = 1800
## 是否为灰烬炸弹（非土豆雷）
@export var is_cherry_bomb:= true
## 死亡时是否自动引爆
@export var is_auto_bomb_in_death:bool = true
## 已经爆炸过，植物死亡时检测是否爆炸过，若没有且死亡时爆炸，则爆炸
var is_bomb:= false
var killed_positions: Array[Vector2] = []
@export_group("攻击范围")
## 可以攻击的敌人状态
@export_flags("1 正常", "2 悬浮", "4 地刺", "8 低矮") var can_attack_plant_status:int = 15
@export_flags("1 正常", "2 跳跃", "4 水下", "8 空中", "16 地下", "32 跳入泳池") var can_attack_zombie_status:int = 1

@export_group("爆炸音效")
## 攻击音效名字
@export var bomb_sfx:StringName = &"CherryBomb"

## 爆炸一次信号,毁灭菇使用
signal signal_bomb_once

## 死亡时判断是否爆炸过
func judge_death_bomb():
	if is_enabling and not is_bomb and is_auto_bomb_in_death:
		bomb_once()

## 爆炸一次
func bomb_once():
	## 可以爆炸并且还没爆炸
	if is_enabling and not is_bomb:
		is_bomb = true
		var source := 0
		var from_fleeting := false
		var is_cannon_shell: bool = owner is Bullet016CobCannon and not owner.is_cherry_lob and not owner.is_graft_mini
		if owner is Plant000Base:
			source = owner.plant_type
			from_fleeting = owner.is_from_fleeting_card
			RoguelikeRun.on_plant_ability(owner)
			if owner.plant_type in [3, 16, 21]:
				RoguelikeRun.CombatModifiers.ash_harden(affects_ash_plant)
		elif owner is Bullet016CobCannon:
			source = owner.expedition_source_type
			if source == CharacterRegistry.PlantType.P048CobCannon:
				RoguelikeRun.CombatModifiers.ash_harden(affects_ash_plant)
		_play_bome_sfx()
		_start_bomb_fx()
		_bomb_all_enemy()
		if RoguelikeRun.in_battle():
			RoguelikeRun.ash_modifiers.on_impact(source, killed_positions, from_fleeting, is_cannon_shell)
		signal_bomb_once.emit()


func affects_ash_plant(plant: Plant000Base) -> bool:
	if owner is Plant000Base:
		var radius := 0 if owner.plant_type == CharacterRegistry.PlantType.P021Jalapeno else bomb_lane
		if radius >= 0 and absi(plant.lane - owner.lane) > radius:
			return false
	if not is_instance_valid(area_2d_bomb) or area_2d_bomb.get_overlapping_areas().any(func(hit): return hit.owner == plant):
		return true
	var shape := area_2d_bomb.get_node_or_null("CollisionShape2D") as CollisionShape2D
	return shape != null and shape.shape != null and shape.shape.get_rect().has_point(shape.to_local(plant.global_position))


func hit_zombie(zombie: Zombie000Base, damage: int, ash_visual: bool) -> void:
	if owner is Plant000Base and zombie.immune_to_ash_source(owner.plant_type, owner.is_from_fleeting_card):
		return
	if owner is Bullet016CobCannon and zombie.immune_to_ash_source(owner.expedition_source_type, owner.expedition_from_fleeting):
		return
	var was_enemy := not zombie.is_death and not zombie.is_hypno
	var position_before := zombie.global_position
	var hp_before: int = zombie.hp_component.get_all_hp()
	if was_enemy and owner is Bullet016CobCannon and not owner.graft_hit.is_empty() \
			and Plant000Base.GraftCombat.apply_hit(owner.graft_hit, zombie):
		return
	var armor_copies := 0
	var gloom_copies := 0
	var tracking_copies := 0
	if owner is Bullet016CobCannon:
		var counts: Dictionary = owner.graft_hit.get("count", {})
		armor_copies = counts.get(46, 0)
		gloom_copies = counts.get(43, 0)
		tracking_copies = counts.get(44, 0)
	elif owner is Plant000Base:
		armor_copies = owner.graft_count(46)
		gloom_copies = owner.graft_count(43)
		tracking_copies = owner.graft_count(44)
	zombie.be_bomb(damage, ash_visual, Plant000Base.GraftCombat.armor_factor(armor_copies))
	if was_enemy and hp_before > zombie.hp_component.get_all_hp():
		Plant000Base.GraftCombat.trigger_gloom(gloom_copies, position_before, zombie.lane, tracking_copies)
	if was_enemy:
		if zombie.is_death:
			killed_positions.append(position_before)
		var source: int = owner.expedition_source_type if owner is Bullet016CobCannon else owner.plant_type if owner is Plant000Base else 0
		var from_fleeting: bool = owner.expedition_from_fleeting if owner is Bullet016CobCannon else owner is Plant000Base and owner.is_from_fleeting_card
		RoguelikeRun.PultModifiers.after_hit(source, position_before, hp_before - zombie.hp_component.get_all_hp(), from_fleeting)

## 播放音效
func _play_bome_sfx():
	## 播放音效
	SoundManager.play_character_SFX(bomb_sfx)

## 爆炸特效
func _start_bomb_fx():
	pass

## 炸死所有敌人
func _bomb_all_enemy():
	pass

## 更新爆炸巨剑位置
func update_component_y(move_y:float):
	position.y += move_y
	if is_instance_valid(area_2d_bomb):
		area_2d_bomb.position.y -= move_y
