extends Node
class_name GIM_LawnMover

@onready var game_item_manager: GameItemManager = %GameItemManager

## 小推车类型
enum E_LawnMoverType{
	LawnMover,
	PoolCleaner,
	RoofCleaner,
}

## 小推车场景
const LawnMoverSecneMap = {
	E_LawnMoverType.LawnMover : preload("res://scenes/item/game_scenes_item/lawn_mover/lawn_mower.tscn"),
	E_LawnMoverType.PoolCleaner : preload("res://scenes/item/game_scenes_item/lawn_mover/pool_cleaner.tscn"),
	E_LawnMoverType.RoofCleaner : preload("res://scenes/item/game_scenes_item/lawn_mover/roof_cleaner.tscn")
}

## 所有场景中的小推车类型
const AllLawnMoverTypeFromGameScenes = {
	MainSceneRegistry.MainScenes.MainGameFront:[0,0,0,0,0],
	MainSceneRegistry.MainScenes.MainGameBack:[0,0,1,1,0,0],
	MainSceneRegistry.MainScenes.MainGameRoof:[2,2,2,2,2]
}

@onready var lawn_movers: Node2D = %LawnMovers
## 小推车生成的全局x位置
@export var GlobalXLawnMover:float = 20
var all_lawn_movers_type:Array = []
var all_lawn_movers_global_pos:Array[Vector2] = []
var all_lawn_movers:Array[LawnMover] = []

var game_scene:MainSceneRegistry.MainScenes
var mower_status: Dictionary[int, Label] = {}
const REPLACEMENT_DELAY := 15.0
const HOME_INTERCEPT_TRAVEL := 48.0

func _ready() -> void:
	game_scene = game_item_manager.game_para.game_sences
	## 补充小推车
	EventBus.subscribe("replenish_lawn_mover", replenish_lawn_mover)

## 初始化小推车
func init_lawn_movers() -> void:
	if game_item_manager.game_para.save_game_data_main_game != null :
		create_all_lawn_movers(game_item_manager.game_para.save_game_data_main_game.lawn_mover_manager_data["is_has_all_lawn_mover"])
	else:
		create_all_lawn_movers()

## 生成所有的小推车
func create_all_lawn_movers(is_has_all_lawn_mover:Array=[]):
	all_lawn_movers_type = AllLawnMoverTypeFromGameScenes[game_scene]

	print("创建小推车, 小推车类型", all_lawn_movers_type)
	assert(game_item_manager.main_game.zombie_manager.all_zombie_rows.size() == all_lawn_movers_type.size(), "小推车数量与僵尸行数量不一致")
	var deployed := RoguelikeRun.deploy_starting_mowers(all_lawn_movers_type.size())
	for lane in range(all_lawn_movers_type.size()):
		var zombie_row:ZombieRow = game_item_manager.main_game.zombie_manager.all_zombie_rows[lane]
		var global_pos_lawn_mover:Vector2 = Vector2(GlobalXLawnMover, zombie_row.zombie_create_position.global_position.y)
		all_lawn_movers_global_pos.append(global_pos_lawn_mover)
		var new_lawn_mover:LawnMover
		if deployed[lane] and (is_has_all_lawn_mover.is_empty() or is_has_all_lawn_mover[lane]):
			new_lawn_mover = create_lawn_mover(lane, all_lawn_movers_type[lane], all_lawn_movers_global_pos[lane])
		else:
			new_lawn_mover = null
		all_lawn_movers.append(new_lawn_mover)
		if RoguelikeRun.in_battle() and not RoguelikeRun.in_experiment():
			if not deployed[lane]:
				mark_unavailable(lane)
			if lane == RoguelikeRun.blocked_lane:
				var closed := Label.new()
				closed.text = "禁种"
				closed.mouse_filter = Control.MOUSE_FILTER_IGNORE
				closed.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
				closed.add_theme_font_size_override("font_size", 15)
				closed.add_theme_color_override("font_outline_color", Color("#302720"))
				closed.add_theme_constant_override("outline_size", 4)
				closed.z_index = lane * 50 + 41
				lawn_movers.add_child(closed)
				closed.global_position = global_pos_lawn_mover + Vector2(0, 8)

## 补充小推车
func replenish_lawn_mover():
	if RoguelikeRun.in_battle() and not RoguelikeRun.in_experiment():
		return
	if all_lawn_movers.is_empty():
		create_all_lawn_movers()
	else:
		for i in range(all_lawn_movers.size()):
			if is_instance_valid(all_lawn_movers[i]) and not all_lawn_movers[i].is_moving:
				continue
			else:
				var new_lawn_mover = create_lawn_mover(i, all_lawn_movers_type[i], all_lawn_movers_global_pos[i])
				all_lawn_movers[i] = new_lawn_mover

func status_label(lane: int) -> Label:
	if mower_status.has(lane):
		return mower_status[lane]
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("#fff0cc"))
	label.add_theme_color_override("font_outline_color", Color("#302720"))
	label.add_theme_constant_override("outline_size", 4)
	label.z_index = lane * 50 + 40
	lawn_movers.add_child(label)
	label.global_position = all_lawn_movers_global_pos[lane] + Vector2(-14, -26)
	mower_status[lane] = label
	return label


func mark_unavailable(lane: int) -> void:
	var label := status_label(lane)
	label.text = "无推车"
	label.modulate = Color("#b4b4b4")
	label.show()


func schedule_expedition_replacement(lane: int) -> void:
	var label := status_label(lane)
	label.modulate = Color.WHITE
	label.show()
	var delay := REPLACEMENT_DELAY * RoguelikeRun.Characters.mower_replacement_factor(RoguelikeRun.run_data.difficulty)
	label.text = "%02d 秒" % ceili(delay)
	var countdown := create_tween()
	countdown.tween_method(func(remaining: float): label.text = "%02d 秒" % ceili(remaining),
		delay, 0.0, delay)
	countdown.tween_callback(func():
		label.hide()
		if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.reserve_replacement_mower(lane):
			return
		all_lawn_movers[lane] = create_lawn_mover(lane, all_lawn_movers_type[lane], all_lawn_movers_global_pos[lane]))


## 生成一个小推车
func create_lawn_mover(lane:int, lawn_mover_type:E_LawnMoverType, global_pos:Vector2)->LawnMover:
	var new_lawn_mover:LawnMover = LawnMoverSecneMap[lawn_mover_type].instantiate()
	new_lawn_mover.lane = lane
	new_lawn_mover.z_index = lane * 50 + 40
	## 由于在ready中会检测屋顶，使用全局位置，因此在add_child之前修改其局部位置
	new_lawn_mover.position = global_pos - lawn_movers.global_position
	lawn_movers.add_child(new_lawn_mover)
	lawn_mover_appear(new_lawn_mover)
	return new_lawn_mover

## 小推车出现动画
func lawn_mover_appear(lawn_mover: LawnMover):
	var destination := lawn_mover.position
	lawn_mover.position.x -= 112.0
	lawn_mover.arriving = true
	var arrival := lawn_mover.create_tween()
	arrival.tween_property(lawn_mover, "position:x", destination.x, 0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arrival.tween_callback(func():
		lawn_mover.arriving = false
		lawn_mover.check_arrival_overlap())

func intercept_home_entry(zombie: Zombie000Base) -> bool:
	var lane := zombie.lane
	if lane < 0 or lane >= all_lawn_movers.size():
		return false
	var mower := all_lawn_movers[lane]
	if not is_instance_valid(mower) or mower.is_queued_for_deletion() or mower.arriving:
		return false
	if mower.global_position.x > all_lawn_movers_global_pos[lane].x + HOME_INTERCEPT_TRAVEL:
		return false
	if zombie is Zombie018Digger and not zombie.is_can_trigger_mower:
		return false
	if not mower.is_moving:
		mower.start_trigger_filter(zombie)
	if mower.is_moving and not zombie.is_death and not zombie.is_queued_for_deletion():
		mower._mower_run_one_zombie(zombie)
	return mower.is_moving


func get_save_game_data_lawn_mover_manager()->Dictionary:
	var save_game_data_lawn_mover:Dictionary = {}
	var is_has_all_lawn_mover:Array[bool] = []
	for i in range(all_lawn_movers.size()):
		if is_instance_valid(all_lawn_movers[i]) and not all_lawn_movers[i].is_moving:
			is_has_all_lawn_mover.append(true)
		else:
			is_has_all_lawn_mover.append(false)
	save_game_data_lawn_mover["is_has_all_lawn_mover"] = is_has_all_lawn_mover
	return save_game_data_lawn_mover
