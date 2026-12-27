extends Plant000Base
class_name Plant007Chomper

@onready var detect_component: DetectComponent = $DetectComponent

## 咀嚼时间计时器
@onready var chew_timer: Timer = $ChewTimer
## 啃咬伤害
@export var eat_attack:int = 1800
## 咀嚼时间
@export var eat_CD :float = 5

@export_group("动画状态")
## 是否啃咬
@export var is_bite := false
## 是否咀嚼
@export var is_chewing = false
var digested_health := 0


func ready_norm() -> void:
	super()
	## 咀嚼计时器
	chew_timer.wait_time = eat_CD

func ready_norm_signal_connect():
	super()
	signal_update_speed.connect(owner_update_speed)
	detect_component.signal_can_attack.connect(change_is_attack.bind(true))

## 速度改变
func owner_update_speed(speed_product:float):
	update_behavior_timer(chew_timer, eat_CD, speed_product)

## 改变是否正在攻击,即攻击范围内是否有敌人
func change_is_attack(is_attack:bool):
	if is_attack:
		## 不在咀嚼状态,并且不在啃咬状态
		if not is_chewing and not is_bite:
			is_bite = true

## 咀嚼完成
func _on_chew_timer_timeout() -> void:
	is_chewing = false
	if digested_health > 0 and RoguelikeRun.battle_actions_running() and RoguelikeRun.has_battle_modifier("utility_chomper_sun"):
		var suns: Array[int] = []
		suns.resize(floori(digested_health / 200.0))
		suns.fill(25)
		RoguelikeRun.spawn_sun_drops(suns, global_position, false)
	digested_health = 0
#endregion

#region 动画轨道调用
## 吞咽动画结束
func swallow_end():
	if is_instance_valid(detect_component.enemy_can_be_attacked):
		is_bite = true

## 啃咬动画结束
func bite_end():
	is_bite = false
	## 如果没有啃咬到僵尸
	if not is_chewing:
		if is_instance_valid(detect_component.enemy_can_be_attacked):
			is_bite = true
#endregion

func _eat_zombie() -> void:
	SoundManager.play_character_SFX(&"BigChomp")
	var first := detect_component.enemy_can_be_attacked as Zombie000Base
	if not is_instance_valid(first):
		return
	graft_contact_attack(first)
	var targets: Array[Zombie000Base] = [first]
	if RoguelikeRun.has_battle_modifier("utility_chomper_reach"):
		var column := RoguelikeRun.CombatModifiers.zombie_col(first)
		for enemy in detect_component.get_all_enemy_can_be_attacked():
			if targets.size() >= 3:
				break
			if enemy is Zombie000Base and enemy != first and not enemy.is_death and not enemy.is_hypno \
					and RoguelikeRun.CombatModifiers.zombie_col(enemy) == column:
				targets.append(enemy)
	for zombie in targets:
		var was_enemy := not zombie.is_death and not zombie.is_hypno
		var health: int = zombie.hp_component.get_all_hp()
		var impact := zombie.global_position
		zombie.be_chomper_eat(roundi(eat_attack * RoguelikeRun.CombatModifiers.plant_attack_factor(self)), GraftCombat.armor_factor(graft_count(46)))
		if was_enemy and zombie.hp_component.get_all_hp() < health:
			GraftCombat.trigger_gloom(graft_count(43), impact, zombie.lane)
		if was_enemy and zombie.is_death:
			digested_health += health
	chew_timer.start()
	is_chewing = true
