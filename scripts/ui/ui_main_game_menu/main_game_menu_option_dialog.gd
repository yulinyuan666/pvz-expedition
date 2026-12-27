extends TextureRect
class_name MainGameMenuOptionDialog

const ExpeditionPanel = preload("res://scripts/roguelike/run_panel.gd")
var relic_entry: PVZButtonBase
var map_entry: PVZButtonBase
var plants_entry: PVZButtonBase
var mode_before_fullscreen := DisplayServer.WINDOW_MODE_WINDOWED

@onready var dialog: Dialog = $"../Dialog"

@onready var music_h_slider: HSlider = $Option/VBoxContainer/Music/HSlider
@onready var sound_h_slider: HSlider = $Option/VBoxContainer/SoundEffect/HSlider
@onready var time_scale_h_slider: HSlider = $Option/VBoxContainer/TimeScale/HSlider
@onready var fullscreen_toggle: CheckButton = $Option/VBoxContainer/FullScreen/CheckButton
@onready var time_sacle_label: Label = $Option/VBoxContainer/TimeScale/Label
@onready var canvas_layer_console: CanvasLayerConsole = %CanvasLayerConsole
## 图鉴场景所在的画布层
@onready var canvas_layer_almanac: CanvasLayer = %CanvasLayerAlmanac


func _ready() -> void:
	## 为按钮添加音效
	SoundManager.setup_ui_buttons(self, &"gravebutton", $Return)
	## 连接滑轨信号
	music_sound_signal(music_h_slider, AudioServer.get_bus_index("BGM"))
	music_sound_signal(sound_h_slider, AudioServer.get_bus_index("SFX"))
	time_sacle_signal(time_scale_h_slider)
	fullscreen_toggle.toggled.connect(toggle_fullscreen)
	sync_fullscreen_toggle()
	time_sacle_label.text = "倍速 " + str(Global.time_scale) + " 倍"
	relic_entry = add_expedition_button("RoguelikeRelics", "词条", "查看本局词条", RoguelikeRun.show_relic_inventory)
	map_entry = add_expedition_button("RoguelikeMap", "地图", "查看本层路线", RoguelikeRun.show_map_from_pause)
	plants_entry = add_expedition_button("RoguelikePlants", "植物", "查看本局植物和等级", RoguelikeRun.show_plants_from_pause)


func add_expedition_button(id: String, label: String, hint: String, action: Callable) -> PVZButtonBase:
	var settings: PVZButtonBase = $Option/Button4
	var entry := PVZButtonBase.new()
	entry.name = id
	entry.size = settings.size
	entry.focus_mode = settings.focus_mode
	entry.mouse_filter = settings.mouse_filter
	entry.add_child(settings.get_node("Panel").duplicate())
	var caption: Label = settings.get_node("Label").duplicate()
	caption.text = label
	entry.add_child(caption)
	entry.tooltip_text = hint
	entry.pressed.connect(action.bind(self))
	entry.hide()
	$Option.add_child(entry)
	SoundManager.connect_ui_click(entry, &"gravebutton")
	return entry


func music_sound_signal(h_slider: HSlider, bus_index):
	h_slider.value = SoundManager.get_volum(bus_index)
	h_slider.value_changed.connect(func (v:float):
		SoundManager.set_volume(bus_index, v)
		Global.config_service.save_config()
	)


func time_sacle_signal(h_slider: HSlider):
	h_slider.value_changed.connect(func (v:float):
		Global.time_scale = v
		time_sacle_label.text = "倍速 " + str(Global.time_scale) + " 倍"
		Engine.time_scale = Global.time_scale
		)

func sync_fullscreen_toggle() -> void:
	var mode := DisplayServer.window_get_mode()
	fullscreen_toggle.set_pressed_no_signal(mode in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN])


func toggle_fullscreen(enabled: bool) -> void:
	var mode := DisplayServer.window_get_mode()
	if enabled:
		if mode in [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_MAXIMIZED]:
			mode_before_fullscreen = mode
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(mode_before_fullscreen)
	sync_fullscreen_toggle.call_deferred()


## 出现菜单
var pause_menu_transition := false

func toggle_pause_menu() -> void:
	if RoguelikeRun.expedition_browser_open():
		SoundManager.play_ui_sfx(&"buttonclick")
		RoguelikeRun.close_expedition_browser()
		return
	if is_instance_valid(RoguelikeRun.relic_inventory):
		SoundManager.play_ui_sfx(&"buttonclick")
		RoguelikeRun.close_relic_inventory()
		return
	if visible:
		return_button_pressed()
	else:
		appear_menu()

func appear_menu():
	if visible or pause_menu_transition or (RoguelikeRun.in_battle() and RoguelikeRun.ending):
		return
	pause_menu_transition = true
	SoundManager.play_ui_sfx(&"pause")
	await get_tree().create_timer(0.1).timeout
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Menu)

	sync_fullscreen_toggle()
	var expedition := RoguelikeRun.in_battle()
	var has_map := expedition and not RoguelikeRun.in_experiment()
	relic_entry.visible = expedition
	map_entry.visible = has_map
	plants_entry.visible = has_map
	if expedition:
		layout_buttons([$Option/Button1, $Option/Button4, relic_entry], [88.0, 88.0, 88.0], 124.0)
		$Option/Button1/Label.text = "图鉴"
		$Option/Button4/Label.text = "设置"
	if has_map:
		layout_buttons([map_entry, plants_entry], [132.0, 132.0], 167.0)
		layout_buttons([$Option/Button2, $Option/Button3], [132.0, 132.0], 210.0)
	$Option/Button2/Label.text = "重新开始此关" if expedition else "重新开始"

	visible = true
	pause_menu_transition = false
	#mouse_filter = Control.MOUSE_FILTER_STOP

func layout_buttons(buttons: Array[Control], widths: Array[float], y: float) -> void:
	const GAP := 8.0
	var row_width := GAP * (buttons.size() - 1)
	for width in widths:
		row_width += width
	var left: float = ($Option.size.x - row_width) * 0.5
	for index in buttons.size():
		buttons[index].size.x = widths[index]
		buttons[index].position = Vector2(left, y)
		left += widths[index] + GAP


## 关闭菜单
func return_button_pressed():
	if not visible or pause_menu_transition:
		return
	pause_menu_transition = true
	SoundManager.play_ui_sfx(&"pause")
	await get_tree().create_timer(0.1).timeout
	visible = false

	TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Menu)
	pause_menu_transition = false
	#mouse_filter = Control.MOUSE_FILTER_IGNORE

## 图鉴
func encyclopedia():
	var almance_node = load(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.Almanac]).instantiate()
	canvas_layer_almanac.add_child(almance_node)


## 重新开始
func resume_game():
	if RoguelikeRun.in_experiment():
		RoguelikeRun.begin_level()
		return
	if RoguelikeRun.in_battle():
		confirm_abandon(true)
		return
	EventBus.push_event("change_is_mouse_visibel_on_hammer", true)

	Global.main_game.re_main_game()

	TreePauseManager.end_tree_pause_clear_all_pause_factors()
	Global.time_scale = 1.0
	Engine.time_scale = Global.time_scale
	get_tree().reload_current_scene()


## 返回主菜单
func return_main_menu():
	if RoguelikeRun.in_experiment():
		RoguelikeRun.to_menu()
		return
	if RoguelikeRun.in_battle():
		confirm_abandon(false)
		return
	EventBus.push_event("change_is_mouse_visibel_on_hammer", true)
	TreePauseManager.end_tree_pause_clear_all_pause_factors()
	Global.time_scale = 1.0
	Engine.time_scale = Global.time_scale
	get_tree().change_scene_to_file(Global.main_scene_registry.MainScenesMap[MainSceneRegistry.MainScenes.StartMenu])

## 功能未实现
func _unrealized():
	dialog.appear_dialog()

## 出现控制台
func _on_button_console_pressed() -> void:
	canvas_layer_console.appear_canvas_layer_control()


func confirm_abandon(restart: bool) -> void:
	var warning := ConfirmationDialog.new()
	ExpeditionPanel.style_confirmation(warning)
	warning.dialog_text = "重新开始此关并返回选卡？本关战斗进度会重置。" if restart else "放弃本局远征并回主菜单？"
	add_child(warning)
	warning.confirmed.connect(func():
		if restart:
			RoguelikeRun.restart_current_level()
		else:
			RoguelikeRun.abandon_run()
		warning.queue_free()
	)
	warning.canceled.connect(warning.queue_free)
	warning.popup_centered()
