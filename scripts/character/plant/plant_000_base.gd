extends Character000Base
class_name Plant000Base

const BattleReadout = preload("res://scripts/ui/battle_readout.gd")
const GraftCombat = preload("res://scripts/roguelike/expedition_graft_combat.gd")
const GraftVisual = preload("res://scripts/roguelike/expedition_graft_visual.gd")
const SPEED_SOURCE_LABELS := {
	E_Influence_Speed_Factor.PlantLevel: "植物等级",
	E_Influence_Speed_Factor.ExpeditionSun: "阳光词条",
	E_Influence_Speed_Factor.ExpeditionFamilies: "植物词条与支援",
	E_Influence_Speed_Factor.ExpeditionStance: "观者平静",
	E_Influence_Speed_Factor.ExpeditionPotion: "速度药水",
	E_Influence_Speed_Factor.ExpeditionGraft: "嫁接苗",
	E_Influence_Speed_Factor.ExpeditionInheritedSpeed: "继承速度",
	E_Influence_Speed_Factor.ExpeditionCoffee: "咖啡豆",
	E_Influence_Speed_Factor.ExpeditionFlowerPot: "花盆词条",
	E_Influence_Speed_Factor.RainbowUmbrella: "叶子保护伞",
	E_Influence_Speed_Factor.RainbowSplitPea: "裂荚射手词条",
	E_Influence_Speed_Factor.CactusStack: "仙人掌叠种",
	E_Influence_Speed_Factor.IceDecelerateSpeed: "寒冰减速",
	E_Influence_Speed_Factor.IceFreezeSpeed: "冻结",
	E_Influence_Speed_Factor.Butter: "黄油",
}

@onready var sleep_component: SleepComponent = %SleepComponent
@onready var blink_component: BlinkComponent = %BlinkComponent
## 花园组件
@onready var garden_component: GardenComponent = %GardenComponent

#region 植物类基础属性

@export var plant_type:CharacterRegistry.PlantType
## 植物初始化受击状态（从1[is_norm] 开始）僵尸攻击检测时判断是否可以攻击
@export var init_be_attack_status :E_BeAttackStatusPlant = E_BeAttackStatusPlant.IsNorm
## 是否白天睡觉
@export var is_sleep_in_day:bool = false
## 植物是否可以挂载梯子(Nrom位置植物使用)
@export var is_can_ladder := false
## 植物当前状态，僵尸攻击检测时判断是否可以攻击
var curr_be_attack_status:E_BeAttackStatusPlant = E_BeAttackStatusPlant.IsNorm
## 行和列
var row_col:Vector2i = Vector2i(-1, -1)
## 植物所在格子
var plant_cell:PlantCell
## 植物死亡后是否直接删除
var is_death_free:= true
## 是否为模仿者材质
var is_imitater_material:=false
var behavior_interval_multiplier := 1.0
var expedition_replacement_speed := 0.0
var expedition_speed_from_growth := false
var expedition_level_override := 0
var is_from_fleeting_card := false
var is_from_regular_card := false
var graft_combat: GraftCombat
var inherited_graft_state: Dictionary = {}
var graft_damage_source: Character000Base
var potion_awake := false
var click_wake_timer: Timer
#endregion

#region 植物动画
@export_group("动画状态")
@export var is_sleeping:=false
var coffee_being_applied := false
var speed_readout: BattleReadout
var speed_source_parts: Dictionary = {}
var speed_details: BattleReadout
## 是否在花园水族馆
@export var is_garden_aquarium := false

## 植物梯子状态变化信号
@warning_ignore("unused_signal")
signal signal_ladder_update

#region 角色枚举
## 检测攻击时，根据状态判断是否可以攻击
enum E_BeAttackStatusPlant{
	IsNorm = 1,		## 正常
	IsFloat = 2,	## 悬浮
	IsDown = 4, 	## 地刺
	IsShort = 8,	## 低矮

}
#endregion


#region 花园植物
## 花园初始化数据
var garden_date_init:Dictionary
#endregion


#region 初始化相关
func _ready() -> void:
	super()
	if is_imitater_material:
		plant_imitater_update_body()

	if plant_type == 0:
		push_error(name, "植物类型未赋值")

func init_random_speed():
	if not is_equal_approx(behavior_interval_multiplier, 1.0):
		influence_speed_factors[E_Influence_Speed_Factor.PlantLevel] = 1.0 / behavior_interval_multiplier
	super()

func enter_expedition() -> void:
	if not RoguelikeRun.battle_actions_running() or is_death:
		return
	RoguelikeRun.CombatModifiers.on_entry(self)
	if graft_combat == null and has_meta(RoguelikeRun.Grafts.SNAPSHOT):
		var donors: Array[int] = get_meta(RoguelikeRun.Grafts.SNAPSHOT)
		graft_combat = GraftCombat.new()
		graft_combat.name = &"ExpeditionGraftCombat"
		graft_combat.equip(self, donors, inherited_graft_state)
		inherited_graft_state.clear()
		GraftVisual.attach(self, donors)
	apply_replacement_speed()
	RoguelikeRun.SunPlantModifiers.on_planting(self)


func apply_replacement_speed() -> void:
	if expedition_replacement_speed <= 0.0:
		return
	var desired := expedition_replacement_speed
	expedition_replacement_speed = 0.0
	var current := behavior_speed()
	if not expedition_speed_from_growth:
		desired = maxf(desired, current)
	if not is_equal_approx(current, desired):
		update_speed_factor(1.0 + desired - raw_behavior_speed(), E_Influence_Speed_Factor.ExpeditionInheritedSpeed)


func expedition_level(collection_level: int) -> int:
	var base := expedition_level_override if expedition_level_override > 0 else collection_level
	var level := RoguelikeRun.PultModifiers.effective_level(plant_type, base)
	return level if plant_type in RoguelikeRun.Rules.FIXED_LEVEL_PLANTS else RoguelikeRun.graft_relic_level(level, int(get_meta(RoguelikeRun.Grafts.SNAPSHOT, []).size()))

func update_expedition_level(level: int) -> void:
	var multiplier := RoguelikeRun.Rules.plant_interval_multiplier(expedition_level(level))
	if is_equal_approx(multiplier, behavior_interval_multiplier):
		return
	behavior_interval_multiplier = multiplier
	update_speed_factor(1.0 / multiplier, E_Influence_Speed_Factor.PlantLevel)

func scaled_behavior_interval(base_interval: float) -> float:
	if base_interval <= 0.0 or not RoguelikeRun.in_battle():
		return base_interval
	return maxf(RoguelikeRun.Rules.MIN_BEHAVIOR_INTERVAL, base_interval / maxf(0.0001, behavior_speed()))


func behavior_speed() -> float:
	return maxf(0.01, raw_behavior_speed())


func raw_behavior_speed() -> float:
	var multiplier := 1.0
	var expedition := RoguelikeRun.in_battle()
	for kind in influence_speed_factors:
		if kind == E_Influence_Speed_Factor.InitRandomSpeed:
			continue
		var factor := influence_speed_factors[kind]
		if expedition:
			multiplier += factor - 1.0
		else:
			multiplier *= factor
	return multiplier


func update_speed_factor(value: float, kind: E_Influence_Speed_Factor) -> void:
	if not RoguelikeRun.in_battle():
		super(value, kind)
		return
	influence_speed_factors[kind] = value
	signal_update_speed.emit(behavior_speed())


func update_combined_speed_factor(kind: E_Influence_Speed_Factor, parts: Dictionary) -> void:
	var speed := 1.0
	for bonus: float in parts.values():
		speed += bonus
	if speed_source_parts.get(kind, {}) == parts and is_equal_approx(influence_speed_factors.get(kind, 1.0), speed):
		return
	speed_source_parts[kind] = parts
	if not is_equal_approx(influence_speed_factors.get(kind, 1.0), speed):
		update_speed_factor(speed, kind)
	elif is_instance_valid(speed_details) and speed_details.visible:
		update_speed_readout(speed)


func show_speed_readout() -> void:
	if is_instance_valid(speed_details):
		speed_details.hide()
	if speed_readout == null:
		speed_readout = BattleReadout.new()
		speed_readout.name = "SpeedReadout"
		speed_readout.z_as_relative = false
		speed_readout.z_index = 740
		speed_readout.position = Vector2(-40, -60)
		speed_readout.size = Vector2(80, 24)
		add_child(speed_readout)
		signal_character_death.connect(speed_readout.hide)
		if not signal_update_speed.is_connected(update_speed_readout):
			signal_update_speed.connect(update_speed_readout)
	update_speed_readout(0.0)
	speed_readout.reveal()


func format_speed_number(value: float, precision: int) -> String:
	var display := String.num(value, precision)
	if "." in display:
		while display.ends_with("0"):
			display = display.trim_suffix("0")
		display = display.trim_suffix(".")
	return display


func update_speed_readout(_speed: float) -> void:
	if is_instance_valid(speed_readout):
		var display_speed := format_speed_number(behavior_speed(), 3)
		speed_readout.text = "×" + display_speed if RoguelikeRun.in_battle() else display_speed
	if is_instance_valid(speed_details) and speed_details.visible:
		speed_details.text = speed_details_text()
		place_speed_details.call_deferred()


func speed_details_text() -> String:
	var lines := PackedStringArray(["速度　×" + format_speed_number(behavior_speed(), 3)])
	var raw_speed := 1.0
	for kind: E_Influence_Speed_Factor in influence_speed_factors:
		if kind == E_Influence_Speed_Factor.InitRandomSpeed:
			continue
		var change := influence_speed_factors[kind] - 1.0
		raw_speed += change
		var title: String = SPEED_SOURCE_LABELS.get(kind, "其他效果")
		var parts: Dictionary = speed_source_parts.get(kind, {title: change})
		for name: String in parts:
			var amount: float = parts[name]
			if not is_zero_approx(amount):
				lines.append("%s　%s%s%%" % [name, "+" if amount > 0.0 else "−", format_speed_number(absf(amount) * 100.0, 2)])
	if raw_speed < 0.01:
		lines.append("最低速度　×0.01")
	if lines.size() == 1:
		lines.append("基础速度　×1")
	return "\n".join(lines)


func reveal_speed_details() -> void:
	if is_instance_valid(speed_readout):
		speed_readout.hide()
	if not is_instance_valid(speed_details):
		speed_details = BattleReadout.new()
		speed_details.name = "SpeedDetails"
		speed_details.z_as_relative = false
		speed_details.z_index = 741
		speed_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		speed_details.add_theme_font_size_override("font_size", 13)
		add_child(speed_details)
		signal_character_death.connect(speed_details.hide)
		if not signal_update_speed.is_connected(update_speed_readout):
			signal_update_speed.connect(update_speed_readout)
	speed_details.reveal(4.0)
	update_speed_readout(behavior_speed())


func place_speed_details() -> void:
	if not is_instance_valid(speed_details) or not speed_details.visible:
		return
	var transform_to_screen := get_global_transform_with_canvas()
	var scale_in_view := transform_to_screen.get_scale().abs()
	speed_details.reset_size()
	var panel_size := speed_details.get_combined_minimum_size() * scale_in_view
	var viewport_area := get_viewport_rect().grow(-8.0)
	var target := transform_to_screen * Vector2(26.0, -70.0)
	target = target.clamp(viewport_area.position, (viewport_area.end - panel_size).max(viewport_area.position))
	speed_details.position = transform_to_screen.affine_inverse() * target


static func update_behavior_timer(timer: Timer, base_interval: float, speed: float) -> void:
	if speed <= 0.0:
		timer.paused = true
		return
	var minimum := RoguelikeRun.Rules.MIN_BEHAVIOR_INTERVAL if RoguelikeRun.in_battle() else 0.001
	var interval := maxf(minimum, base_interval / speed)
	if timer.is_inside_tree() and not timer.is_stopped():
		var remaining := timer.time_left * interval / timer.wait_time
		timer.start(maxf(0.001, remaining))
	timer.wait_time = interval
	timer.paused = false

## 植物初始化属性
enum E_PInitAttr{
	CharacterInitType,	## 角色初始化类型（正常、展示、花园）
	PlantCell,			## 植物格子
	IsImitaterMaterial,	## 是否为模仿者材质
	GardenDate,			## 花园数据
	IsZombieMode,			## 我是僵尸模式
}
## 植物初始化相关, 创建植物时 加入场景树之前赋值
func init_plant(plant_init_para:Dictionary):
	#init_type:E_CharacterInitType=E_CharacterInitType.IsNorm, plant_cell:PlantCell=null, garden_date:Dictionary={}) -> void:
	self.character_init_type = plant_init_para[E_PInitAttr.CharacterInitType]
	self.is_imitater_material = plant_init_para.get(E_PInitAttr.IsImitaterMaterial, false)
	self.is_zombie_mode = plant_init_para.get(E_PInitAttr.IsZombieMode, false)
	match character_init_type:
		E_CharacterInitType.IsNorm:
			self.plant_cell = plant_init_para[E_PInitAttr.PlantCell]
			self.row_col = plant_cell.row_col
			self.lane = plant_cell.row_col.x
		E_CharacterInitType.IsShow:
			### 南瓜背景-1,这里所有植物+1
			#z_index += 1
			pass
		E_CharacterInitType.IsGarden:
			### 南瓜背景-1,这里所有植物+1
			#z_index += 1
			garden_date_init = plant_init_para[E_PInitAttr.GardenDate]
			## 是否为水族馆背景，动画变化
			is_garden_aquarium = garden_date_init["curr_garden_bg_type"] == GardenManager.E_GardenBgType.Aquarium

## 初始化正常出战角色信号连接
func ready_norm_signal_connect():
	super()
	## 发射子弹攻击组件影响植物眨眼
	var attack_component :AttackComponentBulletBase = get_node_or_null(^"AttackComponent")
	if attack_component:
		attack_component.signal_change_is_attack.connect(
			## 可以攻击时禁用眨眼
			func(value):blink_component.change_is_enabling(not value, ComponentNormBase.E_IsEnableFactor.Attack)
		)

	## 植物睡眠组件
	sleep_component.signal_is_sleep.connect(update_is_sleeping.bind(true))
	sleep_component.signal_not_is_sleep.connect(update_is_sleeping.bind(false))

	## 植物睡眠影响的组件
	for sleep_influence_component in sleep_component.sleep_influence_components:
		sleep_component.signal_is_sleep.connect(sleep_influence_component.disable_component.bind(ComponentNormBase.E_IsEnableFactor.Sleep))
		sleep_component.signal_not_is_sleep.connect(sleep_influence_component.enable_component.bind(ComponentNormBase.E_IsEnableFactor.Sleep))

## 初始化正常出战角色
func ready_norm():
	super()

	garden_component.queue_free()
	curr_be_attack_status = init_be_attack_status
	## 如果白天睡觉
	GlobalUtils.update_plant_cell_slope_y_array(plant_cell, node2d_detect_in_slope)
	if has_meta(RoguelikeRun.Grafts.SNAPSHOT):
		var donors: Array[int] = get_meta(RoguelikeRun.Grafts.SNAPSHOT)
		if 24 in donors:
			is_can_ladder = false
		var bonus := 4000 * (donors.count(4) + donors.count(24))
		if bonus > 0:
			set_meta(RoguelikeRun.Grafts.HEALTH_BONUS, bonus)
			hp_component.max_hp += bonus
			hp_component.curr_hp += bonus
		var growth := int(inherited_graft_state.get("growth", 0))
		if growth > 0:
			set_meta(&"graft_growth", growth)
			var increase := roundi(hp_component.max_hp * 0.5 * growth)
			hp_component.max_hp += increase
			hp_component.curr_hp += increase
			body.set_resting_scale(body.resting_scale() * (1.0 + 0.30 * growth))
		set_meta(&"graft_crush_spent", int(inherited_graft_state.get("crush_spent", 0)))
	if is_sleep_in_day and not potion_awake and not RoguelikeRun.graft_coffee_awake(self):
		sleep_component.judge_is_sleeping()
	RoguelikeRun.equip_sun_plant(self)

## 初始化展示角色
func ready_show():
	super()
	garden_component.queue_free()



## 初始化花园角色
func ready_garden():
	super()
	garden_component.init_garden_component(garden_date_init)
	sleep_component.signal_is_sleep.connect(garden_component.disable_component.bind(ComponentNormBase.E_IsEnableFactor.Sleep))
	sleep_component.signal_not_is_sleep.connect(garden_component.enable_component.bind(ComponentNormBase.E_IsEnableFactor.Sleep))
	## 如果白天睡觉
	if is_sleep_in_day:
		sleep_component.judge_is_sleeping()
	shadow.visible = false

## 植物模仿者更新body颜色
func plant_imitater_update_body():
	body.imitater_update_material()

#endregion

#region 植物受伤、死亡
func graft_inheritance() -> Dictionary:
	if not has_meta(RoguelikeRun.Grafts.SNAPSHOT):
		return {}
	return {
		"donors": get_meta(RoguelikeRun.Grafts.SNAPSHOT).duplicate(),
		"entries": graft_combat.grafts.duplicate(true) if is_instance_valid(graft_combat) else [],
		"silver": graft_combat.silver_produced if is_instance_valid(graft_combat) else 0,
		"growth": get_meta(&"graft_growth", 0),
		"crush_spent": get_meta(&"graft_crush_spent", 0),
	}


func graft_count(donor: int) -> int:
	var donors: Array = get_meta(RoguelikeRun.Grafts.SNAPSHOT, [])
	return donors.count(donor)


func on_graft_damage(attacker: Character000Base = null) -> void:
	if is_instance_valid(graft_combat):
		graft_combat.on_damage(attacker, is_death or hp_component.curr_hp <= hp_component.death_hp)


func graft_contact_attack(zombie: Zombie000Base) -> void:
	if is_instance_valid(graft_combat):
		graft_combat.on_contact_attack(zombie)


func hit_with_plant_attack(enemy: Character000Base, damage: int, mode: BulletRegistry.AttackMode) -> void:
	if enemy is Zombie000Base and enemy.immune_to_ash_source(plant_type, is_from_fleeting_card):
		return
	if enemy is Zombie000Base and is_instance_valid(graft_combat):
		graft_combat.direct_hit(enemy, damage, mode)
	else:
		enemy.be_attacked_bullet(damage, mode)


func consume_graft_crush_guard() -> bool:
	var charges := graft_count(47) * 3
	var spent := int(get_meta(&"graft_crush_spent", 0))
	if spent >= charges or has_meta(&"expedition_protected"):
		return false
	set_meta(&"graft_crush_spent", spent + 1)
	SoundManager.play_ui_sfx(&"ceramic")
	return true


func be_flattened_from_enemy(attacker: Character000Base):
	if consume_graft_crush_guard():
		return
	var before := hp_component.curr_hp
	super(attacker)
	if hp_component.curr_hp < before:
		on_graft_damage(attacker)


func be_attack_to_death(trigger_be_attack_SFX := true):
	var before := hp_component.curr_hp
	super(trigger_be_attack_SFX)
	if hp_component.curr_hp < before:
		on_graft_damage()


## 被蹦极僵尸偷走
func be_bungi()->Node2D:
	if has_meta(&"expedition_protected") or graft_count(38) > 0:
		return null
	var body_copy:Node2D = body.duplicate()
	plant_cell.add_child(body_copy)
	body_copy.global_position = body.global_position
	## 死亡直接消失,复制一个body给蹦极
	character_death_disappear()
	return body_copy

## 被僵尸啃食
## attack_value:伤害
## attack_zombie:攻击的僵尸
func be_zombie_eat(attack_value:int, _attack_zombie:Zombie000Base):
	var alive := not is_death
	graft_damage_source = _attack_zombie
	hp_component.Hp_loss(attack_value,BulletRegistry.AttackMode.Penetration, true, false)
	graft_damage_source = null
	if alive and is_death and is_instance_valid(_attack_zombie):
		RoguelikeRun.on_plant_eaten(_attack_zombie)

## 被僵尸啃食一次发光
func be_zombie_eat_once(attack_zombie:Zombie000Base):
	body.body_light()
	RoguelikeRun.on_sun_plant_bite(self)
	RoguelikeRun.CombatModifiers.on_nut_bitten(self, attack_zombie)
	if graft_count(37) > 0 and not self is Plant037Garlic and is_instance_valid(attack_zombie) and not attack_zombie.is_hypno:
		attack_zombie.update_lane_on_eat_garlic()
	_be_zombie_eat_once_special(attack_zombie)


## 被僵尸啃食一次特殊效果,魅惑\大蒜\我是僵尸生产阳光
func _be_zombie_eat_once_special(_attack_zombie:Zombie000Base):
	pass

## 植物死亡
func replace_with_plant() -> void:
	set_meta(RoguelikeRun.BossRules.REPLACING_PLANT, true)
	character_death_disappear()


func character_death():
	if not is_death:
		RoguelikeRun.on_boss_plant_lost(self)
	## 发射死亡信号
	super()
	if is_instance_valid(hurt_box_component):
		## 要先删除碰撞器，否则僵尸攻击检测组件有问题
		hurt_box_component.disable_component(ComponentNormBase.E_IsEnableFactor.Death)
	if is_death_free:
		queue_free()

## 死亡不消失
func character_death_not_disappear():
	is_death_free = false
	hp_component.Hp_loss_death()

#endregion

#region 与铲子\种植交互
## 被铲子威胁
func be_shovel_look():
	if Global.config_service.plant_be_shovel_front:
		z_index += 10
	body.set_other_color(BodyCharacter.E_ChangeColors.BeShovelLookColor, Color(2, 2, 2))

## 被铲子威胁结束
func be_shovel_look_end():
	if Global.config_service.plant_be_shovel_front:
		z_index -= 10
	body.set_other_color(BodyCharacter.E_ChangeColors.BeShovelLookColor, Color(1, 1, 1))

## 被铲子铲除,禁止亡语
func be_shovel_kill():
	if RoguelikeRun.in_battle():
		RoguelikeRun.on_shoveled(self)
	is_can_death_language = false
	hp_component.Hp_loss_death()

## 手持紫卡植物可以种植在该植物上
func preplant_purple_body_light_and_dark():
	if Global.config_service.plant_be_shovel_front:
		z_index += 10
	body.body_light_and_dark()

## 手持紫卡植物可以种植在该植物上结束
func preplant_purple_body_light_and_dark_end():
	if Global.config_service.plant_be_shovel_front:
		z_index -= 10
	body.body_light_and_dark_end()

#endregion
## 睡眠植物被咖啡豆唤醒
func wake_from_click() -> bool:
	if is_death or not is_sleep_in_day or not is_sleeping or coffee_being_applied:
		return false
	var game: MainGameManager = Global.main_game
	if not is_instance_valid(game) or not game.game_para.is_day:
		return false
	begin_click_wake(15.0)
	return true


func begin_click_wake(seconds: float) -> void:
	if not is_instance_valid(click_wake_timer):
		click_wake_timer = Timer.new()
		click_wake_timer.one_shot = true
		click_wake_timer.timeout.connect(return_to_daylight_sleep)
		add_child(click_wake_timer)
	sleep_component.end_sleep()
	click_wake_timer.start(seconds)


func return_to_daylight_sleep() -> void:
	if not is_death and not coffee_being_applied and not potion_awake and not RoguelikeRun.graft_coffee_awake(self):
		sleep_component.judge_is_sleeping()


func coffee_bean_awake_up(phase_time: float):
	if coffee_being_applied:
		return
	coffee_being_applied = true
	if is_instance_valid(click_wake_timer):
		click_wake_timer.stop()
	var resting_height := body.resting_scale().y
	var tween := create_tween()
	var set_height := func(height: float):
		body.set_resting_scale(Vector2(body.resting_scale().x, height))
	tween.tween_method(set_height, resting_height, resting_height * 0.8, phase_time)
	tween.tween_method(set_height, resting_height * 0.8, resting_height * 1.2, phase_time)
	tween.tween_method(set_height, resting_height * 1.2, resting_height, phase_time)
	tween.tween_callback(func():
		coffee_being_applied = false
		if is_death:
			return
		if is_sleeping:
			sleep_component.end_sleep()
	)


## 植物修改睡眠
func update_is_sleeping(new_is_sleeping:bool):
	self.is_sleeping = new_is_sleeping


#region 花园植物
## 满足当前需求
func satisfy_need(item: GardenManager.E_NeedItem):
	garden_component.satisfy_need(item)

## 获取当前花园植物数据
func get_curr_plant_data():
	return garden_component.get_curr_plant_data()
#endregion

## 获取植物存档数据
func gat_save_game_data_plant()->Dictionary:
	var save_game_data_plant:Dictionary = {}
	save_game_data_plant["is_sleeping"] = is_sleeping
	if is_instance_valid(click_wake_timer) and not click_wake_timer.is_stopped():
		save_game_data_plant["click_wake_remaining"] = click_wake_timer.time_left
	save_game_data_plant["plant_type"] = plant_type
	if is_from_fleeting_card:
		save_game_data_plant["from_fleeting_card"] = true
	if expedition_level_override > 0:
		save_game_data_plant["expedition_level_override"] = expedition_level_override
	save_game_data_plant["curr_hp"] = hp_component.curr_hp
	save_game_data_plant["is_imitater_material"] = is_imitater_material
	return save_game_data_plant

## 读档植物数据
func load_game_data_plant(save_game_data_plant:Dictionary):
	is_from_fleeting_card = save_game_data_plant.get("from_fleeting_card", false)
	var remaining_wake: float = save_game_data_plant.get("click_wake_remaining", 0.0)
	if is_sleeping and remaining_wake > 0.0:
		begin_click_wake(remaining_wake)
	## 原本是睡觉，存档不睡觉
	elif is_sleeping and not save_game_data_plant.get("is_sleeping", true):
		is_sleeping = false
		sleep_component.end_sleep()

	hp_component.curr_hp = save_game_data_plant["curr_hp"]
	hp_component.signal_hp_loss.emit(hp_component.curr_hp, true)
