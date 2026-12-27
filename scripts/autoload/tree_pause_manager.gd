extends Node

## 游戏暂停因素
enum E_PauseFactor {
	Menu,			## 菜单
	GameOver,		## 游戏结束
	ReChooseCard,
	Reward,		## 远征奖励
	Experiment,	## 实验工具
	PotionChoice,
}

var curr_pause_factor: Dictionary = {}

func _update_pause_state() -> void:
	var playing_reward_music: bool = curr_pause_factor.get(E_PauseFactor.Reward, false)
	get_tree().paused = curr_pause_factor.values().any(func(v): return v)
	SoundManager.set_bgm_paused(get_tree().paused and not playing_reward_music)
	if get_tree().paused:
		print("暂停游戏")
	else:
		print("继续游戏")

## 开始场景树暂停
func start_tree_pause(pause_factor: E_PauseFactor) -> void:
	curr_pause_factor[pause_factor] = true
	_update_pause_state()

## 结束场景树暂停
func end_tree_pause(pause_factor: E_PauseFactor) -> void:
	curr_pause_factor[pause_factor] = false
	_update_pause_state()

## 清除所有暂停因素
func end_tree_pause_clear_all_pause_factors() -> void:
	curr_pause_factor.clear()
	_update_pause_state()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
	var game: MainGameManager = Global.main_game
	if not is_instance_valid(game) or game.main_game_progress != MainGameManager.E_MainGameProgress.MAIN_GAME:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var belt := RoguelikeRun.potion_belt
		if not get_tree().paused and (not is_instance_valid(belt) or not belt.blocks_world_input(get_viewport().get_mouse_position())):
			# Let a directly clicked sun handle its pickup before sweeping the rest.
			game.collect_suns_after_click.call_deferred()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if curr_pause_factor.get(E_PauseFactor.PotionChoice, false):
		return
	var belt := RoguelikeRun.potion_belt
	if key == KEY_ESCAPE and is_instance_valid(belt) and belt.target_slot >= 0:
		belt.cancel_targeting()
		get_viewport().set_input_as_handled()
		return
	if key == KEY_BRACKETRIGHT and RoguelikeRun.in_battle() and not RoguelikeRun.expedition_browser_open():
		get_viewport().set_input_as_handled()
		RoguelikeRun.toggle_modifier_library()
	elif key == KEY_ESCAPE and is_instance_valid(RoguelikeRun.modifier_library) and not RoguelikeRun.reward_modal_open():
		get_viewport().set_input_as_handled()
		SoundManager.play_ui_sfx(&"buttonclick")
		RoguelikeRun.modifier_library.go_back()
	elif key == KEY_SPACE:
		if curr_pause_factor.get(E_PauseFactor.Experiment, false) or curr_pause_factor.get(E_PauseFactor.Reward, false):
			return
		var menu := game.get_node_or_null("%MainGameMenuOptionDialog") as MainGameMenuOptionDialog
		if menu != null:
			menu.toggle_pause_menu()
		get_viewport().set_input_as_handled()
	elif (key == KEY_QUOTELEFT or event.unicode == 126) and OS.is_debug_build() and not get_tree().paused and RoguelikeRun.in_battle() and not RoguelikeRun.in_experiment():
		get_viewport().set_input_as_handled()
		game.create_trophy(Vector2.ZERO)
