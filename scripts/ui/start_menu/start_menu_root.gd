extends Control
class_name StartMenuRoot

@onready var dialog: Dialog = $Dialog
@export var bgm:AudioStream
@onready var user: User = $User


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$Cloud/AnimationPlayer.play("Idle")
	$BG_Right/Leaf/AnimationPlayer.play("Idle")
	$AnimationPlayer.play("Idle")

	SoundManager.setup_ui_start_menu_sound(self)
	SoundManager.play_bgm(bgm)

	Global.time_scale = 1.0
	Engine.time_scale = Global.time_scale
	var console_button := Button.new()
	console_button.name = "SpawnConsoleButton"
	RoguelikeRun.RunPanel.style_button(console_button, "控制台", 35, true)
	console_button.position = Vector2(26, 520)
	console_button.size = Vector2(118, 35)
	add_child(console_button)
	SoundManager.connect_ui_click(console_button, &"buttonclick")
	console_button.pressed.connect(RoguelikeRun.open_spawn_console)

	var tutorial := CheckButton.new()
	tutorial.name = "DaveTutorialToggle"
	RoguelikeRun.RunPanel.style_button(tutorial, "触发教程", 35, true)
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		tutorial.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	tutorial.position = console_button.position - Vector2(0, 40)
	tutorial.size = Vector2(150, 35)
	tutorial.set_pressed_no_signal(RoguelikeRun.Spawns.tutorial_enabled())
	tutorial.toggled.connect(func(enabled: bool):
		if not RoguelikeRun.Spawns.set_tutorial_enabled(enabled):
			tutorial.set_pressed_no_signal(not enabled)
			SoundManager.play_other_SFX("buzzer"))
	add_child(tutorial)
	SoundManager.connect_ui_click(tutorial, &"buttonclick")

## 花园需要浇水
var garden_need_water:=true

## 功能未实现
func _unrealized():
	dialog.appear_dialog()

## 开始游戏
func _on_button_1_pressed() -> void:
	RoguelikeRun.start_expedition()


## 迷你游戏
func _on_button_2_pressed() -> void:
	Global.game_para = null
	get_tree().change_scene_to_file(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.ChooseLevelMiniGame])

## 解密模式
func _on_button_3_pressed() -> void:
	Global.game_para = null
	get_tree().change_scene_to_file(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.ChooseLevelPuzzle])

## 实验模式
func _on_button_4_pressed() -> void:
	RoguelikeRun.start_experiment()

#region 选项
func _on_option_button_1_pressed() -> void:
	$StartMenuOptionDialog.appear_menu()


func _on_option_button_2_pressed() -> void:
	$Dialog_Help.appear_dialog()

## 退出游戏
func _on_option_button_3_pressed() -> void:
	get_tree().quit()


func _on_full_screen_button_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
#endregion


## 花园
func _on_item_button_1_pressed() -> void:
	get_tree().change_scene_to_file(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.Garden])

## 图鉴
func _on_item_button_2_pressed() -> void:
	get_tree().change_scene_to_file(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.Almanac])

## 商店
func _on_item_button_3_pressed() -> void:
	get_tree().change_scene_to_file(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.Store])

## 点击用户更新时
func _on_button_update_user_pressed() -> void:
	user.visible = true


