extends Plant000Base
class_name Plant010SunShroom

@onready var create_sun_component: CreateSunComponent = $CreateSunComponent
@onready var grow_timer: Timer = $GrowTimer

## 成长所需时间
@export var time_grow:float = 100
## 小阳光价值
@export var mini_sun_value := 15
## 正常阳光价值
@export var norm_sun_value := 25

@export_group("动画状态")
## 成长
@export var is_grow:=false
var second_growth := false

func ready_norm():
	super()
	grow_timer.start(growth_time())
	create_sun_component.change_sun_value(mini_sun_value)

	if is_zombie_mode:
		create_sun_component.disable_component(ComponentNormBase.E_IsEnableFactor.GameMode)


func ready_norm_signal_connect():
	super()
	## 角色速度改变
	signal_update_speed.connect(update_grow_speed)
	signal_update_speed.connect(create_sun_component.owner_update_speed)

## 成长结束
func _on_grow_timer_timeout() -> void:
	if is_death or second_growth:
		return
	if is_grow:
		second_growth = true
		body.set_resting_scale(body.resting_scale() * 1.30)
		create_sun_component.change_sun_value(norm_sun_value + 25)
	else:
		is_grow = true
		create_sun_component.change_sun_value(norm_sun_value)
		if RoguelikeRun.has_battle_modifier("mushroom_sun_growth"):
			grow_timer.start(growth_time())
	SoundManager.play_plant_growth_sfx()
	if RoguelikeRun.battle_actions_running() and RoguelikeRun.has_battle_modifier("mushroom_sun_silver"):
		RoguelikeRun.sun_shroom_growths += 1
		Global.main_game.card_manager.card_slot_battle.refresh_expedition_prices()
		RoguelikeRun.CombatModifiers.refresh_plants()

## 更新成长的速度
func update_grow_speed(speed_factor:float):
	if second_growth or (is_grow and not RoguelikeRun.has_battle_modifier("mushroom_sun_growth")):
		return
	var speed := growth_speed(speed_factor)
	var adjusted_base := time_grow - growth_time_reduction() * speed
	update_behavior_timer(grow_timer, adjusted_base, speed)


func growth_time() -> float:
	if not RoguelikeRun.in_battle():
		return time_grow
	return maxf(0.1, time_grow / growth_speed(behavior_speed()) - growth_time_reduction())


func growth_speed(speed: float) -> float:
	if not RoguelikeRun.in_battle() or speed <= 0.0:
		return speed
	var level := expedition_level(RoguelikeRun.plant_level(plant_type))
	return maxf(0.01, speed - 0.20 * (level - 1))


func growth_time_reduction() -> float:
	return 30.0 if RoguelikeRun.has_battle_modifier("mushroom_sun_growth") else 0.0

## 被僵尸啃食一次特殊效果,魅惑\大蒜\我是僵尸生产阳光
func _be_zombie_eat_once_special(_attack_zombie:Zombie000Base):
	if is_zombie_mode:
		create_sun_component._on_be_eat_once()

## 植物死亡
func character_death():
	if is_zombie_mode:
		create_sun_component._on_character_death()
	super()

## 获取植物存档数据
func gat_save_game_data_plant()->Dictionary:
	var save_game_data_plant:Dictionary = super()
	save_game_data_plant["is_grow"] = is_grow

	return save_game_data_plant

## 读档植物数据
func load_game_data_plant(save_game_data_plant:Dictionary):
	super(save_game_data_plant)
	is_grow = save_game_data_plant.get("is_grow", false)
	if is_grow:
		grow_timer.stop()
		create_sun_component.change_sun_value(norm_sun_value)
