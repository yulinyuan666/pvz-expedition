extends Panel
class_name AlmanacCharacterShowPanel
## 图鉴植物信息描述

const PlantBehaviorIntervals = preload("res://scripts/Almanac/plant_behavior_intervals.gd")
const CharacterCombatStats = preload("res://scripts/Almanac/character_combat_stats.gd")

const CharacterBgMap = {
	"Day": preload("res://assets/image/Almanac/Almanac_GroundDay.jpg"),
	"Ice":preload("res://assets/image/Almanac/Almanac_GroundIce.jpg"),
	"Night": preload("res://assets/image/Almanac/Almanac_GroundNight.jpg"),
	"Pool": preload("res://assets/image/Almanac/Almanac_GroundPool.jpg"),
	"Fog": preload("res://assets/image/Almanac/Almanac_GroundNightPool.jpg"),
	"Roof": preload("res://assets/image/Almanac/Almanac_GroundRoof.jpg")
}

## 背景
@onready var character_bg: TextureRect = $CharacterBg
## 角色名字
@onready var character_name: Label = $AllBg/CharacterName
@onready var default_name_color := character_name.get_theme_color("font_color")
@onready var default_name_outline := character_name.get_theme_color("font_outline_color")
## 描述
@onready var character_text_1: Label = $AllBg/ScrollContainer/VBoxContainer/CharacterText1
## 参数列表容器
@onready var character_text_2_para: VBoxContainer = $AllBg/ScrollContainer/VBoxContainer/CharacterText2Para
## 提示
@onready var character_text_3_hint: Label = $AllBg/ScrollContainer/VBoxContainer/CharacterText3Hint
## 介绍
@onready var character_text_4_introduction: Label = $AllBg/ScrollContainer/VBoxContainer/CharacterText4Introduction
##　花费
@onready var cost: HBoxContainer = $AllBg/PlantEndPara/Cost
## 冷却
@onready var cool_time: HBoxContainer = $AllBg/PlantEndPara/CoolTime

## 正在展示的角色
var show_character:Character000Base

## 更新图鉴植物信息
func almanac_update_plant_panel(curr_plant_type: CharacterRegistry.PlantType, reward_level := 0):
	var curr_plant_name = Global.character_registry.get_plant_info(curr_plant_type, CharacterRegistry.PlantInfoAttribute.PlantName)
	var data: Dictionary = Global.global_read_data.data_almanac["Plant"][curr_plant_name]
	almanac_update_character_panel_common(data)

	var prerequisite := RoguelikeRun.purple_plant_hint(curr_plant_type, RoguelikeRun.in_battle() \
		and Global.main_game.main_game_progress == MainGameManager.E_MainGameProgress.CHOOSE_CARD)
	if not prerequisite.is_empty():
		character_text_1.text = prerequisite + "\n" + character_text_1.text

	var tags := PackedStringArray()
	for tag in RoguelikeRun.plant_tags(curr_plant_type):
		tags.append("[%s]" % tag)
	if not tags.is_empty():
		character_text_1.text = " ".join(tags) + "\n" + character_text_1.text

	var show_run_stats := RoguelikeRun.in_battle() or (reward_level > 0 and RoguelikeRun.run_data != null)
	var level := reward_level
	if level == 0:
		level = RoguelikeRun.plant_level(curr_plant_type) if RoguelikeRun.in_battle() else 1
	character_name.text = RoguelikeRun.Rules.plant_level_name(character_name.text, level)
	if level > 1:
		character_name.add_theme_font_size_override("font_size", 18)
		character_name.add_theme_color_override("font_color", RoguelikeRun.Rules.plant_level_color(level))
		character_name.add_theme_color_override("font_outline_color", RoguelikeRun.Rules.plant_level_outline_color(level))

	## 花费
	var base_cost: int = Global.character_registry.get_plant_info(curr_plant_type, CharacterRegistry.PlantInfoAttribute.SunCost)
	var plant_cost := RoguelikeRun.plant_price(base_cost, base_cost, -1, curr_plant_type, [], true, level) \
		if show_run_stats else RoguelikeRun.Rules.plant_level_price(base_cost, level)
	cost.get_node("Value").text = str(plant_cost)
	## 冷却时间
	var base_cooldown: float = Global.character_registry.get_plant_info(curr_plant_type, CharacterRegistry.PlantInfoAttribute.CoolTime)
	var cooldown := RoguelikeRun.plant_cooldown(curr_plant_type, base_cooldown, level) if show_run_stats else RoguelikeRun.Rules.plant_level_cooldown(base_cooldown, level)
	cool_time.get_node("Value").text = str(snappedf(cooldown, 0.01)) + "(秒)"
	## 展示植物
	create_plant(curr_plant_type)
	var plant := show_character as Plant000Base
	character_text_1.text += "\n生命值：%d\n攻击力：%s" % [
		plant.hp_component.max_hp, CharacterCombatStats.plant_attack(plant),
	]
	var corn_attack := plant.get_node_or_null("AttackComponent") as AttackComponentBulletCorn
	if corn_attack != null:
		var probability: float = RoguelikeRun.ash_modifiers.butter_chance(corn_attack.p_butter)
		character_text_1.text += "\n黄油投掷概率：%s%%" % String.num(probability * 100.0, 2).trim_suffix(".0")
	var intervals := PlantBehaviorIntervals.describe(plant, level, show_run_stats)
	if not intervals.is_empty():
		character_text_1.text += "\n" + "\n".join(intervals)
	if curr_plant_type in RoguelikeRun.Grafts.LAB_DONORS:
		var graft_label := "珍奇嫁接苗效果" if curr_plant_type in RoguelikeRun.Grafts.RARE_DONORS else "嫁接苗效果"
		character_text_1.text += "\n\n" + graft_label + "\n" + RoguelikeRun.Grafts.description(curr_plant_type)

func create_plant(curr_plant_type:CharacterRegistry.PlantType):
	var plant_scene = Global.character_registry.get_plant_info(curr_plant_type, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var new_show_plant:Plant000Base = plant_scene.instantiate()
	var plant_init_para:Dictionary = {Plant000Base.E_PInitAttr.CharacterInitType:Character000Base.E_CharacterInitType.IsShow}
	new_show_plant.init_plant(plant_init_para)
	character_bg.add_child(new_show_plant)
	new_show_plant.position = Vector2(100,120)

	special_plant_update_pos(new_show_plant)

	if is_instance_valid(show_character):
		show_character.queue_free()

	show_character = new_show_plant

## 生成的特殊植物修改位置
func special_plant_update_pos(new_show_plant:Plant000Base):
	match new_show_plant.plant_type:
		CharacterRegistry.PlantType.P048CobCannon:
			new_show_plant.position = Vector2(60,130)


## 更新图鉴僵尸信息
func almanac_update_zombie_panel(curr_zombie_type:CharacterRegistry.ZombieType):
	var curr_zombie_name = Global.character_registry.get_zombie_info(curr_zombie_type, CharacterRegistry.ZombieInfoAttribute.ZombieName)
	almanac_update_character_panel_common(Global.global_read_data.data_almanac["Zombie"][curr_zombie_name])
	create_zombie(curr_zombie_type)
	character_text_1.text += "\n生命值：%s" % CharacterCombatStats.zombie_health(show_character as Zombie000Base)

func create_zombie(curr_zombie_type:CharacterRegistry.ZombieType):
	var zombie_scene = Global.character_registry.get_zombie_info(curr_zombie_type, CharacterRegistry.ZombieInfoAttribute.ZombieScenes)
	var new_show_zombie:Zombie000Base = zombie_scene.instantiate()
	var zombie_init_para:Dictionary = {Zombie000Base.E_ZInitAttr.CharacterInitType:Character000Base.E_CharacterInitType.IsShow}
	new_show_zombie.init_zombie(zombie_init_para)
	character_bg.add_child(new_show_zombie)
	new_show_zombie.position = Vector2(100,166)
	special_zombie_update_pos(new_show_zombie)
	if is_instance_valid(show_character):
		show_character.queue_free()
	show_character = new_show_zombie

## 生成的特殊僵尸修改位置
func special_zombie_update_pos(new_show_zombie:Zombie000Base):
	match new_show_zombie.zombie_type:
		CharacterRegistry.ZombieType.Z024Gargantuar:
			new_show_zombie.position = Vector2(100,200)


## 更新通用数据
func almanac_update_character_panel_common(data_almanac_character:Dictionary):
	character_bg.texture = CharacterBgMap[data_almanac_character["背景"]]
	## 名字
	character_name.text = data_almanac_character["名字"]
	character_name.add_theme_font_size_override("font_size", 23)
	character_name.add_theme_color_override("font_color", default_name_color)
	character_name.add_theme_color_override("font_outline_color", default_name_outline)
	## 描述
	$AllBg/ScrollContainer.scroll_vertical = 0
	character_text_1.text = data_almanac_character["描述"]
	var num_para = data_almanac_character["参数"].size()
	## 参数
	for i in range(num_para):
		var curr_plant_para = character_text_2_para.get_child(i)
		var curr_key = data_almanac_character["参数"].keys()[i]
		curr_plant_para.get_node("Key").text = curr_key
		curr_plant_para.get_node("Value").text = data_almanac_character["参数"][curr_key]
		curr_plant_para.visible = true
	for i in range(num_para, character_text_2_para.get_children().size()):
		character_text_2_para.get_child(i).visible = false
	## 提示
	if data_almanac_character.has("提示"):
		character_text_3_hint.text = data_almanac_character["提示"]
		character_text_3_hint.visible = true
	else:
		character_text_3_hint.visible = false
	## 简介
	character_text_4_introduction.text = data_almanac_character["简介"]


#endregion
