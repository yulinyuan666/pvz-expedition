extends CardBase
class_name Card

const BattleReadout = preload("res://scripts/ui/battle_readout.gd")

@onready var character_static: Node2D = $CardBg/CharacterStatic
@onready var short_cut: Label = $ShortCut
@onready var button: Button = $Button

## 是否为图鉴卡片
var is_almanac_card:bool= false
var is_fleeting := false
var potion_awake := false
var pesticide_treated := false

var _is_cooling : bool = false		# 是否正在冷却
var is_sun_enough: bool = true		# 阳光是否足够
var _cool_timer : float				# 冷却计时器
var is_can_click := true		## 是否可以点击
var tween_blink:Tween
var cooldown_flash: Tween
var cooldown_readout: BattleReadout
var expedition_level_badge: Label
var expedition_support_badge: Label
var displayed_expedition_level := 0
#region 开局选卡相关
## 开局选择卡片时 是否被选中
var is_choosed_pre_card := false
var card_candidate_container:CardCandidateContainer
#endregion
## 模仿者材质
const IMITATER = preload("res://shader_material/imitater.tres")

## 点击信号,选卡时使用该信号(种植点击使用时间总线)
signal signal_card_click(card:Card)
## 卡片种植完成后信号，生成卡片所在卡槽连接该信号
@warning_ignore("unused_signal")
signal signal_card_use_end(card:Card)

func _ready() -> void:
	super()
	if button.tooltip_text == RoguelikeRun.Rules.PLANTS.get(card_plant_type, ""):
		button.tooltip_text = ""
	_cool_mask.value = 0
	button.gui_input.connect(_on_cooldown_gui_input)
	if is_imitater:
		character_static.material = IMITATER.duplicate()
		for child in character_static.get_children():
			GlobalUtils.node_use_parent_material(child)

func update_expedition_level(level: int, slot_index := -1, preserve_elapsed := false) -> void:
	var base_cooldown: float = Global.character_registry.get_plant_info(card_plant_type, CharacterRegistry.PlantInfoAttribute.CoolTime)
	var tags: Variant = RoguelikeRun.plant_tags(card_plant_type, false) if is_fleeting else null
	var cooldown := RoguelikeRun.plant_cooldown(card_plant_type, base_cooldown, level, slot_index, pesticide_treated, false, tags)
	if not is_equal_approx(cool_time, cooldown):
		if _is_cooling and cool_time > 0.0:
			if preserve_elapsed:
				_cool_timer = maxf(0.0, _cool_timer + cooldown - cool_time)
			else:
				_cool_timer *= cooldown / cool_time
		cool_time = cooldown
		if _is_cooling:
			if is_zero_approx(_cool_timer):
				set_card_cool_end()
				judge_card_ready()
			else:
				_cool_mask.value = _cool_timer

	if level == displayed_expedition_level:
		return
	displayed_expedition_level = level
	if level <= 1:
		if is_instance_valid(expedition_level_badge):
			expedition_level_badge.hide()
		return
	var level_color := RoguelikeRun.Rules.plant_level_color(level)
	var outline_color := RoguelikeRun.Rules.plant_level_outline_color(level)
	if not is_instance_valid(expedition_level_badge):
		expedition_level_badge = Label.new()
		expedition_level_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		expedition_level_badge.add_theme_font_override("font", preload("uid://dqb8lum530s2f"))
		expedition_level_badge.add_theme_font_size_override("font_size", 13)
		expedition_level_badge.add_theme_constant_override("outline_size", 3)
		expedition_level_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(expedition_level_badge)
		expedition_level_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		expedition_level_badge.offset_left = -30.0
		expedition_level_badge.offset_right = -4.0
		expedition_level_badge.offset_top = 7.0
		expedition_level_badge.offset_bottom = 24.0
	expedition_level_badge.text = "%d级" % level
	expedition_level_badge.add_theme_color_override("font_color", level_color)
	expedition_level_badge.add_theme_color_override("font_outline_color", outline_color)
	expedition_level_badge.show()

func update_expedition_support() -> void:
	var supported := RoguelikeRun.SupportModifiers.is_support(card_plant_type)
	if not is_instance_valid(expedition_support_badge):
		if not supported:
			return
		expedition_support_badge = Label.new()
		expedition_support_badge.name = "SupportBadge"
		expedition_support_badge.text = "支援"
		expedition_support_badge.position = Vector2(3, 6)
		expedition_support_badge.add_theme_font_override("font", preload("uid://dqb8lum530s2f"))
		expedition_support_badge.add_theme_font_size_override("font_size", 9)
		expedition_support_badge.add_theme_color_override("font_color", Color("#d3f6ae"))
		expedition_support_badge.add_theme_color_override("font_outline_color", Color("#26351c"))
		expedition_support_badge.add_theme_constant_override("outline_size", 3)
		expedition_support_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(expedition_support_badge)
	expedition_support_badge.visible = supported


func setup_fleeting(awake := false) -> void:
	is_fleeting = true
	potion_awake = awake
	var priced := RoguelikeRun.has_curse(RoguelikeRun.Curses.PRICE_FLOOR)
	sun_cost = 25 if priced else 0
	cool_time = 0.0
	set_card_cool_end()
	card_ready()
	if priced:
		judge_sun_enough(Global.main_game.card_manager.card_slot_battle.sun_value)
	button.tooltip_text = "可花费 25 阳光种植一次。" if priced else "可立即免费种植一次。"
	if awake:
		button.tooltip_text += "　白天也能直接生效。"
		add_potion_marker("免豆", Color("#f2daff"))


func apply_pesticide(slot: int) -> void:
	if not pesticide_treated:
		pesticide_treated = true
		var level := RoguelikeRun.effective_card_level(card_plant_type, RoguelikeRun.plant_level(card_plant_type), [], not is_fleeting)
		update_expedition_level(level, slot)
		var drop := TextureRect.new()
		drop.name = "PesticideMarker"
		drop.texture = preload("res://assets/image/garden/waterdrop.png")
		drop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		drop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		drop.position = Vector2(4, 42)
		drop.size = Vector2(12, 15)
		drop.modulate = Color("#cbff79")
		drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(drop)
	reduce_remaining_cooldown(_cool_timer)
	flash_cooldown_change()


func add_potion_marker(words: String, color: Color) -> void:
	var mark := Label.new()
	mark.name = "PotionMarker"
	mark.position = Vector2(3, 48)
	mark.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	mark.add_theme_font_size_override("font_size", 11)
	mark.add_theme_color_override("font_color", color)
	mark.add_theme_color_override("font_outline_color", Color("#272019"))
	mark.add_theme_constant_override("outline_size", 3)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.text = words
	add_child(mark)


func reset_expedition_price() -> void:
	var level := RoguelikeRun.plant_level(card_plant_type)
	var base_cost: int = Global.character_registry.get_plant_info(card_plant_type, CharacterRegistry.PlantInfoAttribute.SunCost)
	sun_cost = RoguelikeRun.Rules.plant_level_price(base_cost, level)
	update_expedition_level(level)
	update_expedition_support()

## 设置卡片为图鉴卡片
func set_almanac_card():
	is_almanac_card = true

## 改变卡片的冷却时间（测试时使用）
func card_change_cool_time(new_cool_time:float):
	self.cool_time = new_cool_time
	_cool_mask.value = 0

## 设置卡片冷却时间并开始冷却
func set_card_cool_time_start_cool(new_cool_time:float):
	self.cool_time = new_cool_time
	_cool_mask.value = cool_time
	card_cool()

## 设置卡片禁用(不冷却)
func set_card_disable():
	self.cool_time = 1
	_cool_mask.value = cool_time
	_is_cooling = false
	_cool_mask.visible = true
	is_can_click = false

## 传送带卡槽初始化卡片
func card_init_conveyor_belt():
	_cool_mask.value = 0
	sun_cost = 0


## 卡片冷卻
func _process(delta: float) -> void:
	if _is_cooling:
		_cool_timer -= delta
		_cool_mask.value = _cool_timer
		# 卡片冷却完成
		if _cool_timer <= 0:
			_is_cooling = false
			judge_card_ready()
	if is_instance_valid(cooldown_readout) and cooldown_readout.visible:
		update_cooldown_readout()


func _on_cooldown_gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if not _is_cooling or is_almanac_card or card_plant_type == 0 or not is_instance_valid(Global.main_game):
		return
	if Global.main_game.main_game_progress != MainGameManager.E_MainGameProgress.MAIN_GAME:
		return
	if not is_instance_valid(cooldown_readout):
		cooldown_readout = BattleReadout.new()
		cooldown_readout.name = "CooldownReadout"
		add_child(cooldown_readout)
		cooldown_readout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cooldown_readout.offset_bottom = -13.0
	update_cooldown_readout()
	cooldown_readout.reveal()


func update_cooldown_readout() -> void:
	cooldown_readout.text = "%.1f秒" % (ceilf(maxf(_cool_timer, 0.0) * 10.0) / 10.0)

## 修改阳光时会调用
func judge_sun_enough(curr_sun_value):
	# 判断阳光是否足够
	is_sun_enough = RoguelikeRun.can_afford_plant(curr_sun_value, sun_cost)
	judge_card_ready()

## 判断卡片是否可以点击
func judge_card_ready():
	# 阳光充足 且 卡片冷却完成
	if is_sun_enough and not _is_cooling:
		## 紫卡并且不能种植
		if is_purple_card and not plant_condition.judge_purple_card_can_plant(Global.main_game.plant_cell_manager.all_plant_cells, card_plant_type):
			card_not_can_click()
		else:
			card_ready()
	else:
		card_not_can_click()

func reduce_remaining_cooldown(amount: float) -> void:
	if not _is_cooling:
		return
	_cool_timer = maxf(0.0, _cool_timer - amount)
	_cool_mask.value = _cool_timer
	if is_zero_approx(_cool_timer):
		set_card_cool_end()
		judge_card_ready()

func reduce_and_flash_cooldown(amount: float) -> void:
	if not _is_cooling or amount <= 0.0:
		return
	reduce_remaining_cooldown(amount)
	flash_cooldown_change()

func flash_cooldown_change() -> void:
	if cooldown_flash != null:
		cooldown_flash.kill()
	card_bg.self_modulate = Color(1.18, 1.10, 0.76)
	cooldown_flash = create_tween().set_ignore_time_scale(true)
	cooldown_flash.tween_property(card_bg, "self_modulate", Color.WHITE, 0.25)

func set_card_cool_end():
	_cool_timer = 0
	_cool_mask.value = _cool_timer
	_is_cooling = false

## 卡片可以点击
func card_ready():
	_cool_mask.visible = false
	is_can_click = true

## 卡片不可以点击
func card_not_can_click():
	_cool_mask.visible = true
	is_can_click = false

## 卡片开始冷却
func card_cool():
	_is_cooling = true
	_cool_mask.visible = true
	_cool_timer = cool_time
	_cool_mask.value = cool_time
	is_can_click = false

## 点击卡片时
func _on_button_pressed() -> void:
	## 如果为图鉴卡片
	if is_almanac_card:
		signal_card_click.emit()
		return
	if is_instance_valid(RoguelikeRun.potion_belt) and RoguelikeRun.potion_belt.select_card(self):
		return

	## 如果时主游戏场景,并且游戏中
	if is_instance_valid(Global.main_game) and Global.main_game.main_game_progress == MainGameManager.E_MainGameProgress.MAIN_GAME:
		## 可以点击
		if is_can_click:
			EventBus.push_event("main_game_click_card", [self])
		else:
			SoundManager.play_other_SFX(BattleReadout.CUE)
	else:
		signal_card_click.emit()

## 快捷键设置
func set_shortcut(i:int):
	short_cut.text = str(i)
	short_cut.visible = true

func set_shortcut_disappear():
	short_cut.visible = false

#region 卡片闪烁
## 开始
func card_blink_start():
	# 如果已存在 tween，就先 kill 掉
	if tween_blink and tween_blink.is_valid():
		tween_blink.kill()
	tween_blink = create_tween()
	# 无限循环
	tween_blink.set_loops()  # 不传参数就是无限循环 :contentReference[oaicite:0]{index=0}

	# 淡出（透明度变为 0）
	tween_blink.tween_property(card_bg, "modulate:a", 0.5, 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 淡入（透明度变为 1）
	tween_blink.tween_property(card_bg, "modulate:a", 1.0, 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
## 暂停
func card_blink_pause():
	if tween_blink and tween_blink.is_running():
		tween_blink.pause()

## 重新启动
func card_blink_resume():
	if tween_blink and not tween_blink.is_running():
		tween_blink.play()
## 停止
func card_blink_completely_stop():
	if tween_blink and tween_blink.is_valid():
		tween_blink.kill()
		tween_blink = null
#endregion

#region 鼠标检测
func mouse_filter_start():
	button.mouse_filter = Control.MOUSE_FILTER_PASS

func mouse_filter_stop():
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE

#endregion
