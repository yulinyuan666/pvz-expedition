extends Control
class_name UIRemindWord

@onready var ready_plant: TextureRect = $Ready
@onready var set_plant: TextureRect = $Set
@onready var plant: TextureRect = $Plant
@onready var approaching: TextureRect = $Approaching
@onready var final_wave: TextureRect = $FinalWave
@onready var zombies_won: TextureRect = $ZombiesWon


## 准备放置植物
func ready_set_plant() -> void:
	visible = true
	SoundManager.play_other_SFX("readysetplant")
	for node in [ready_plant, set_plant, plant]:
		node.visible = true
		await get_tree().create_timer(0.6, false).timeout  # 等待 1 秒
		node.visible = false
	visible = false


## 僵尸靠近
func zombie_approach(final:bool) -> void:
	visible = true
	SoundManager.play_other_SFX("hugewave")
	approaching.visible = true
	await get_tree().create_timer(4, false).timeout  # 等待 4 秒
	approaching.visible = false
	await get_tree().create_timer(2, false).timeout  # 等待 2 秒
	if final:
		# SFX 最后一波红字音效
		SoundManager.play_other_SFX("finalwave")
		final_wave.visible = true
		await get_tree().create_timer(3, false).timeout  # 等待 3 秒
		final_wave.visible = false

	visible = false

var expedition_notice := 0


func expedition_approach(final: bool) -> void:
	expedition_notice += 1
	var notice := expedition_notice
	visible = true
	approaching.visible = not final
	final_wave.visible = final
	SoundManager.play_other_SFX("finalwave" if final else "hugewave")
	await get_tree().create_timer(1.35, false).timeout
	if notice == expedition_notice:
		approaching.hide()
		final_wave.hide()
		hide()


## 僵尸获胜
func zombie_won_word_appear(return_to_menu: Callable) -> void:
	expedition_notice += 1
	approaching.hide()
	final_wave.hide()
	visible = true
	zombies_won.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var back := Button.new()
	back.name = "DefeatReturnToMenu"
	back.process_mode = Node.PROCESS_MODE_ALWAYS
	RoguelikeRun.RunPanel.style_button(back, "返回主菜单", 43, true)
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	back.offset_left = -111
	back.offset_right = 111
	back.offset_top = -66
	back.offset_bottom = -23
	SoundManager.connect_ui_click(back, &"gravebutton")
	back.pressed.connect(return_to_menu)
	back.grab_focus()
