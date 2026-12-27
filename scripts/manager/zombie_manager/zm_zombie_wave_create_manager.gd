extends Node
## 僵尸波次生成管理器
class_name ZombieWaveCreateManager

#region 波次生成僵尸管理器参数
## 出怪倍率
var zombie_multy := 1.0
## 蹦极僵尸数量范围
var range_num_bungi:Vector2i = Vector2i(3,5)
#endregion
@onready var zombie_manager: ZombieManager = %ZombieManager

## 僵尸选行系统
@onready var zombie_choose_row_system: ZombieChooseRowSystem = %ZombieChooseRowSystem

## 定义每个僵尸的战力值
const CORAL_ZOMBIES: Array[CharacterRegistry.ZombieType] = [
	CharacterRegistry.ZombieType.Z001Norm, CharacterRegistry.ZombieType.Z003Cone,
	CharacterRegistry.ZombieType.Z005Bucket,
]

const zombie_power = {
	CharacterRegistry.ZombieType.Z001Norm: 1,		# 普僵战力
	CharacterRegistry.ZombieType.Z002Flag: 1,		# 旗帜战力
	CharacterRegistry.ZombieType.Z003Cone: 2,		# 路障战力
	CharacterRegistry.ZombieType.Z004PoleVaulter: 2,	# 撑杆战力
	CharacterRegistry.ZombieType.Z005Bucket: 4,		# 铁桶战力

	CharacterRegistry.ZombieType.Z006Paper: 2,		# 读报战力
	CharacterRegistry.ZombieType.Z007ScreenDoor: 4,	# 铁门战力
	CharacterRegistry.ZombieType.Z008Football: 7,	# 橄榄球战力
	CharacterRegistry.ZombieType.Z009Jackson: 5,		# 舞王战力
	CharacterRegistry.ZombieType.Z010Dancer: 1,		# 伴舞权重

	CharacterRegistry.ZombieType.Z011Duckytube: 1,
	CharacterRegistry.ZombieType.Z012Snorkle: 3,		# 潜水
	CharacterRegistry.ZombieType.Z013Zamboni: 7,		# 冰车
	CharacterRegistry.ZombieType.Z014Bobsled: 3,		# 滑雪四兄弟
	CharacterRegistry.ZombieType.Z015Dolphinrider: 3,# 海豚僵尸

	CharacterRegistry.ZombieType.Z016Jackbox: 3,		# 小丑
	CharacterRegistry.ZombieType.Z017Balloon: 2,		# 气球
	CharacterRegistry.ZombieType.Z018Digger: 4,		# 矿工
	CharacterRegistry.ZombieType.Z019Pogo: 4,			# 跳跳
	CharacterRegistry.ZombieType.Z020Yeti: 4,			# 雪人

	CharacterRegistry.ZombieType.Z022Ladder: 4,		# 扶梯
	CharacterRegistry.ZombieType.Z023Catapult: 5,		# 投篮
	CharacterRegistry.ZombieType.Z024Gargantuar: 10,	# 伽刚特尔
	CharacterRegistry.ZombieType.Z025Imp: 1,			# 小鬼
	CharacterRegistry.ZombieType.Z026RedEyeGargantuar: 20,
	CharacterRegistry.ZombieType.Z027BlackFootball: 14,
	CharacterRegistry.ZombieType.Z028Motorhome: 24,
	CharacterRegistry.ZombieType.Z029IceGargantuar: 16,
	CharacterRegistry.ZombieType.Z030FireGargantuar: 16,
}

## 创建 zombie_weights 字典，存储初始权重,普僵权重会修改，
var zombie_weights:Dictionary = zombie_weights_ori.duplicate_deep()
const zombie_weights_ori = {
	CharacterRegistry.ZombieType.Z001Norm: 4000,			# 普僵权重
	#CharacterRegistry.ZombieType.Z002Flag: 0,			# 旗帜权重
	CharacterRegistry.ZombieType.Z003Cone: 4000,			# 路障权重
	CharacterRegistry.ZombieType.Z004PoleVaulter: 2000,	# 撑杆权重
	CharacterRegistry.ZombieType.Z005Bucket: 3000,		# 铁桶权重

	CharacterRegistry.ZombieType.Z006Paper: 1000,		# 读报权重
	CharacterRegistry.ZombieType.Z007ScreenDoor: 3500,	# 铁门权重
	CharacterRegistry.ZombieType.Z008Football: 2000,		# 橄榄球权重
	CharacterRegistry.ZombieType.Z009Jackson: 1000,		# 舞王权重
	CharacterRegistry.ZombieType.Z010Dancer: 4000,		# 舞王权重

	CharacterRegistry.ZombieType.Z011Duckytube: 3000,
	CharacterRegistry.ZombieType.Z012Snorkle: 2000,		# 潜水
	CharacterRegistry.ZombieType.Z013Zamboni: 2000,		# 冰车
	CharacterRegistry.ZombieType.Z014Bobsled: 2000,		# 滑雪四兄弟
	CharacterRegistry.ZombieType.Z015Dolphinrider: 1500,	# 海豚僵尸

	CharacterRegistry.ZombieType.Z016Jackbox: 1000,		# 小丑
	CharacterRegistry.ZombieType.Z017Balloon: 2000,		# 气球
	CharacterRegistry.ZombieType.Z018Digger: 1000,		# 矿工
	CharacterRegistry.ZombieType.Z019Pogo: 1000,			# 跳跳
	CharacterRegistry.ZombieType.Z020Yeti: 1,			# 雪人

	CharacterRegistry.ZombieType.Z022Ladder: 1000,		# 扶梯
	CharacterRegistry.ZombieType.Z023Catapult: 1500,	# 投篮
	CharacterRegistry.ZombieType.Z024Gargantuar: 1500,	# 伽刚特尔
	CharacterRegistry.ZombieType.Z025Imp: 1000,		# 小鬼
	CharacterRegistry.ZombieType.Z026RedEyeGargantuar: 1500,
	CharacterRegistry.ZombieType.Z027BlackFootball: 2000,
	CharacterRegistry.ZombieType.Z028Motorhome: 1100,
	CharacterRegistry.ZombieType.Z029IceGargantuar: 1300,
	CharacterRegistry.ZombieType.Z030FireGargantuar: 1300,
}

## 僵尸随机选择池
var zombie_choose_random_pool:RandomPicker
var expedition_waves: Array[Array] = []
var expedition_coral: Array[CharacterRegistry.ZombieType] = []
var expedition_config: Dictionary
var expedition_area := 0
var expedition_pool: Dictionary
var expedition_mode := false
var refresh_pool_types: Array[CharacterRegistry.ZombieType] = []

## 每波最大僵尸数量
@export var max_zombies_per_wave = 50
## 刷新类型最小战力
var min_power:=100
## 当前所有可能出怪僵尸权重上限和,每波修改
var curr_zombie_weight_upper_limit :int
## 当前波次生成的僵尸
var wave_all_zombies:Array[Zombie000Base]

## 初始化创建波次僵尸管理器
func init_zombie_wave_create_manager(game_para:ResourceLevelData):
	zombie_multy = game_para.zombie_multy
	range_num_bungi = game_para.range_num_bungi
	zombie_choose_row_system.init_zombie_choose_row_system()
	update_zombie_refresh_types()

## 更新可以刷新的僵尸列表
func update_zombie_refresh_types():
	## 初始化僵尸生成随机池数据
	var zombie_choose_random_pool_data:Array[Array] = []
	refresh_pool_types.clear()
	min_power = 100
	for zombie_type in zombie_manager.zombie_refresh_types:
		if not zombie_weights.has(zombie_type):
			continue
		if is_zero_approx(zombie_choose_row_system.total_base_weight_all_type[spawn_row_type(zombie_type)]):
			continue
		refresh_pool_types.append(zombie_type)
		min_power = mini(min_power, zombie_power[zombie_type])
		zombie_choose_random_pool_data.append([zombie_type, zombie_weights[zombie_type]])
	if refresh_pool_types.is_empty():
		var basic := CharacterRegistry.ZombieType.Z001Norm
		refresh_pool_types.append(basic)
		min_power = zombie_power[basic]
		zombie_choose_random_pool_data.append([basic, zombie_weights[basic]])
	print("更新僵尸随机选择池")
	zombie_choose_random_pool = RandomPicker.new(zombie_choose_random_pool_data)


func spawn_row_type(zombie_type: CharacterRegistry.ZombieType) -> CharacterRegistry.ZombieRowType:
	if zombie_type == CharacterRegistry.ZombieType.Z011Duckytube:
		return CharacterRegistry.ZombieRowType.Pool
	return Global.character_registry.get_zombie_info(zombie_type, CharacterRegistry.ZombieInfoAttribute.ZombieRowType)


func plan_expedition_waves(wave_count: int, level_seed: int) -> void:
	# Use one roster for the card-selection preview and the actual waves.
	var wave_rng := RandomNumberGenerator.new()
	wave_rng.seed = level_seed
	expedition_waves.clear()
	expedition_coral.clear()
	expedition_mode = true
	var data := zombie_manager.game_para
	expedition_config = data.expedition_spawn
	expedition_area = data.expedition_area
	expedition_pool = RoguelikeRun.Spawns.weights(expedition_config, RoguelikeRun.run_data.level_index, expedition_area)
	for wave in wave_count:
		expedition_waves.append(plan_random_expedition_wave(wave, wave_rng))
	if bool(expedition_config.get("coral", true)) and RoguelikeRun.Spawns.is_flag(expedition_config, wave_count - 1) \
			and not bool(RoguelikeRun.Spawns.wave(expedition_config, wave_count - 1).get("only", false)) \
			and zombie_choose_row_system.total_base_weight_all_type[CharacterRegistry.ZombieRowType.Pool] > 0.0:
		for i in 3:
			expedition_coral.append(CORAL_ZOMBIES[wave_rng.randi_range(0, CORAL_ZOMBIES.size() - 1)])
	add_expedition_spawn_bonus(wave_rng)
	for wave in wave_count:
		var fixed := RoguelikeRun.Spawns.fixed(expedition_config, wave, expedition_area)
		var guaranteed: Array[int] = []
		for id: int in fixed:
			if can_spawn_expedition_type(id):
				for count in mini(fixed[id], max_zombies_per_wave - guaranteed.size()):
					guaranteed.append(id)
		var wave_list: Array = expedition_waves[wave]
		wave_list.resize(mini(wave_list.size(), max_zombies_per_wave - guaranteed.size()))
		wave_list.append_array(guaranteed)


func can_spawn_expedition_type(id: int) -> bool:
	return zombie_choose_row_system.total_base_weight_all_type.get(spawn_row_type(id), 0.0) > 0.0


func plan_random_expedition_wave(wave: int, wave_rng: RandomNumberGenerator) -> Array[CharacterRegistry.ZombieType]:
	var result: Array[CharacterRegistry.ZombieType] = []
	var options := RoguelikeRun.Spawns.wave(expedition_config, wave)
	if bool(options.get("only", false)):
		return result
	var flag_wave := RoguelikeRun.Spawns.is_flag(expedition_config, wave)
	var budget := maxi(1, roundi(calculate_wave_power_limit(wave, flag_wave) * RoguelikeRun.Spawns.number(options, "amount", 1, 0.1, 8)))
	if flag_wave and bool(expedition_config.get("flag_zombie", true)):
		result.append(CharacterRegistry.ZombieType.Z002Flag)
		budget -= 1
		if not expedition_config.has("types") and 1 in expedition_pool:
			var escorts := mini(4 if wave <= 9 else 8, maxi(0, budget))
			for escort in escorts:
				result.append(CharacterRegistry.ZombieType.Z001Norm)
			budget -= escorts
	while budget > 0 and result.size() < max_zombies_per_wave:
		var candidates: Array[int] = []
		var weights := PackedFloat32Array()
		for id: int in expedition_pool:
			if zombie_power[id] <= budget and can_spawn_expedition_type(id):
				candidates.append(id)
				weights.append(zombie_weights_ori[id] * expedition_pool[id])
		if candidates.is_empty():
			# A pool of exclusively expensive units still needs an opening wave.
			if result.is_empty():
				var cheapest := -1
				for id: int in expedition_pool:
					if can_spawn_expedition_type(id) and (cheapest < 0 or zombie_power[id] < zombie_power[cheapest]):
						cheapest = id
				if cheapest >= 0:
					result.append(cheapest)
			break
		var selected := candidates[wave_rng.rand_weighted(weights)]
		result.append(selected)
		budget -= zombie_power[selected]
	return result


func add_expedition_spawn_bonus(wave_rng: RandomNumberGenerator) -> void:
	var base_total := 0
	var extras_assigned := 0
	for wave_id in expedition_waves.size():
		var wave := expedition_waves[wave_id]
		if bool(RoguelikeRun.Spawns.wave(expedition_config, wave_id).get("only", false)):
			continue
		base_total += wave.size()
		var wanted := roundi(base_total * RoguelikeRun.Rules.EXPEDITION_SPAWN_BONUS) - extras_assigned
		var extra := mini(wanted, max_zombies_per_wave - wave.size())
		if extra <= 0:
			continue
		var candidates := wave.filter(func(type): return type != CharacterRegistry.ZombieType.Z002Flag)
		if candidates.is_empty():
			continue
		for i in extra:
			wave.append(candidates[wave_rng.randi_range(0, candidates.size() - 1)])
		extras_assigned += extra


func expedition_preview_types() -> Array[CharacterRegistry.ZombieType]:
	var types: Array[CharacterRegistry.ZombieType] = []
	var ice_possible := false
	for wave in expedition_waves:
		var wave_can_make_ice := false
		for zombie_type: CharacterRegistry.ZombieType in wave:
			if zombie_type == CharacterRegistry.ZombieType.Z014Bobsled:
				wave_can_make_ice = true
				if CharacterRegistry.ZombieType.Z013Zamboni not in types:
					types.append(CharacterRegistry.ZombieType.Z013Zamboni)
				if not ice_possible:
					continue
			if zombie_type == CharacterRegistry.ZombieType.Z013Zamboni:
				wave_can_make_ice = true
			if zombie_type not in types:
				types.append(zombie_type)
		ice_possible = ice_possible or wave_can_make_ice
	for zombie_type in expedition_coral:
		if zombie_type not in types:
			types.append(zombie_type)
	if CharacterRegistry.ZombieType.Z009Jackson in types:
		types.append(CharacterRegistry.ZombieType.Z010Dancer)
	if [24, 26, 29, 30].any(func(giant): return giant in types) \
			and not RoguelikeRun.has_battle_modifier("z_no_imp"):
		if CharacterRegistry.ZombieType.Z025Imp not in types:
			types.append(CharacterRegistry.ZombieType.Z025Imp)
	if CharacterRegistry.ZombieType.Z014Bobsled in types:
		types.append(CharacterRegistry.ZombieType.Z1001BobsledSingle)
	return types


#region 创建当前波次僵尸
## 创建当前波僵尸
func create_curr_wave_all_zombies(wave:int, is_big_wave:bool):
	## 获取当前波僵尸生成列表
	var wave_spawn: Array[CharacterRegistry.ZombieType]
	if wave < expedition_waves.size():
		wave_spawn.assign(expedition_waves[wave])
	else:
		wave_spawn = create_curr_wave_zombie_list(wave, is_big_wave)
	## 特殊基础权重,若有雪橇车僵尸,更新该权重
	var special_base_weight:Array[float] = []
	wave_all_zombies.clear()
	## 当前波次僵尸数据
	var curr_wave_zombie_date:Array[Dictionary]

	for i in range(wave_spawn.size()):
		var zombie_type : CharacterRegistry.ZombieType = wave_spawn[i]
		var lane :int = -1
		## 雪橇车僵尸
		if zombie_type == CharacterRegistry.ZombieType.Z014Bobsled:
			## 计算冰道权重
			if special_base_weight.is_empty():
				for row_ice_road:Array[IceRoad] in zombie_manager.all_ice_roads:
					if row_ice_road.is_empty():
						special_base_weight.append(0)
					else:
						special_base_weight.append(1)
				print(special_base_weight)
			## 如果没有冰道
			if GlobalUtils.sum_arr(special_base_weight) == 0:
				zombie_type = CharacterRegistry.ZombieType.Z013Zamboni
				lane = zombie_choose_row_system.select_spawn_row(spawn_row_type(zombie_type))
			else:
				lane = zombie_choose_row_system.select_spawn_row(spawn_row_type(zombie_type), special_base_weight)
		else:
			lane = zombie_choose_row_system.select_spawn_row(spawn_row_type(zombie_type))
		curr_wave_zombie_date.append(
			{
				"zombie_type":zombie_type,
				"lane":lane,
			}
		)
	for curr_wave_one_zombie_date in curr_wave_zombie_date:
		var zombie = wave_create_zombie(
			curr_wave_one_zombie_date["zombie_type"],
			curr_wave_one_zombie_date["lane"],
			wave
		)
		if is_instance_valid(zombie):
			wave_all_zombies.append(zombie)

	return wave_all_zombies


## 生成波次僵尸
func wave_create_zombie(
	zombie_type:CharacterRegistry.ZombieType,
	lane:int, 	## 僵尸行
	curr_wave:int,		## 僵尸波次
	init_zombie_special:Callable = Callable()		## 初始化僵尸特殊属性
):
	if zombie_type == CharacterRegistry.ZombieType.Z028Motorhome and (lane < Zombie028Motorhome.FIRST_LANE or lane > Zombie028Motorhome.LAST_LANE):
		lane = randi_range(Zombie028Motorhome.FIRST_LANE, Zombie028Motorhome.LAST_LANE)
	var zombie_init_para:Dictionary = {
		Zombie000Base.E_ZInitAttr.CharacterInitType:Character000Base.E_CharacterInitType.IsNorm,
		Zombie000Base.E_ZInitAttr.Lane:lane,
		Zombie000Base.E_ZInitAttr.CurrWave:curr_wave,
	}
	var zombie_parent = zombie_manager.all_zombie_rows[lane]
	var zombie_glo_pos = zombie_manager.all_zombie_rows[lane].zombie_create_position.global_position + Vector2(randf_range(-10, 10), 0)

	var zombie = zombie_manager.create_norm_zombie(zombie_type,zombie_parent,zombie_init_para, zombie_glo_pos, init_zombie_special)

	return zombie

#region 创建当前波僵尸生成列表
## 创建当前波僵尸生成列表
func create_curr_wave_zombie_list(wave:int, is_big_wave:bool, rng: RandomNumberGenerator = null) -> Array[CharacterRegistry.ZombieType]:
	## 计算当前波僵尸战力上限
	var curr_wave_power_limit = calculate_wave_power_limit(wave, is_big_wave)
	## 更新僵尸权重上限
	update_curr_zombie_weight_upper_limit(wave)
	## 获取当前波的生成僵尸列表
	var wave_spawn :Array[CharacterRegistry.ZombieType] = get_curr_wave_zombie_list(wave, is_big_wave, curr_wave_power_limit, rng)

	return wave_spawn

## 计算每波的战力上限
func calculate_wave_power_limit(wave:int, is_big_wave: bool) -> int:
	## x从0开始
	## 计算战力上限 = y=int(x/3)+1
	@warning_ignore("integer_division")
	var base_power_limit:int = wave / 3 + 1
	## 如果是大波，战力上限是原战力上限的2.5倍
	if is_big_wave:
		return maxi(1, int(int(base_power_limit * 2.5) * zombie_multy))

	return maxi(1, int(base_power_limit * zombie_multy))

## 计算当前波僵尸权重上限
func update_curr_zombie_weight_upper_limit(wave:int):
	## 如果是第0波
	if wave == 0:
		curr_zombie_weight_upper_limit = 0
		# 计算所有可能僵尸的权重总和
		for zombie_type in refresh_pool_types:
			curr_zombie_weight_upper_limit += zombie_weights[zombie_type]
	elif wave < 4:
		pass
	elif wave < 26:
		_update_weights(wave)
		curr_zombie_weight_upper_limit = 0
		# 计算所有可能僵尸的权重总和
		for zombie_type in refresh_pool_types:
			curr_zombie_weight_upper_limit += zombie_weights[zombie_type]
	else:
		pass
## 更新权重到达上限后最后一次已经更新
var is_update_weight_on_limit:=false

## 更新僵尸权重
func _update_weights(wave: int):
	if wave >= 5:
		if wave >= 25:
			if is_update_weight_on_limit:
				return
			is_update_weight_on_limit = true
			print("更新权重")
			wave = 25

		var norm_weight = 4000 - (wave - 5) * 180
		zombie_weights[CharacterRegistry.ZombieType.Z001Norm] = norm_weight
		if CharacterRegistry.ZombieType.Z001Norm in refresh_pool_types:
			zombie_choose_random_pool.update_item_weight(CharacterRegistry.ZombieType.Z001Norm, norm_weight, false)
		var cone_weight = 4000 - (wave - 5) * 150
		zombie_weights[CharacterRegistry.ZombieType.Z003Cone] = cone_weight
		if CharacterRegistry.ZombieType.Z003Cone in refresh_pool_types:
			zombie_choose_random_pool.update_item_weight(CharacterRegistry.ZombieType.Z003Cone, cone_weight, false)

		zombie_choose_random_pool.rebuild_alias_table()

## 获取当前波僵尸列表
func get_curr_wave_zombie_list(wave:int, is_big_wave: bool, curr_wave_power_limit:int, rng: RandomNumberGenerator = null) ->Array[CharacterRegistry.ZombieType]:
	## 当前波的僵尸列表
	var wave_spawn :Array[CharacterRegistry.ZombieType]= []
	## 目前总战力
	var total_power = 0
	## 当前空隙位置
	var curr_spare_slot = max_zombies_per_wave

	## 如果是大波，先刷新特殊僵尸
	if is_big_wave:
		## 第一个旗帜僵尸
		wave_spawn.append(CharacterRegistry.ZombieType.Z002Flag)
		total_power += zombie_power[CharacterRegistry.ZombieType.Z002Flag]
		curr_spare_slot -= 1

		# 第一次大波（第10波），刷新4个普通僵尸
		if wave == 9:
			for i in range(4):
				wave_spawn.append(CharacterRegistry.ZombieType.Z001Norm)
				total_power += zombie_power[CharacterRegistry.ZombieType.Z001Norm]
				curr_spare_slot -= 1
		# 之后的大波（第20波、30波...），刷新8个普通僵尸
		else:
			for i in range(8):
				wave_spawn.append(CharacterRegistry.ZombieType.Z001Norm)
				total_power += zombie_power[CharacterRegistry.ZombieType.Z001Norm]
				curr_spare_slot -= 1

	# 生成剩余僵尸，直到总战力符合当前战力上限
	while curr_spare_slot > 0 and total_power < curr_wave_power_limit:

		var selected_zombie:CharacterRegistry.ZombieType = zombie_choose_random_pool.get_random_item(false, rng)
		var zombie_power_value = zombie_power[selected_zombie]

		#prints("当前剩余僵尸", curr_spare_slot, "当前战力:", total_power, "当前所选僵尸:", selected_zombie, "当前所选僵尸战力:", zombie_power_value)

		# 检查如果加上该僵尸的战力后超过当前波的战力上限，重新选择
		if total_power + zombie_power_value <= curr_wave_power_limit:
			wave_spawn.append(selected_zombie)
			total_power += zombie_power_value
			curr_spare_slot -= 1
		elif curr_wave_power_limit - total_power < min_power:
			for i in range(curr_wave_power_limit - total_power):
				wave_spawn.append(CharacterRegistry.ZombieType.Z001Norm)
				total_power += zombie_power[CharacterRegistry.ZombieType.Z001Norm]
				curr_spare_slot -= 1
			continue
		else:
			continue

	return wave_spawn

#endregion

#endregion

#region 大波僵尸时生成特殊僵尸
## 大波僵尸时创建特殊僵尸
## [is_final:bool] 是否为最后一波
func spawn_special_zombie_in_big_wave(is_final:=false):
	## 珊瑚僵尸,若有水路自动创建,没有则不创建
	if is_final and (not expedition_mode or not expedition_coral.is_empty()):
		if not zombie_manager.is_ice:
			print("生成珊瑚僵尸")
			spawn_sea_weed_zombies()
		else:
			print("被冰冻无法生成珊瑚僵尸")
	## 如果有蹦极僵尸
	if zombie_manager.is_bungi:
		spawn_bungi_zombies()

#region 珊瑚僵尸
## 最后一大波珊瑚僵尸
func spawn_sea_weed_zombies():
	var zombie_row_pool_i :Array[int]
	for i in range(zombie_manager.all_zombie_rows.size()):
		if zombie_manager.all_zombie_rows[i].zombie_row_type == CharacterRegistry.ZombieRowType.Pool:
			zombie_row_pool_i.append(i)
	if zombie_row_pool_i.is_empty():
		print("无水路,无法生成珊瑚僵尸")
		return

	for i in 3:
		var zombie_type: CharacterRegistry.ZombieType = CORAL_ZOMBIES.pick_random() if expedition_coral.is_empty() else expedition_coral[i]
		var lane:int= zombie_row_pool_i.pick_random()
		var wave := zombie_manager.zombie_wave_manager.curr_wave if expedition_mode else -1
		var zombie_sea_weed:Zombie000Base = wave_create_zombie(zombie_type, lane, wave, _zombie_seaweed)

		zombie_sea_weed.global_position.x = randf_range(500, 750)

## 珊瑚僵尸
func _zombie_seaweed(z:Zombie001Norm):
	z.is_seaweed = true
#endregion

#region 蹦极僵尸
func spawn_bungi_zombies():
	## 选择plant_cell
	var num_bungi_rand:int = randi_range(range_num_bungi.x, range_num_bungi.y)
	var all_cell_have_plant: Array[PlantCell] = zombie_manager.main_game.plant_cell_manager.get_cell_have_plant().filter(
		func(cell: PlantCell): return not cell.has_graft_bungee_guard())
	var num_bungi_res:int = min(num_bungi_rand, all_cell_have_plant.size())
	## 打乱顺序
	all_cell_have_plant.shuffle()
	## 蹦极僵尸选中的plant_cell
	var all_cell_be_bungi = all_cell_have_plant.slice(0, num_bungi_res)
	## 生成蹦极僵尸
	for plant_cell:PlantCell in all_cell_be_bungi:
		spawn_bungi_on(plant_cell)

func spawn_bungi_on(plant_cell: PlantCell) -> void:
	if plant_cell.has_graft_bungee_guard():
		return
	var lane: int = plant_cell.row_col.x
	var init_data := {
		Zombie000Base.E_ZInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsNorm,
		Zombie000Base.E_ZInitAttr.Lane: lane,
		Zombie000Base.E_ZInitAttr.CurrWave: zombie_manager.zombie_wave_manager.curr_wave if expedition_mode else -1,
	}
	var row: ZombieRow = zombie_manager.all_zombie_rows[lane]
	zombie_manager.create_norm_zombie(
		CharacterRegistry.ZombieType.Z021Bungi,
		row, init_data,
		Vector2(plant_cell.global_position.x + plant_cell.size.x / 2, row.zombie_create_position.global_position.y),
		GlobalUtils.create_bungi.bind(plant_cell)
	)

#endregion

#endregion
