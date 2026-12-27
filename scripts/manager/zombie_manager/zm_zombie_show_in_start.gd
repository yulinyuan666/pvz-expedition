extends Node
## 暂时僵尸节点
class_name ZombieShowInStart

@onready var zombie_manager: ZombieManager = %ZombieManager

@export_group("准备阶段展示僵尸")
## 按y轴顺序渲染
@onready var show_zombie_panel: Panel = %ShowZombiePanel
## 不按y轴顺序渲染
@onready var show_zombie_panel_2: Panel = %ShowZombiePanel2

## #关卡前展示僵尸生成默认数量范围
@export var default_show_zombie_num_range:Vector2i = Vector2i(1,4)
## 关卡前展示僵尸生成数量范围(默认不生成旗帜僵尸)
@export var special_show_zombie_num_range: Dictionary[CharacterRegistry.ZombieType, Vector2i] = {
	CharacterRegistry.ZombieType.Z002Flag : Vector2i(0,0)
}
var show_zombies_array :Array[Zombie000Base]


#region 生成关卡前展示僵尸
## 生成一个展示僵尸
func create_show_zombie(zombie_type:CharacterRegistry.ZombieType, parent_node:Panel) -> Zombie000Base:
	var zombie_pos :=Vector2(randf_range(0, parent_node.size.x), randf_range(0, parent_node.size.y))
	var zombie:Zombie000Base = Global.character_registry.get_zombie_info(zombie_type, CharacterRegistry.ZombieInfoAttribute.ZombieScenes).instantiate()
	var zombie_init_para:Dictionary = {
		Zombie000Base.E_ZInitAttr.CharacterInitType:Character000Base.E_CharacterInitType.IsShow,
		Zombie000Base.E_ZInitAttr.CurrZombieRowType: (
			CharacterRegistry.ZombieRowType.Pool if zombie_type == CharacterRegistry.ZombieType.Z011Duckytube
			else CharacterRegistry.ZombieRowType.Land),
		Zombie000Base.E_ZInitAttr.IsMiniZombie: zombie_manager.game_para.is_mini_zombie
	}
	zombie.init_zombie(zombie_init_para)
	parent_node.add_child(zombie)
	zombie.position = zombie_pos
	return zombie

## 生成关卡前展示僵尸
func create_prepare_show_zombies():
	if RoguelikeRun.in_battle() and not RoguelikeRun.in_experiment():
		show_expedition_zombies()
		return
	for zombie_type in zombie_manager.zombie_refresh_types:
		var zombie_num_range :Vector2i= special_show_zombie_num_range.get(zombie_type, default_show_zombie_num_range)
		var zombie_num = randi_range(zombie_num_range.x, zombie_num_range.y)
		for i in range(zombie_num):
			var z = create_show_zombie(zombie_type, show_zombie_panel)
			show_zombies_array.append(z)
	if zombie_manager.is_bungi:
		var z = create_show_zombie(CharacterRegistry.ZombieType.Z021Bungi, show_zombie_panel_2)
		show_zombies_array.append(z)

func show_expedition_zombies() -> void:
	var waves := zombie_manager.zombie_wave_manager
	var types := waves.zombie_wave_create_manager.expedition_preview_types()
	if waves.is_have_tombston and not waves.planned_flags.is_empty() and CharacterRegistry.ZombieType.Z001Norm not in types:
		types.append(CharacterRegistry.ZombieType.Z001Norm)
	var columns := clampi(types.size(), 1, 3)
	var rows := ceili(float(types.size()) / columns)
	var row_spacing := minf(100.0, 300.0 / maxi(1, rows - 1))
	for i in types.size():
		var zombie := create_show_zombie(types[i], show_zombie_panel)
		@warning_ignore("integer_division")
		var row_index := i / columns
		zombie.position = Vector2(52 + (i % columns) * 83, 68 + row_index * row_spacing)
		show_zombies_array.append(zombie)
	if waves.has_special_flag_spawns() and zombie_manager.is_bungi:
		var bungi := create_show_zombie(CharacterRegistry.ZombieType.Z021Bungi, show_zombie_panel_2)
		bungi.position.x = 193
		show_zombies_array.append(bungi)


## 删除关卡前展示僵尸
func delete_prepare_show_zombies() -> void:
	for z in show_zombies_array:
		z.queue_free()
	show_zombies_array.clear()  # 清空数组
#endregion
