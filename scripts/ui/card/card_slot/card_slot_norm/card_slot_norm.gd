extends Control
## 正常卡槽
class_name CardSlotNorm

## 临时卡片存放节点，避免卡片被挡住
@onready var temporary_card: Control = $TemporaryCard
## 待选卡槽
@onready var card_slot_candidate: CardSlotCandidate = $CardSlotCandidate
## 出战卡槽节点
@onready var card_slot_battle: CardSlotBattle = $CardSlotBattle
var support_drag: Card
var support_hover: Card
var support_labels: Array[Label] = []
var support_borders: Array[Control] = []
var support_preview_index := -2
var battle_rule_preview: PanelContainer


## 初始化出战卡槽，管理器调用
func init_card_slot_norm(game_para:ResourceLevelData):
	card_slot_battle.init_card_slot_battle(game_para.max_choosed_card_num, game_para.start_sun)

	for i in card_slot_candidate.all_card_candidate_containers_plant:
		var card:Card = card_slot_candidate.all_card_candidate_containers_plant[i].card
		card.signal_card_click.connect(_on_card_click.bind(card))
	for i in card_slot_candidate.all_card_candidate_containers_zombie:
		var card:Card = card_slot_candidate.all_card_candidate_containers_zombie[i].card
		card.signal_card_click.connect(_on_card_click.bind(card))
	for i in card_slot_candidate.all_card_candidate_containers_plant_imitater:
		var card:Card = card_slot_candidate.all_card_candidate_containers_plant_imitater[i].card
		card.signal_card_click.connect(_on_imitater_card_click.bind(card))

	## 初始化预选卡
	if game_para.pre_choosed_card_list_plant or game_para.pre_choosed_card_list_zombie:
		init_pre_choosed_card(game_para.pre_choosed_card_list_plant, game_para.pre_choosed_card_list_zombie)

# 重选上次卡片
func _on_re_card_button_pressed() -> void:
	SoundManager.play_ui_sfx(&"tap")
	if RoguelikeRun.in_battle():
		set_roguelike_selection(RoguelikeRun.suggested_loadout())
		return
	Global.save_service.load_selected_cards()
	for card_type_data:Dictionary in Global.global_game_state.selected_cards:
		if card_type_data.has("plant_type"):
			var plant_type:CharacterRegistry.PlantType = card_type_data["plant_type"]
			## 如果是模仿者
			if card_type_data.get("is_imitater", false):
				## 未选择模仿者时
				if not card_slot_candidate.card_imitater.is_be_choosed_imitater:
					card_slot_candidate.all_card_candidate_containers_plant_imitater[AllCards.plant_card_ids[plant_type]].card._on_button_pressed()
			else:
				if not card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[plant_type]].card.is_choosed_pre_card:
					card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[plant_type]].card._on_button_pressed()

		elif card_type_data.has("zombie_type"):
			var zombie_type:CharacterRegistry.ZombieType = card_type_data["zombie_type"]
			if not card_slot_candidate.all_card_candidate_containers_zombie[AllCards.zombie_card_ids[zombie_type]].card.is_choosed_pre_card:
				card_slot_candidate.all_card_candidate_containers_zombie[AllCards.zombie_card_ids[zombie_type]].card._on_button_pressed()



## 取消所有已选卡片
func _on_cancal_card_button_pressed() -> void:
	SoundManager.play_ui_sfx(&"tap")
	for i in range(card_slot_battle.curr_cards.size()-1, -1, -1):
		card_slot_battle.curr_cards[i]._on_button_pressed()

## 开始游戏按钮
func _on_texture_button_pressed() -> void:
	if RoguelikeRun.in_battle():
		if not choosing_expedition_cards() or is_instance_valid(RoguelikeRun.graft_panel):
			return
		if not RoguelikeRun.confirm_loadout(card_slot_battle.curr_cards):
			SoundManager.play_other_SFX("buzzer")
			return
		SoundManager.play_ui_sfx(&"buttonclick")
		EventBus.push_event("card_slot_norm_start_game")
		return
	## 卡槽正常选卡结束开始游戏
	SoundManager.play_ui_sfx(&"buttonclick")
	EventBus.push_event("card_slot_norm_start_game")
	#card_disconnect_click_in_choose()
	## 保存上次选卡
	Global.global_game_state.selected_cards.clear()
	for card:Card in card_slot_battle.curr_cards:
		var card_type_data:={}
		if card.card_plant_type != CharacterRegistry.PlantType.Null:
			card_type_data["plant_type"] = card.card_plant_type
			if card.is_imitater:
				card_type_data["is_imitater"] = true
		elif card.card_zombie_type != CharacterRegistry.ZombieType.Null:
			card_type_data["zombie_type"] = card.card_zombie_type
		else:
			print("error:当前卡牌类型不为植物也不为僵尸")
		Global.global_game_state.selected_cards.append(card_type_data)

	Global.save_service.save_selected_cards()

## 初始化系统预选卡
## 从AllCards中复制一张新卡,隐藏card_slot_candidate的卡片
func init_pre_choosed_card(card_type_list:Array[CharacterRegistry.PlantType], card_type_list_zombie:Array[CharacterRegistry.ZombieType]):
	for i in card_type_list.size():
		var card:Card
		var plant_type:CharacterRegistry.PlantType = card_type_list[i]
		var zombie_type:CharacterRegistry.ZombieType = card_type_list_zombie[i]
		var character_type:CharacterRegistry.CharacterType = GlobalUtils.get_character_type(plant_type, zombie_type)
		match character_type:
			CharacterRegistry.CharacterType.Plant:
				card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[plant_type]].card.visible = false
				card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[plant_type]].card.is_choosed_pre_card = true
				card = AllCards.all_plant_card_prefabs[plant_type].duplicate()
			CharacterRegistry.CharacterType.Zombie:
				card_slot_candidate.all_card_candidate_containers_zombie[AllCards.zombie_card_ids[zombie_type]].card.visible = false
				card_slot_candidate.all_card_candidate_containers_zombie[AllCards.zombie_card_ids[zombie_type]].card.is_choosed_pre_card = true
				card = AllCards.all_zombie_card_prefabs[zombie_type].duplicate()
			CharacterRegistry.CharacterType.Null:
				continue

		card_slot_battle.curr_cards.append(card)
		pre_choosed_card(card, card_slot_battle.cards_placeholder[len(card_slot_battle.curr_cards)-1])
	## 预选卡断开鼠标点击信号
	card_disconnect_click_in_choose()

## 游戏选卡阶段时，卡片被点击
func _on_card_click(card:Card):
	if RoguelikeRun.in_battle():
		if Global.main_game.main_game_progress != MainGameManager.E_MainGameProgress.CHOOSE_CARD:
			return
		if card.card_plant_type not in RoguelikeRun.available_loadout_plants():
			return
		if card.is_choosed_pre_card and card.card_plant_type == RoguelikeRun.locked_curse_plant:
			SoundManager.play_other_SFX("buzzer")
			return
	## 非选卡阶段直接返回
	if Global.main_game.main_game_progress != MainGameManager.E_MainGameProgress.CHOOSE_CARD\
		and Global.main_game.main_game_progress != MainGameManager.E_MainGameProgress.RE_CHOOSE_CARD:
		return
	# 如果card被选择，取消选取，后面的card向前移动
	if card.is_choosed_pre_card:
		SoundManager.play_ui_sfx(&"tap")
		card.is_choosed_pre_card = false
		var card_idx = card_slot_battle.curr_cards.find(card)
		card_slot_battle.curr_cards.erase(card)
		for i in range(card_idx, card_slot_battle.curr_cards.size()):
			move_card_to(card_slot_battle.curr_cards[i], card_slot_battle.cards_placeholder[i])
		move_card_to(card, card.card_candidate_container)
		if RoguelikeRun.in_battle():
			card.reset_expedition_price()

	## 如果没被选取，放在最后一位
	else:
		if card_slot_battle.curr_cards.size() >= card_slot_battle.cards_placeholder.size():
			SoundManager.play_other_SFX("buzzer")
			return
		else:
			SoundManager.play_ui_sfx(&"tap")
			card.is_choosed_pre_card = true
			card_slot_battle.curr_cards.append(card)
			move_card_to(card, card_slot_battle.cards_placeholder[card_slot_battle.curr_cards.size()-1])

	if RoguelikeRun.in_battle():
		card_slot_battle.refresh_expedition_prices(false)
		refresh_purple_hints()

## 游戏选卡阶段时，模仿者卡片被点击
func _on_imitater_card_click(card:Card):
	## 非选卡阶段直接返回
	if Global.main_game.main_game_progress != MainGameManager.E_MainGameProgress.CHOOSE_CARD\
		and Global.main_game.main_game_progress != MainGameManager.E_MainGameProgress.RE_CHOOSE_CARD:
		return
	# 如果card被选择，取消选取，后面的card向前移动
	if card.is_choosed_pre_card:
		SoundManager.play_ui_sfx(&"tap")
		card.is_choosed_pre_card = false
		var card_idx = card_slot_battle.curr_cards.find(card)
		card_slot_battle.curr_cards.erase(card)
		for i in range(card_idx, card_slot_battle.curr_cards.size()):
			move_card_to(card_slot_battle.curr_cards[i], card_slot_battle.cards_placeholder[i])
		await move_card_to(card, card_slot_candidate.card_imitater)
		card.reparent(card.card_candidate_container, false)
		card_slot_candidate.imitater_be_choosed_cancel()

	## 如果没被选取，放在最后一位
	else:
		if card_slot_battle.curr_cards.size() >= card_slot_battle.cards_placeholder.size():
			SoundManager.play_other_SFX("buzzer")
			card_slot_candidate.imitater_card_slot_disappear()
			return
		else:
			SoundManager.play_ui_sfx(&"tap")
			card.is_choosed_pre_card = true
			card_slot_battle.curr_cards.append(card)
			card.reparent(card_slot_candidate.card_imitater, false)
			move_card_to(card, card_slot_battle.cards_placeholder[card_slot_battle.curr_cards.size()-1])
			card_slot_candidate.imitater_be_choosed()
	if RoguelikeRun.in_battle():
		card_slot_battle.refresh_expedition_prices(false)


## 移动card到目标点位置
func move_card_to(card:Card, target_parent):
	card.button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.reparent(temporary_card)

	var tween = create_tween()
	tween.tween_property(card, "global_position", target_parent.global_position, 0.2) # 时间可以改短点

	await tween.finished
	card.reparent(target_parent)

	card.button.mouse_filter = Control.MOUSE_FILTER_PASS

## 选卡结束后，卡片断开连接，游戏开始后修改点击信号连接
func card_disconnect_click_in_choose():
	for card in card_slot_battle.curr_cards:
		if card.signal_card_click.is_connected(_on_card_click.bind(card)):
			card.signal_card_click.disconnect(_on_card_click.bind(card))

## 系统预选卡
func pre_choosed_card(card:Card, target_parent):
	target_parent.add_child(card)
	card.position = Vector2.ZERO
	#card.card_change_cool_time(0)

	## 罐子模式下系统预选卡无冷却
	if Global.main_game.game_para.is_pot_mode:
		if card.card_plant_type != CharacterRegistry.PlantType.Null:
			if Global.global_read_data.zero_cd_plnat_card_type_on_pot_mode.has(card.card_plant_type):
				card.card_change_cool_time(0)
		## 僵尸卡牌都无冷却
		elif card.card_zombie_type != CharacterRegistry.ZombieType.Null:
			card.card_change_cool_time(0)

### 预选卡隐藏对应待选卡槽的卡片(植物)
#func disappear_card_slot_candidate_plant(plant_type):
	#card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[plant_type]].card.visible = false
	#
### 预选卡隐藏对应待选卡槽的卡片(僵尸)
#func disappear_card_slot_candidate_zombie(zombie_type):
	#card_slot_candidate.all_card_candidate_containers_zombie[AllCards.zombie_card_ids[zombie_type]].card.visible = false

## 移动卡槽（出现或隐藏）
func move_card_slot_candidate(is_appeal:bool):
	var tween = create_tween()
	if is_appeal:
		tween.tween_property(card_slot_candidate, "position",Vector2(0, 89.0), 0.2) # 时间可以改短点
	else:
		tween.tween_property(card_slot_candidate, "position",Vector2(0, 615.0), 0.2) # 时间可以改短点

	await tween.finished

## 移动待选卡槽（出现或隐藏）
func move_card_slot_battle(is_appeal:bool, appeal_time:= 0.2):
	var tween = create_tween()
	if is_appeal:
		tween.tween_property(card_slot_battle, "position",Vector2(0, 0), appeal_time)
	else:
		tween.tween_property(card_slot_battle, "position",Vector2(0, -100.0), appeal_time)
	await tween.finished


func install_support_previews() -> void:
	for slot: Control in card_slot_battle.cards_placeholder:
		slot.mouse_filter = Control.MOUSE_FILTER_PASS
		slot.set_drag_forwarding(Callable(), can_place_support.bind(slot), place_support.bind(slot))
		var border := Control.new()
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		border.z_index = 2
		slot.add_child(border)
		border.draw.connect(draw_support_corners.bind(border))
		border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		border.hide()
		support_borders.append(border)
		var label := Label.new()
		label.z_index = 3
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", Color("#f8ffab"))
		label.add_theme_color_override("font_outline_color", Color("#252419"))
		label.add_theme_constant_override("outline_size", 5)
		slot.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = 1
		label.hide()
		support_labels.append(label)
	for candidate: CardCandidateContainer in card_slot_candidate.all_card_candidate_containers_plant.values():
		var card := candidate.card
		card.button.set_drag_forwarding(get_support_drag.bind(card), can_place_support_on_card.bind(card),
			place_support_on_card.bind(card))
		card.button.mouse_entered.connect(hover_support.bind(card))
		card.button.mouse_exited.connect(func():
			if support_hover == card:
				hover_support(null))


func draw_support_corners(frame: Control) -> void:
	var start := Vector2(-1.5, -1.5)
	var end := frame.size + Vector2(1.5, 1.5)
	var first := PackedVector2Array([start + Vector2(11, 0), start, start + Vector2(0, 11)])
	var second := PackedVector2Array([end - Vector2(11, 0), end, end - Vector2(0, 11)])
	for points in [first, second]:
		frame.draw_polyline(points, Color("#48594d"), 4.1, true)
		frame.draw_polyline(points, Color("#d6ecbe"), 2.0, true)


func choosing_expedition_cards() -> bool:
	return RoguelikeRun.choosing_battle_cards()


func hover_support(card: Card) -> void:
	support_hover = card
	if not is_instance_valid(support_drag):
		refresh_support_preview(card, card_slot_battle.curr_cards.find(card))


func get_support_drag(_at: Vector2, card: Card) -> Variant:
	if not choosing_expedition_cards() or card.card_plant_type == RoguelikeRun.locked_curse_plant \
			or not RoguelikeRun.SupportModifiers.is_support(card.card_plant_type):
		return null
	if not card.is_choosed_pre_card and card_slot_battle.curr_cards.size() >= card_slot_battle.cards_placeholder.size():
		return null
	var cursor := Label.new()
	cursor.text = RoguelikeRun.Rules.PLANTS[card.card_plant_type] + " · 支援"
	cursor.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	card.button.set_drag_preview(cursor)
	support_drag = card
	support_preview_index = -2
	return card


func can_place_support(_at: Vector2, data: Variant, slot: Control) -> bool:
	return choosing_expedition_cards() and is_instance_valid(support_drag) and data == support_drag \
		and card_slot_battle.cards_placeholder.has(slot) \
		and (RoguelikeRun.locked_curse_plant == 0 or slot != card_slot_battle.cards_placeholder[0])


func place_support(_at: Vector2, data: Variant, slot: Control) -> void:
	if not can_place_support(Vector2.ZERO, data, slot):
		return
	var order := preview_order(support_drag, card_slot_battle.cards_placeholder.find(slot))
	var selected: Array[int] = []
	for card: Card in order:
		selected.append(card.card_plant_type)
	set_roguelike_selection(selected)


func can_place_support_on_card(at: Vector2, data: Variant, card: Card) -> bool:
	var index := card_slot_battle.curr_cards.find(card)
	return index >= 0 and can_place_support(at, data, card_slot_battle.cards_placeholder[index])


func place_support_on_card(at: Vector2, data: Variant, card: Card) -> void:
	var index := card_slot_battle.curr_cards.find(card)
	if index >= 0:
		place_support(at, data, card_slot_battle.cards_placeholder[index])


func preview_order(card: Card, index: int) -> Array[Card]:
	var result := card_slot_battle.curr_cards.duplicate()
	result.erase(card)
	var first_available := int(RoguelikeRun.locked_curse_plant != 0)
	result.insert(clampi(index, first_available, result.size()), card)
	return result


func _process(_delta: float) -> void:
	if not is_instance_valid(support_drag):
		return
	if not choosing_expedition_cards() or not get_viewport().gui_is_dragging():
		support_drag = null
		hover_support(support_hover)
		return
	var point := get_global_mouse_position()
	var index := -1
	for i in card_slot_battle.cards_placeholder.size():
		if card_slot_battle.cards_placeholder[i].get_global_rect().has_point(point):
			index = i
			break
	if index != support_preview_index:
		support_preview_index = index
		refresh_support_preview(support_drag, index)


func refresh_support_preview(source: Card, index: int) -> void:
	for i in support_labels.size():
		support_labels[i].hide()
		support_borders[i].hide()
	if not choosing_expedition_cards() or index < 0 or not is_instance_valid(source) \
			or not RoguelikeRun.SupportModifiers.is_support(source.card_plant_type):
		return
	var order := preview_order(source, index)
	var source_index := order.find(source)
	var id: int = source.card_plant_type
	var start_sun_bonus := int(RoguelikeRun.run_data.support_sun_plants.get(id, 0))
	for slot in order.size():
		var plant: int = order[slot].card_plant_type
		var changes := PackedStringArray()
		if id == RoguelikeRun.run_data.support_discount_plant and absi(source_index - slot) == 1:
			var cost: int = Global.character_registry.get_plant_info(plant, CharacterRegistry.PlantInfoAttribute.SunCost)
			changes.append("%d 阳光" % RoguelikeRun.plant_price(cost, cost, slot, plant, order))
		elif RoguelikeRun.SupportModifiers.affects(id, plant):
			changes.append("支援")
		if slot == source_index and start_sun_bonus > 0:
			changes.append("开局 +%d" % start_sun_bonus)
		if not changes.is_empty():
			support_labels[slot].text = " · ".join(changes)
			support_labels[slot].show()
			support_borders[slot].show()


func open_selection_grafts() -> void:
	await RoguelikeRun.open_graft_collection(null, true)
	if choosing_expedition_cards():
		card_slot_battle.refresh_expedition_prices(false)
		refresh_purple_hints()


func install_battle_rule_preview() -> void:
	var rules := RoguelikeRun.card_selection_battle_rules()
	if rules.is_empty():
		return
	battle_rule_preview = PanelContainer.new()
	battle_rule_preview.name = "CardSelectionBattleRules"
	battle_rule_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#30231bea")
	surface.border_color = Color("#bd8b51")
	surface.set_corner_radius_all(7)
	surface.set_border_width_all(1)
	surface.content_margin_left = 14
	surface.content_margin_right = 14
	surface.content_margin_top = 10
	surface.content_margin_bottom = 10
	battle_rule_preview.add_theme_stylebox_override("panel", surface)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_rule_preview.add_child(content)
	for words: String in ["场景规则", rules]:
		var label := Label.new()
		label.text = words
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color("#ffe7b1"))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(label)
	Global.main_game.canvas_layer_ui.add_child(battle_rule_preview)
	battle_rule_preview.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	battle_rule_preview.offset_left = -382
	battle_rule_preview.offset_right = -18
	battle_rule_preview.offset_bottom = -19
	battle_rule_preview.grow_vertical = Control.GROW_DIRECTION_BEGIN
	battle_rule_preview.offset_top = -19
	EventBus.subscribe("main_game_progress_update", update_battle_rule_preview)


func update_battle_rule_preview(progress: MainGameManager.E_MainGameProgress) -> void:
	battle_rule_preview.visible = progress == MainGameManager.E_MainGameProgress.CHOOSE_CARD


func configure_roguelike_loadout() -> void:
	if support_labels.is_empty():
		install_support_previews()
		install_battle_rule_preview()
		var graft_button := Button.new()
		graft_button.name = "ChooseCardGrafts"
		var start_button := card_slot_candidate.get_node("TextureButton") as Button
		graft_button.text = "嫁接"
		graft_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		graft_button.add_theme_font_override("font", start_button.get_theme_font("font"))
		graft_button.add_theme_font_size_override("font_size", 17)
		for state in ["normal", "hover", "pressed"]:
			graft_button.add_theme_stylebox_override(state, start_button.get_theme_stylebox(state))
		graft_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		graft_button.add_theme_color_override("font_color", start_button.get_theme_color("font_color"))
		graft_button.icon = preload("res://assets/image/ui/expedition/route_graft_book.png")
		graft_button.expand_icon = true
		graft_button.add_theme_constant_override("icon_max_width", 23)
		card_slot_candidate.add_child(graft_button)
		graft_button.position = Vector2(24, 465)
		graft_button.size = Vector2(110, 34)
		graft_button.pressed.connect(open_selection_grafts)
		SoundManager.connect_ui_click(graft_button, &"tap")
	card_slot_candidate.show_roguelike_plants(RoguelikeRun.available_loadout_plants())
	set_roguelike_selection(RoguelikeRun.suggested_loadout())
	if RoguelikeRun.in_experiment() and RoguelikeRun.experiment_imitater != 0:
		var id: int = AllCards.plant_card_ids[RoguelikeRun.experiment_imitater]
		_on_imitater_card_click(card_slot_candidate.all_card_candidate_containers_plant_imitater[id].card)
	for required: int in RoguelikeRun.required_plants():
		var card: Card = card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[required]].card
		var trial := required != RoguelikeRun.required_plant()
		card.button.tooltip_text = "试种合同 · 必须携带，种植五次" if trial else "本关需要这张底座卡"
		card_slot_candidate.get_node("TextureButton").tooltip_text = "带上本关的必选植物"
	if RoguelikeRun.locked_curse_plant != 0:
		mark_locked_card(card_slot_battle.curr_cards[0])
	if RoguelikeRun.blocked_lane >= 0:
		card_slot_candidate.get_node("TextureButton").tooltip_text += "\n第 %d 行禁种植物" % (RoguelikeRun.blocked_lane + 1)
	refresh_purple_hints()


func mark_locked_card(card: Card) -> void:
	if card.has_node("CurseLock"):
		return
	var marker := Label.new()
	marker.name = "CurseLock"
	marker.text = "诅咒锁定"
	marker.add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	marker.add_theme_font_size_override("font_size", 12)
	marker.add_theme_color_override("font_color", Color("#ffaaa6"))
	marker.add_theme_color_override("font_outline_color", Color("#321a20"))
	marker.add_theme_constant_override("outline_size", 4)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(marker)
	marker.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)


func refresh_purple_hints() -> void:
	for candidate: CardCandidateContainer in card_slot_candidate.all_card_candidate_containers_plant.values():
		var hint := RoguelikeRun.purple_plant_hint(candidate.card.card_plant_type, true)
		if not hint.is_empty():
			candidate.card.button.tooltip_text = hint

func set_roguelike_selection(plant_ids: Array) -> void:
	var locked: int = RoguelikeRun.locked_curse_plant
	if locked != 0:
		plant_ids = plant_ids.duplicate()
		plant_ids.erase(locked)
		plant_ids.push_front(locked)
	for card in card_slot_battle.curr_cards:
		card.reparent(card.card_candidate_container, false)
		card.position = Vector2.ZERO
		card.button.mouse_filter = Control.MOUSE_FILTER_PASS
		card.is_choosed_pre_card = false
		card.reset_expedition_price()
	card_slot_battle.curr_cards.clear()
	for id in plant_ids:
		var candidate: CardCandidateContainer = card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[id]]
		var card := candidate.card
		card.reparent(card_slot_battle.cards_placeholder[card_slot_battle.curr_cards.size()], false)
		card.position = Vector2.ZERO
		card.is_choosed_pre_card = true
		card_slot_battle.curr_cards.append(card)
	card_slot_battle.refresh_expedition_prices(false)
	refresh_purple_hints()
