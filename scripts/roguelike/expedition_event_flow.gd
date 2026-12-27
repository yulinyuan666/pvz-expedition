extends RefCounted

const Events := preload("res://scripts/roguelike/expedition_events.gd")
const EventPanel := preload("res://scripts/roguelike/expedition_event_panel.gd")

var run: Node


func _init(manager: Node) -> void:
	run = manager


func show_event() -> void:
	var state: Dictionary = enter()
	var id: String = state.id
	if not state.get("resolved", false):
		run.close_panel()
		var view := EventPanel.new()
		run.panel = view
		run.get_tree().current_scene.add_child(view)
		var story: String = Events.ENTRIES[id][1]
		if id == "13":
			story += "\n\n下一层遇到的第一个事件将兑现这笔存款。"
		while not state.get("resolved", false) and run.run_data.health > 0:
			var story_with_result := story
			if id == "05" and state.has("result"):
				story_with_result += "\n\n" + String(state.result)
			view.offer(id, story_with_result, options(state), balances())
			var choice: int = await view.submitted
			var plant := -1
			if choice >= 0 and needs_plant(id, choice):
				view.hide()
				plant = await pick_plant(id, choice)
				view.show()
				if plant < 0:
					continue
			if id == "17" and choice == 0:
				view.hide()
				var source := await offer_event_plant("选择降一级的植物", transfer_sources())
				if source >= 0:
					var target := await offer_event_plant("选择升一级的植物", transfer_targets(source), 1)
					if target >= 0:
						state.transfer_from = source
						plant = target
					else:
						plant = -1
				view.show()
				if plant < 0:
					continue
			resolve(state, choice, plant)
		run.close_panel()
	if run.run_data.health == 0:
		return

	if not String(state.get("result", "")).is_empty():
		var result := EventPanel.new()
		run.panel = result
		run.get_tree().current_scene.add_child(result)
		result.offer(id, state.result, [{"index": 0, "title": "继续前进", "description": "", "reason": ""}], balances())
		await result.submitted
		run.close_panel()
		state.erase("result")
		run.checkpoint()

	var cards: Array[Dictionary] = []
	cards.assign(state.get("cards", []))
	if not cards.is_empty():
		await run.reveal_bonus_cards(cards)
		state.erase("cards")
		run.checkpoint()
	await open_boxes(state)


func enter() -> Dictionary:
	var state: Dictionary = run.run_data.route_event
	if not state.is_empty():
		return state
	var id := choose_event()
	state.id = id
	var pick := event_rng(id)
	if id == "14":
		state.prices = Events.cultivar_price(pick)
	if not run.run_data.events_seen.has(id):
		run.run_data.events_seen.append(id)
	var delta := 0
	if run.run_data.event_relics.has("event_club_reward"):
		delta = 50
	elif run.run_data.event_relics.has("event_club_fee"):
		delta = -mini(50, run.run_data.silver)
	run.add_silver(delta)
	run.checkpoint()
	return state


func choose_event() -> String:
	var act_index: int = run.Route.act(run.run_data.level_index)
	var deposit: Dictionary = run.run_data.event_deposit
	if not deposit.is_empty() and act_index >= int(deposit.act):
		return "13_return"
	var pool := Events.ENTRIES.keys()
	pool.erase("13_return")
	if act_index + 1 >= run.Route.ACTS:
		pool.erase("13")
		pool.erase("14")
	for id: String in run.run_data.events_seen:
		pool.erase(id)
	if pool.is_empty():
		return "04"
	var pick := event_rng("pick")
	return pool[pick.randi_range(0, pool.size() - 1)]


func event_rng(salt: String) -> RandomNumberGenerator:
	var pick := RandomNumberGenerator.new()
	pick.seed = hash([run.run_data.run_seed, run.run_data.level_index, run.run_data.route_lane, salt])
	return pick


func balances() -> String:
	return "银币 %d　生命 %d/%d" % [run.run_data.silver, run.run_data.health, run.run_data.max_health]


func options(state: Dictionary) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	var id: String = state.id
	var entries: Array = Events.ENTRIES[id]
	for index in entries.size() - 2:
		var option: Array = entries[index + 2]
		var words: String = option[1]
		match id:
			"07":
				words = words.replace("{对赌阳光}", str(bet_amount()))
			"13":
				words = words.replace("{半额}", str(int(run.run_data.silver / 2.0))).replace("{全额}", str(run.run_data.silver))
			"13_return":
				words = words.replace("{提款}", str(2 * int(run.run_data.event_deposit.get("amount", 0))))
			"14":
				words = words.replace("{价格}", str(state.prices[index]))
			"16":
				var bonus: int = 30 * (run.Route.act(run.run_data.level_index) + 1)
				words = words.replace("{试种报酬}", "%d～%d" % [30 + bonus, 50 + bonus])
		if id == "08" and index == 1:
			words = "失去当前所有银币（%d 枚），获得同一个事件词条。" % run.run_data.silver
		output.append({"index": index, "title": option[0], "description": words, "reason": unavailable(state, index)})
	if output.all(func(option: Dictionary): return not option.reason.is_empty()):
		output.append({"index": -1, "title": "离开", "description": "当前没有可选的交易。", "reason": ""})
	return output


func unavailable(state: Dictionary, index: int) -> String:
	var id: String = state.id
	var funds: int = run.run_data.silver
	var health: int = run.run_data.health
	var silver := 0
	var health_cost := 0
	match id:
		"07":
			if index == 0 and run.event_contract("plant_trial") and "阳光" in run.plant_tags(int(run.run_data.event_contracts.plant_trial.id)):
				return "试种合同要求携带［阳光］植物。"
		"01":
			if index == 0 and tradeable_plants().is_empty():
				return "当前没有可交换的植物。"
			if index == 1:
				silver = 28
		"03":
			if index == 1:
				silver = 108
		"04", "15":
			if index == 0 and run.uncollected_plants().is_empty():
				return "已经收集了全部植物。"
		"05":
			if index == 0:
				health_cost = 5
		"10":
			if index == 1:
				health_cost = 50
				if run.run_data.max_health <= 50:
					return "生命上限必须高于 50。"
		"11":
			if run.LEVEL_COUNT - run.run_data.level_index - 1 < hibernation_wins(index):
				return "剩余路线节点不足。"
		"12":
			var added := index + 1
			if run.capacity() + added > 12:
				return "出战卡槽最多 12 格。"
			health_cost = 5 if index == 0 else 40
		"13":
			if funds < (2 if index == 0 else 1):
				return "存款至少需要 1 枚银币。"
		"14":
			var available: Array = uncollected_mushrooms() if index == 0 else run.uncollected_plants()
			if available.is_empty():
				return "已经收集了全部［菇］植物。" if index == 0 else "已经收集了全部植物。"
			silver = int(state.prices[index])
		"16":
			if index == 0 and (run.event_contract("plant_trial") or trial_candidates().is_empty()):
				return "当前没有适合试种的植物，或还有一份试种合同待完成。"
		"17":
			if index == 0 and transfer_sources().is_empty():
				return "需要一张至少 2 级的卡，以及另一张未满级的卡。"
		"18":
			if index == 0 and run.event_contract("lane_trial"):
				return "还有一段车道等待施工。"
	if silver > funds:
		return "银币不足，还差 %d。" % (silver - funds)
	if run.adjusted_health_loss(health_cost) > health:
		return "生命不足，还差 %d 点。" % (run.adjusted_health_loss(health_cost) - health)
	if needs_plant(id, index) and plant_candidates(id, index).is_empty():
		return "没有符合条件的植物。"
	return ""


func needs_plant(id: String, index: int) -> bool:
	return id == "03" or id == "11" or (id == "09" and index == 1)


func tradeable_plants() -> Array:
	return run.removal_candidates().filter(func(id: int): return not run.run_data.hibernating_plants.has(id))


func plant_candidates(id: String, index: int) -> Array:
	var candidates: Array = tradeable_plants() if id == "11" else run.run_data.collection.duplicate()
	if id == "11" and run.event_contract("plant_trial"):
		candidates.erase(int(Global.character_registry.AllPrePlantPurple.get(run.run_data.event_contracts.plant_trial.id, 0)))
	if id == "03":
		var source := 2 if index == 0 else 1
		return candidates.filter(func(plant: int): return run.plant_can_upgrade(plant) and run.plant_level(plant) == source)
	return candidates.filter(func(plant: int): return run.plant_can_upgrade(plant))


func pick_plant(id: String, index: int) -> int:
	var titles := {
		"03": "选择要降至 1 级的植物" if index == 0 else "选择要升至 2 级的植物",
		"09": "选一株植物提升 2 级",
		"11": "选一株植物冬眠",
	}
	var delta := 0
	if id == "03" and index == 1:
		delta = 1
	elif id == "09":
		delta = 2
	elif id == "11":
		delta = hibernation_wins(index)
	return await offer_event_plant(titles[id], plant_candidates(id, index), delta)


func transfer_targets(source: int) -> Array:
	return run.run_data.collection.filter(func(id: int): return id != source and run.plant_can_upgrade(id))


func transfer_sources() -> Array:
	return run.run_data.collection.filter(func(id: int):
		return run.plant_level(id) >= 2 and not transfer_targets(id).is_empty())


func trial_candidates() -> Array:
	var index: int = run.run_data.level_index
	var terrain: int = run.route_terrain(index)
	return run.uncollected_plants().filter(func(id: int):
		if not run.Rules.compatible(id, index, terrain) or (run.event_contract("sun_bet") and "阳光" in run.plant_tags(id)):
			return false
		var base: int = Global.character_registry.AllPrePlantPurple.get(id, 0)
		return base == 0 or (base in run.run_data.collection and not run.run_data.hibernating_plants.has(base)))


func offer_event_plant(title: String, plants: Array, level_delta := 0) -> int:
	var picker: CanvasLayer = run.PlantChoice.new()
	run.plant_choice_panel = picker
	picker.use_original_style = true
	picker.minimum_width = 810.0
	run.get_tree().current_scene.add_child(picker)
	picker.layer = 97
	picker.offer(title, plants, 1, false, true, true, false, false, level_delta)
	var selected: Array = await picker.submitted
	run.plant_choice_panel = null
	picker.hide()
	picker.queue_free()
	return -1 if selected.is_empty() else int(selected[0])


func resolve(state: Dictionary, index: int, plant := -1) -> bool:
	if state.get("resolved", false) or run.run_data.health <= 0:
		return false
	var id: String = state.id
	if index < 0:
		if options(state).size() == Events.ENTRIES[id].size() - 2:
			return false
	elif index >= Events.ENTRIES[id].size() - 2 or not unavailable(state, index).is_empty():
		return false
	elif needs_plant(id, index) and not plant_candidates(id, index).has(plant):
		return false

	if id == "17" and index == 0:
		var source := int(state.get("transfer_from", -1))
		if source not in transfer_sources() or plant not in transfer_targets(source):
			return false
	if id == "05" and index == 0:
		dig_treasure(state)
	else:
		if id == "05":
			state.erase("result")
		elif index >= 0:
			apply(state, id, index, plant, event_rng(id + "/reward"))
		state.resolved = true
	run.checkpoint()
	return true


func dig_treasure(state: Dictionary) -> void:
	var attempt := int(state.get("treasure_attempts", 0))
	var salt := "05/reward" if attempt == 0 else "05/reward/%d" % attempt
	var found := event_rng(salt).randf() < 0.15
	state.treasure_attempts = attempt + 1
	run.change_health(-5)
	state.result = "铲尖碰到了钱箱。获得 288 银币。" if found else "这次没有挖到宝藏。"
	if found:
		run.add_silver(288)


func apply(state: Dictionary, id: String, index: int, plant: int, pick: RandomNumberGenerator) -> void:
	var data: Resource = run.run_data
	var first := index == 0
	match id:
		"01":
			if first:
				var allowed := tradeable_plants()
				var traded: int = allowed[pick.randi_range(0, allowed.size() - 1)]
				run.release_plant_grafts(traded)
				data.collection.erase(traded)
				data.loadout.erase(traded)
				data.plant_levels.erase(traded)
				state.result = "交出了%s。摊主把四个词条匣推了过来。" % run.Rules.PLANTS[traded]
				state.boxes = box_ids(pick, 4)
			else:
				run.add_silver(-28)
		"02":
			if first:
				data.event_contracts.escort = true
		"03":
			if first:
				data.plant_levels[plant] = 1
			else:
				var upgrade: Dictionary = run.upgrade_plant_level(plant, 2)
				if not upgrade.is_empty():
					state.cards = [upgrade]
			run.add_silver(188 if first else -108)
		"04":
			state.cards = draw_plants(pick, 1, 5)
		"06":
			if first:
				data.event_contracts.sun_order = true
			else:
				data.event_relics.event_sun_sample = true
		"07":
			if first:
				data.event_contracts.sun_bet = bet_amount()
			else:
				run.change_health(10)
		"08":
			if first:
				run.set_current_health(10)
			else:
				run.add_silver(-data.silver)
			data.event_relics.event_fleeting = true
		"09":
			if first:
				data.event_relics.event_club_reward = true
			else:
				var upgrade: Dictionary = run.upgrade_plant_level(plant, run.plant_level(plant) + 2)
				if not upgrade.is_empty():
					state.cards = [upgrade]
				data.event_relics.event_club_fee = true
		"10":
			run.change_max_health(50 if first else -50)
			if not first:
				data.event_relics.event_fast_twins = true
		"11":
			data.hibernating_plants[plant] = {"left": hibernation_wins(index), "levels": hibernation_wins(index)}
			data.loadout.erase(plant)
		"12":
			data.extra_slots += index + 1
			run.change_health(-5 if first else -40)
		"13":
			var total: int = data.silver if not first else int(data.silver / 2.0)
			data.event_deposit = {"act": run.Route.act(data.level_index) + 1, "amount": total}
			run.add_silver(-total)
		"13_return":
			var refund: int = 2 * int(data.event_deposit.get("amount", 0))
			data.event_deposit.clear()
			run.add_silver(refund)
		"14":
			run.add_silver(-int(state.prices[index]))
			data.event_seed_order = "mushrooms" if first else "mix"
		"15":
			if first:
				data.event_relics.event_delivered = true
				state.cards = draw_plants(pick, 18)
		"16":
			if first:
				var pool := trial_candidates()
				var trial_plant: int = pool[pick.randi_range(0, pool.size() - 1)]
				data.event_contracts.plant_trial = {
					"id": trial_plant, "silver": pick.randi_range(30, 50) + 30 * (run.Route.act(data.level_index) + 1)}
				state.result = "借到了 4 级%s。下一战必须携带它，并用它成功种植 5 次。" % run.Rules.PLANTS[trial_plant]
		"17":
			if first:
				var source := int(state.transfer_from)
				data.plant_levels[source] = run.plant_level(source) - 1
				state.cards = [run.upgrade_plant_level(plant, run.plant_level(plant) + 1)]
				state.result = "%s降一级，%s升一级。" % [run.Rules.PLANTS[source], run.Rules.PLANTS[plant]]
		"18":
			if first:
				data.event_contracts.lane_trial = true
				run.change_health(10)


func bet_amount() -> int:
	var index: int = run.run_data.level_index
	return (1000 + 100 * (run.Route.offset(index) + 1)) * (run.Route.act(index) + 1)


func hibernation_wins(index: int) -> int:
	return 2 if index == 0 else 4


func draw_plants(pick: RandomNumberGenerator, count: int, level := 1) -> Array[Dictionary]:
	var pool: Array = run.uncollected_plants()
	var granted: Array[Dictionary] = []
	for i in mini(count, pool.size()):
		var plant: int = pool.pop_at(pick.randi_range(0, pool.size() - 1))
		granted.append(run.grant_bonus_plant(plant, level))
	return granted


func uncollected_mushrooms() -> Array:
	return run.uncollected_plants().filter(func(id: int): return "菇" in run.plant_tags(id))


func box_ids(pick: RandomNumberGenerator, count: int) -> Array[String]:
	var pool: Array = run.ModifierBoxes.BOXES.keys()
	if run.ModifierBoxes.rainbow_choices(run.run_data.relics, run.capacity()).is_empty():
		pool.erase("rainbow")
	var drawn: Array[String] = []
	for i in mini(count, pool.size()):
		drawn.append(pool.pop_at(pick.randi_range(0, pool.size() - 1)))
	return drawn


func announce_box_rewards(boxes: Array) -> void:
	if boxes.is_empty():
		return
	var screen: CanvasLayer = run.open_panel("获得 %d 个词条匣" % boxes.size(), "", true)
	var row: HBoxContainer = screen.row()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id: String in boxes:
		var data: Dictionary = run.ModifierBoxes.BOXES[id]
		var tile: VBoxContainer = screen.relic_frame(row, 150)
		var icon := TextureRect.new()
		icon.texture = preload("res://assets/image/garden/Present.png")
		icon.custom_minimum_size = Vector2(0, 34)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.add_child(icon)
		var title: Label = screen.line(tile, data.title, 17, data.color)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if id == "dream":
			run.RunPanel.style_dream_box(title, icon)
			var hint: Label = screen.line(tile, run.dream_box_hint(), 12, Color("#efdda5"))
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var footer: HBoxContainer = screen.row()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	screen.button(footer, "开启词条匣", func(): screen.submitted.emit(true))
	SoundManager.play_ui_sfx(&"seedlift")
	await screen.submitted
	run.close_panel()


func open_boxes(state: Dictionary, persist := true) -> void:
	var boxes: Array = state.get("boxes", [])
	if not boxes.is_empty() and not state.get("boxes_announced", false):
		await announce_box_rewards(boxes)
		state.boxes_announced = true
		if persist:
			run.checkpoint()
	while not boxes.is_empty():
		var id: String = boxes[0]
		var pick := event_rng("event_box/%s/%s" % [state.id, boxes.size()])
		var contents: Dictionary = run.ModifierBoxes.contents(id, run.run_data.relics, run.capacity(), pick, run.dream_interests())
		await run.claim_modifier_box(contents)
		boxes.pop_front()
		if persist:
			run.checkpoint()


func next_act_rewards() -> Array[Dictionary]:
	var received: Array[Dictionary] = []
	var order: String = run.run_data.event_seed_order
	if order.is_empty():
		return received
	run.run_data.event_seed_order = ""
	if order == "mix":
		return draw_plants(event_rng("cultivation"), 4)
	for id: int in uncollected_mushrooms():
		received.append(run.grant_bonus_plant(id))
	return received


func finish_battle(sun_balance: int, grant_silver := true) -> Dictionary:
	var result := {"silver": 0, "cards": [], "boxes": []}
	var contracts: Dictionary = run.run_data.event_contracts
	if contracts.get("escort", false):
		result.silver += 68
	if contracts.get("sun_order", false):
		result.silver += int(maxi(0, sun_balance) / 100.0) * 10
	if contracts.has("sun_bet"):
		var pick := event_rng("win_sun_bet")
		result.cards = draw_plants(pick, 4)
		result.boxes = box_ids(pick, 4)
	if contracts.has("lane_trial"):
		result.bonus_box_choices = 3
	if contracts.has("plant_trial"):
		var trial: Dictionary = contracts.plant_trial
		result.trial_plant = trial.id
		if int(run.battle_plantings.get(trial.id, 0)) >= 5:
			result.plant_trial = trial.duplicate()
	contracts.clear()
	var sleeping: Dictionary = run.run_data.hibernating_plants
	for plant: int in sleeping.keys():
		var progress: Dictionary = sleeping[plant]
		progress.left -= 1
		if progress.left == 0:
			sleeping.erase(plant)
			var level := mini(run.Rules.MAX_PLANT_LEVEL, run.plant_level(plant) + int(progress.levels))
			var status := "冬眠归来 · %d 级" % level
			var upgrade: Dictionary = run.upgrade_plant_level(plant, level, status)
			if upgrade.is_empty():
				upgrade = {"kind": "plant", "id": plant, "level": level, "status": status}
			result.cards.append(upgrade)
	if grant_silver:
		run.add_silver(result.silver)
	return result
