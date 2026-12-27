extends Node2D
class_name MainGameHome

@onready var area_2d_home: Area2D = $Area2DHome

@onready var door_downs: Array[Sprite2D] = [
	$Door/DoorDown/Background1GameoverInteriorOverlay,
	$Door/DoorDown/Background2GameoverInteriorOverlay,
	$Door/DoorDown/Background3GameoverInteriorOverlay,
	$Door/DoorDown/Background4GameoverInteriorOverlay,
	null,
]

@onready var door_masks: Array[Sprite2D] = [
	$Door/DoorMask/Background1GameoverMask,
	$Door/DoorMask/Background2GameoverMask,
	$Door/DoorMask/Background3GameoverMask,
	$Door/DoorMask/Background4GameoverMask,
	$Door/DoorMask/Background5GameoverMask
]

## 根据当前背景初始化房门
func init_home(game_BG: ConstLevelData.GameBg):
	if is_instance_valid(door_downs[game_BG]):
		## 打开房门
		door_downs[game_BG].visible = true
	door_masks[game_BG].visible = true

## 僵尸进房
func _on_area_2d_home_area_entered(area: Area2D) -> void:
	var zombie := area.owner as Zombie000Base
	if is_instance_valid(zombie):
		resolve_home_entry.call_deferred(weakref(zombie))


func resolve_home_entry(entry: WeakRef) -> void:
	var zombie := entry.get_ref() as Zombie000Base
	# The home and mower can report the same fast zombie in one physics step.
	if not is_instance_valid(zombie) or zombie.is_queued_for_deletion() or zombie.is_death or zombie.is_hypno:
		return
	var game: MainGameManager = Global.main_game
	if not is_instance_valid(game) or game.main_game_progress == MainGameManager.E_MainGameProgress.GAME_OVER:
		return
	if game.game_item_manager.gim_lawn_mover.intercept_home_entry(zombie):
		return
	EventBus.push_event("zombie_go_home", [zombie])

## 僵尸无法进房，禁用房子
func disable_home():
	area_2d_home.monitoring = false
