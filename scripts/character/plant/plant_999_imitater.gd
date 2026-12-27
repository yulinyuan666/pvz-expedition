extends Plant000Base
class_name Plant999Imitater

## 模仿的植物类型
var imitater_plant_type :CharacterRegistry.PlantType = CharacterRegistry.PlantType.Null
@onready var imitater_effect: Node2D = $ImitaterEffect


## 更新模仿者植物
func update_imitater():
	## plant_cell创造植物,该函数会先等待一帧,当前模仿者死亡后创建
	var planting_metadata := {}
	if RoguelikeRun.in_battle():
		planting_metadata["utility_bonuses"] = RoguelikeRun.UtilityModifiers.snapshot(self)
	if has_meta("roguelike_paid_sun"):
		planting_metadata["roguelike_paid_sun"] = get_meta("roguelike_paid_sun")
		remove_meta("roguelike_paid_sun")
	plant_cell.imitater_create_plant(imitater_plant_type, true, planting_metadata, is_from_fleeting_card,
		is_from_regular_card, expedition_level_override, potion_awake)
	imitater_effect.visible = true
	imitater_effect.z_index += 1
	imitater_effect.activate_it()
	## 角色死亡直接消失
	replace_with_plant()
