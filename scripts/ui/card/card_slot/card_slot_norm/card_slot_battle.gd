extends PanelContainer
## 出战卡槽
class_name CardSlotBattle

@onready var curr_sun_value: Label = $SunLabelControl/CurrSunValue
@onready var card_placeholder_ori: TextureRect = $CardUiList/CardPlaceholder_ori
@onready var card_ui_list: HBoxContainer = $CardUiList
@onready var marker_2d_sun_target: Marker2D = %Marker2DSunTarget

## 出战卡槽占位节点
var cards_placeholder:Array = []
## 出战卡片
var curr_cards : Array[Card]
## 阳光值
var sun_value:
	set(value):
		sun_value = value
		curr_sun_value.text = str(value)

		for card in curr_cards:
			card.judge_sun_enough(value)
		if RoguelikeRun.in_battle() and RoguelikeRun.has_curse(RoguelikeRun.Curses.PRICE_FLOOR):
			for card: Card in Global.main_game.card_manager.curr_temp_cards:
				if card.is_fleeting:
					card.judge_sun_enough(value)

func _ready() -> void:
	Global.config_service.signal_change_disappear_spare_card_placeholder.connect(judge_disappear_add_card_bar)
	EventBus.subscribe("test_change_sun_value", func(value): sun_value = value)
	EventBus.subscribe("add_sun_value", add_sun)
	EventBus.subscribe("update_card_purple_sun_cost", update_card_purple_sun_cost)


func _process(delta: float) -> void:
	if RoguelikeRun.single_use_modifiers.has_hypno_cooldown_boost():
		for card in curr_cards:
			card.reduce_remaining_cooldown(delta * RoguelikeRun.SingleUseModifiers.HYPNO_COOLDOWN_BONUS)


func add_sun(amount: int) -> void:
	if amount > 0 and RoguelikeRun.in_battle():
		amount = RoguelikeRun.Rules.round_sun_gain(RoguelikeRun.modify_sun_gain(amount))
	sun_value += amount
	if amount > 0:
		RoguelikeRun.on_sun_received(amount)


## 初始化出战卡槽，管理器调用
func init_card_slot_battle(max_choosed_card_num:int, sun:int):
	self.sun_value = sun
	for i in range(max_choosed_card_num):
		var cloned_card_placeholder = card_placeholder_ori.duplicate()
		card_ui_list.add_child(cloned_card_placeholder)

	card_placeholder_ori.free()		## 立即删除掉该节点，下面获取卡槽占位节点
	cards_placeholder = card_ui_list.get_children()
	## 更新阳光收集位置
	EventBus.push_event("update_marker_2d_sun_target", marker_2d_sun_target)

	return cards_placeholder

## 主游戏刷新卡片
func main_game_refresh_card():
	var expedition := RoguelikeRun.in_battle()
	if expedition:
		refresh_expedition_prices()
	else:
		update_card_purple_sun_cost()
	for i in range(curr_cards.size()):
		var card:Card = curr_cards[i]
		card.judge_sun_enough(sun_value)
		if expedition:
			card.set_shortcut_disappear()
		else:
			card.set_shortcut((i+1)%10)
		if not card.signal_card_use_end.is_connected(card_use_end.bind(card)):
			card.signal_card_use_end.connect(card_use_end.bind(card))
	judge_disappear_add_card_bar()

## 开始下一轮出战卡槽更新数据
func start_next_game_card_slot_battle_update():
	for i in range(curr_cards.size()):
		var card:Card = curr_cards[i]
		## 卡牌冷却结束,可以点击
		card.set_card_cool_end()
		card.card_ready()
		card.set_shortcut_disappear()
		if card.signal_card_use_end.is_connected(card_use_end.bind(card)):
			card.signal_card_use_end.disconnect(card_use_end.bind(card))

## 卡片种植后信号调用函数
func card_use_end(card:Card):
	## 减少阳光，卡片冷却
	var paid: int = card.sun_cost
	if paid < 0:
		add_sun(-paid)
	else:
		sun_value -= paid
	var expedition := RoguelikeRun.in_battle()
	var reset_cooldown := false
	if expedition:
		var planting_position: Vector2 = card.get_meta(&"expedition_planting_position", Vector2.ZERO)
		card.remove_meta(&"expedition_planting_position")
		var cell: PlantCell = card.get_meta(&"expedition_planting_cell", null) if card.has_meta(&"expedition_planting_cell") else null
		card.remove_meta(&"expedition_planting_cell")
		reset_cooldown = RoguelikeRun.on_plant_purchased(paid, self, planting_position, cell)
	if reset_cooldown or card.cool_time <= 0.0:
		card.set_card_cool_end()
		card.judge_sun_enough(sun_value)
	else:
		card.card_cool()
	if expedition:
		refresh_after_free_planting()


func record_fleeting_planting(position: Vector2, price := 0) -> void:
	if price > 0:
		sun_value -= price
	RoguelikeRun.on_plant_purchased(price, self, position)
	refresh_after_free_planting()


func refresh_after_free_planting() -> void:
	if RoguelikeRun.planted_count == 2 and RoguelikeRun.layer_count("first_two_free") > 0:
		refresh_expedition_prices()

#region 控制台相关
## 是否显示多余卡槽
func judge_disappear_add_card_bar():
	## 在游戏进行阶段
	if Global.main_game.main_game_progress == MainGameManager.E_MainGameProgress.MAIN_GAME:
		if Global.config_service.disappear_spare_card_Placeholder:
			if curr_cards.size() < cards_placeholder.size():
				for i in range(curr_cards.size(), cards_placeholder.size()):
					cards_placeholder[i].visible = false
		else:
			for i in range(cards_placeholder.size()):
				cards_placeholder[i].visible = true
	else:
		for i in range(cards_placeholder.size()):
			cards_placeholder[i].visible = true

#endregion

## 等待一帧(阳光减少)后 更新当前卡片的紫卡价格,每次植物种植或死亡时调用
func update_card_purple_sun_cost():
	await get_tree().process_frame
	if RoguelikeRun.in_battle():
		refresh_expedition_prices()
		return
	for card:Card in curr_cards:
		if card.is_purple_card and Global.main_game.plant_cell_manager.curr_plant_num.has(card.card_plant_type):
			card.sun_cost = Global.character_registry.get_plant_info(card.card_plant_type, CharacterRegistry.PlantInfoAttribute.SunCost) + 50 * Global.main_game.plant_cell_manager.curr_plant_num[card.card_plant_type]
			card.judge_sun_enough(sun_value)

func remove_expedition_cards(ids: Array) -> void:
	for card in curr_cards.duplicate():
		if card.card_plant_type in ids:
			curr_cards.erase(card)
			card.hide()
			card.queue_free()
	refresh_expedition_prices()
	RoguelikeRun.PultModifiers.refresh_plant_levels()
	RoguelikeRun.CombatModifiers.refresh_plants()


func refresh_expedition_prices(update_availability := true, preserve_elapsed_for := -1) -> void:
	for index in curr_cards.size():
		var card := curr_cards[index]
		var base: int = Global.character_registry.get_plant_info(card.card_plant_type, CharacterRegistry.PlantInfoAttribute.SunCost)
		var printed_price := base
		if card.is_purple_card:
			printed_price += 50 * Global.main_game.plant_cell_manager.curr_plant_num.get(card.card_plant_type, 0)
		card.sun_cost = RoguelikeRun.plant_price(base, printed_price, index, card.card_plant_type, [], false, 0, not card.is_fleeting)
		var level := RoguelikeRun.effective_card_level(card.card_plant_type, RoguelikeRun.plant_level(card.card_plant_type), [], not card.is_fleeting)
		card.update_expedition_level(level, index, card.card_plant_type == preserve_elapsed_for)
		card.update_expedition_support()
		if update_availability:
			card.judge_sun_enough(sun_value)
	if not update_availability and RoguelikeRun.in_battle():
		curr_sun_value.text = str(RoguelikeRun.start_sun(RoguelikeRun.run_data.level_index, curr_cards))
