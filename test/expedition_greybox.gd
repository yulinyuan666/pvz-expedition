extends Node

var failures: Array[String] = []
var checks := 0


func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures.append(title)
		push_error("Greybox verification failed: " + title)


func _ready() -> void:
	run_checks.call_deferred()


func run_checks() -> void:
	var run := RoguelikeRun
	var data := run.RunData.new()
	run.run_data = data
	run.experiment_mode = true
	data.character_id = run.Characters.WARRIOR
	data.run_seed = 482319
	data.collection.assign([1, 2, 4, 33, 35, 40])
	data.plant_levels[1] = 5
	run.rng.seed = data.run_seed
	check_route_samples(run)
	var graft_rng := RandomNumberGenerator.new()
	graft_rng.seed = 105
	var reward_donors := {}
	for sample in 500:
		reward_donors[run.draw_reward_graft(graft_rng)] = true
	check(reward_donors.size() == run.Grafts.COMMON_DONORS.size()
		and reward_donors.keys().all(func(donor): return donor in run.Grafts.COMMON_DONORS),
		"Opening and chest rewards cover the full common graft pool and exclude rare donors")
	data.relics["mushroom_sea_fast"] = 1
	data.relics["sun_action_speed"] = 1
	data.relics["pult_cherry"] = 1
	check(is_equal_approx(run.almanac_plant_speed(25, 2), 2.2)
		and is_equal_approx(run.almanac_plant_speed(2, 2), 1.4)
		and is_equal_approx(run.almanac_plant_speed(40, 2), 0.9), "Reward previews include speed relics outside combat")
	data.relics.erase("mushroom_sea_fast")
	data.relics.erase("sun_action_speed")
	data.relics.erase("pult_cherry")
	check(not run.can_receive_plant_reward(41) and 41 not in run.plant_reward_pool(),
		"Random rewards exclude Gatling Pea before Repeater is owned")
	check(run.draw_bonus_plants([41], 3).is_empty(), "Purple-only rewards respect missing prerequisites")
	var fallback: Dictionary = run.grant_bonus_plant(41)
	check(fallback.id == 8 and 41 not in data.collection and run.can_receive_plant_reward(41),
		"A named purple award can supply its unowned prerequisite")
	check(41 in run.plant_reward_pool() and run.draw_bonus_plants([41], 1)[0].id == 41,
		"Purple rewards unlock once the prerequisite is owned")
	data.collection.erase(8)
	data.collection.erase(41)
	for index in 50:
		var reward := run.roll_plants()
		check(reward.size() == 3 and reward.any(func(id: int):
			return run.plant_tags(id).has("射手") or run.plant_tags(id).has("投手")), "Plant rewards prioritize a fighter")
		check(reward.all(func(id: int): return id not in data.collection), "Plant rewards remain unowned")
	check(1 not in run.victory_upgrade_pool("elite") and run.victory_upgrade_pool("elite").size() == 5, "Elite excludes max level")
	check(run.ModifierBoxes.contents("general", {}, 6, run.rng).options.size() == 4, "General has four choices")
	var dream: Dictionary = run.ModifierBoxes.contents("dream", {}, 6, run.rng, run.dream_interests())
	check(dream.options.size() == 3 and run.dream_interests().pult == 3, "Dream uses owned tags")
	check(str(dream.hint).begins_with("当前偏向：投手"), "Dream choices snapshot their bias")
	var opening_dream: Dictionary = run.ModifierBoxes.opening_contents("dream", {}, 6, run.rng, run.dream_interests())
	check(opening_dream.hint == dream.hint, "Opening dream choices use the same bias as the reel")
	check(run.ModifierBoxes.dream_hint({}, 6, {"pult": 3, "shooter": 2, "wall": 1}) == "当前偏向：投手、射手", "Dream shows the two strongest eligible categories")
	check(run.ModifierBoxes.dream_hint({}, 6, {}) == "当前无偏向", "Dream reports when the collection has no bias")
	var elite_traits := {}
	for sample_seed in 32:
		elite_traits[run.Spawns.elite_buff(sample_seed, 8, 3, false)] = true
	check(elite_traits.has(run.Spawns.EliteBuff.GRAVE_ROW) and not elite_traits.has(run.Spawns.EliteBuff.GRAVES), "Difficulty zero can roll the opening row but not faster periodic graves")
	check(not run.Rules.RELICS.keys().any(func(id: String): return id.begins_with("cross_")), "Old cross effects were removed")
	check(run.Characters.WARRIOR_RECOVERY == 6, "Warrior heals six on victory")
	var shop := preload("res://scripts/roguelike/expedition_shop.gd").new()
	add_child(shop)
	var stock := [
		run.make_offer("plant", 4, "植物", "坚果墙", "", 0, 36),
		run.make_offer("relic", "sun", "词条", "词条", "开局阳光", 0, 42),
	]
	shop.display_stock(stock, func(): return 100, func(_offer): return false,
		func(): return false)
	var prices := shop.find_children("*", "Button", true, false).filter(func(button: Button):
		return button.text in ["72 银币", "84 银币"])
	check(prices.size() == 2, "Shop fills prices after an offer with an integer plant ID")
	check(shop.find_child("CloseExpeditionShop", true, false).text == "离开", "Route shop uses the short exit label")
	shop.queue_free()
	await check_shop_layout(run)
	await check_upgrade_picker_layout(run, data)
	var gatling_price: int = run.plant_price(250, 250, -1, 41)
	data.relics["shooter_gatling"] = 1
	check(run.plant_price(250, 250, -1, 41) == gatling_price, "Five-shot Gatling does not increase planting cost")
	data.relics.erase("shooter_gatling")
	for region in range(3):
		data.level_index = run.Route.ACT_STARTS[region]
		var bounty_count := 0
		for row: Array in run.route_rows():
			for node: Dictionary in row:
				if node.has("bounty"):
					bounty_count += 1
					check(node.kind == "battle", "Bounty belongs to a normal battle")
		check(bounty_count == (3 if region < 2 else 1), "Bounties follow the new layer quotas")
	check(run.Bounties.ENTRIES.size() == 8, "Eight revised bounties")
	check(run.Bounties.describe("reserve", 0) == "若战斗结束时至少剩余 750 阳光：额外获得一株随机植物。"
		and "1500 阳光" in run.Bounties.describe("reserve", 15), "Sun bounty text shows its layer-specific goal and reward")
	run.experiment_mode = false
	data.level_index = run.Route.ACT_STARTS[1]
	data.event_deposit = {"act": 1, "amount": 40}
	var abandon_map := run.RoutePanel.new()
	add_child(abandon_map)
	run.populate_route_map(abandon_map, run.route_rows(), -1)
	var decisions: Array[int] = []
	abandon_map.submitted.connect(func(value: int): decisions.append(value))
	abandon_map.toggle_map_menu()
	var abandon_button := abandon_map.find_child("AbandonExpedition", true, false) as Button
	check(abandon_button != null, "The map menu has an abandon option")
	abandon_button.pressed.emit()
	check(is_instance_valid(abandon_map.abandon_dialog) and decisions.is_empty(),
		"Opening the abandon confirmation does not end the run")
	abandon_map.abandon_dialog.canceled.emit()
	check(not is_instance_valid(abandon_map.abandon_dialog) and decisions.is_empty(),
		"Canceling the abandon dialog returns to the map")
	abandon_map.toggle_map_menu()
	(abandon_map.find_child("AbandonExpedition", true, false) as Button).pressed.emit()
	abandon_map.abandon_dialog.confirmed.emit()
	check(decisions == [abandon_map.ABANDON_RUN], "Confirming requests abandonment rather than a saved exit")
	abandon_map.hide()
	abandon_map.queue_free()

	var map := run.RoutePanel.new()
	add_child(map)
	var rows := run.route_rows()
	run.populate_route_map(map, rows, -1)
	var map_button := map.find_child("RouteMapButton", true, false) as Button
	var plant_button := map.find_child("RoutePlantsButton", true, false) as Button
	check(map_button.icon.resource_path.ends_with("ZombieNoteSmall.png")
		and plant_button.icon.resource_path.ends_with("SelectorScreen_Almanac.png"), "Map tools use the chosen note and almanac art")
	plant_button.pressed.emit()
	var atlas: CanvasLayer = run.collection_view
	var owned_plant := atlas.find_child("OwnedPlant_1", true, false) as Button
	owned_plant.pressed.emit()
	check(atlas.collection_title.text == "豌豆射手" and is_instance_valid(atlas.detail),
		"Selecting a plant in the map almanac opens its attributes")
	atlas.close()
	check(atlas.grid.visible, "The almanac back button restores the plant grid")
	atlas.close()
	var hovered: Variant = map.markers.values()[0]
	hovered.mouse_entered.emit()
	check(map.markers.values().all(func(marker):
		return marker.comparison_highlight == (marker.kind == hovered.kind)),
		"Hovering a node enlarges every marker of its kind")
	hovered.mouse_exited.emit()
	check(map.markers.values().all(func(marker): return not marker.comparison_highlight),
		"Leaving a node restores the other markers")
	var legend := map.find_child("Legend_battle", true, false) as HBoxContainer
	legend.mouse_entered.emit()
	check(map.markers.values().all(func(marker):
		var target := 1.18 * 1.2 if marker.kind == "battle" else 1.0
		return marker.comparison_highlight == (marker.kind == "battle") and is_equal_approx(marker.magnification_target, target)),
		"The legend compares every battle marker with 20 percent more magnification")
	legend.mouse_exited.emit()
	check(map.bounty_badges.size() == 3, "All layer-two bounties have clickable map markers")
	var badge: TextureButton = map.bounty_badges.values()[0]
	check(badge.texture_normal == map.BOUNTY_BUBBLE, "Bounty button uses the approved paper art")
	badge.pressed.emit()
	var bounty_info := map.details.get_child(0)
	check(bounty_info.get_children().any(func(child: Node):
		return child is Label and child.text.begins_with("若") and "额外获得一株随机" in child.text),
		"Bounty button opens a condition and reward with no challenge title")
	var bank_visible := false
	for depth in rows.size():
		for node: Dictionary in rows[depth]:
			bank_visible = bank_visible or map.can_withdraw_at(depth, node)
	check(bank_visible, "Map highlights a reachable bank")
	var spawn_summary := run.Spawns.preview(10, "elite", {"waves": {"0": {"flag": true}}})
	check(spawn_summary.begins_with("出怪预算") and not spawn_summary.contains("\n"), "Map spawn preview only shows its summary row")
	var dream_caption := Label.new()
	add_child(dream_caption)
	run.RunPanel.style_dream_box(dream_caption)
	check(dream_caption.get_child_count() == 0, "Dream caption has no background plaque")
	dream_caption.queue_free()
	data.event_deposit.clear()
	map.show_details(0, {"kind": "event", "box": "", "lane": 0})
	var event_info := map.details.get_child(0)
	check(event_info.get_children().filter(func(child: Node): return child is Label).size() == 1,
		"Event detail omits the generic roadside description")
	map.show_details(0, {"kind": "elite", "box": "", "lane": 0})
	var rewards := map.details.get_child(0).get_node("BattleRewardDetails")
	var upgrade_icon := rewards.get_child(0).get_child(0).get_child(0) as TextureRect
	check(upgrade_icon.texture == map.UPGRADE_ICON, "Upgrade reward uses the transparent Peashooter icon")
	var jump_selection := []
	map.submitted.connect(func(target): jump_selection.append(target))
	var future := Vector2i(rows[-1][0].lane, rows.size() - 1)
	map.close_details()
	map.markers[future].pressed.emit()
	check(is_instance_valid(map.details) and jump_selection.is_empty(),
		"Left click previews a future map node without entering it")
	var entry_map := run.RoutePanel.new()
	add_child(entry_map)
	run.populate_route_map(entry_map, rows, -1)
	var entries: Array[int] = []
	entry_map.submitted.connect(func(lane: int): entries.append(lane))
	var entry_lane: int = rows[0][0].lane
	entry_map.markers[Vector2i(entry_lane, 0)].pressed.emit()
	check(entries == [entry_lane] and not is_instance_valid(entry_map.details),
		"Left click enters an immediately reachable map node without opening details")
	entry_map.hide()
	entry_map.queue_free()
	var shortcut := InputEventKey.new()
	shortcut.pressed = true
	shortcut.physical_keycode = KEY_QUOTELEFT
	map._input(shortcut)
	var boss := Vector2i(rows[-1][0].lane, rows.size() - 1)
	map.markers[boss].pressed.emit()
	check(map.jump_enabled and jump_selection == [boss], "Grave key toggles jump, then clicking a disabled route opens that node")
	map.queue_free()
	run.experiment_mode = true
	var screen := run.RunPanel.new()
	screen.use_original_style = true
	add_child(screen)
	var options: Array[Dictionary] = []
	for id: String in ["nut_bite_cooldown", "shooter_seed_four", "ash_cherry_mine", "nut_regen"]:
		options.append(run.Rules.RELICS[id])
	screen.reward_row(options)
	var picker := run.PlantChoice.new()
	add_child(picker)
	picker.offer("Upgrade regression", [2, 4, 33, 35, 40], 1, false, false, true, true)
	await get_tree().process_frame
	await get_tree().process_frame
	for choice: Button in picker.buttons.values():
		var compare := choice.get_node_or_null("PlantUpgradeComparison") as Control
		check(compare != null, "All five choices show the shared comparison")
		if compare != null:
			check(choice.get_global_rect().encloses(compare.get_global_rect()), "Comparison stays inside the choice button")
	picker.queue_free()
	var camp := run.CampPanel.new()
	add_child(camp)
	var conversion_options: Array = run.camp_graft_options()
	check(conversion_options.size() == 5 and conversion_options == run.camp_graft_options(),
		"Camp rolls five stable owned plant choices")
	camp.convert_graft.pressed.emit()
	check(run.plant_choice_panel.buttons.size() == 5, "The middle camp option opens the five plant choices")
	run.plant_choice_panel.submitted.emit([])
	check(not run.camp_service_used(), "Backing out leaves the camp service available")
	camp.convert_graft.pressed.emit()
	var plant: int = conversion_options.filter(func(id: int): return id != 2)[0]
	var expected_grafts: int = run.plant_level(plant)
	var original_collection: Array[int] = data.collection.duplicate()
	var original_levels: Dictionary = data.plant_levels.duplicate()
	var original_grafts: Array[int] = data.graft_inventory.duplicate()
	var existing: int = data.graft_inventory.count(plant)
	run.plant_choice_panel.buttons[plant].pressed.emit()
	var graft_details := run.plant_choice_panel.find_child("GraftConversionPreview", true, false) as Label
	check(graft_details != null and graft_details.text == run.Grafts.description(plant),
		"Selecting a plant displays the matching graft effect below the choices")
	run.plant_choice_panel.confirm.pressed.emit()
	check(plant not in data.collection and data.graft_inventory.count(plant) == existing + expected_grafts,
		"Confirming the camp choice trades the card for one graft per level")
	check(not run.buy_camp_upgrade(2) and run.claim_camp_healing() == 0, "Camp services are exclusive")
	data.collection.assign(original_collection)
	data.plant_levels = original_levels
	data.graft_inventory.assign(original_grafts)
	data.route_service_started = false
	check(run.buy_camp_upgrade(2) and run.plant_level(2) == 2, "Camp upgrade is free and upgrades a first-level card")
	data.route_service_started = false
	data.difficulty = 10
	data.health = 70
	check(run.claim_camp_healing() == 20 and data.health == 90, "Difficulty ten caps camp healing at 20")
	var directory := "user://expedition-greybox-regression/%d" % Time.get_ticks_usec()
	var plants: Array[Dictionary] = [{"id": 1, "level": 5}]
	run.VictoryHistory.save_win(directory, data, plants)
	var history := run.VictoryHistory.load_history(directory)
	check(history.get_value("best", data.character_id, {}).get("difficulty", -1) == 10, "History survives reload")
	DirAccess.remove_absolute(directory.path_join(run.VictoryHistory.FILE))
	DirAccess.remove_absolute(directory)
	check(run.purple_plant_hint(41).contains("双发射手"), "Purple cards identify the actual base plant")
	screen.queue_free()
	camp.queue_free()
	var original_profile: String = Global.user_manager.curr_user_name
	Global.user_manager.curr_user_name = "_expedition_greybox_%d" % Time.get_ticks_usec()
	run.experiment_mode = false
	run.write_checkpoint(data)
	check(run.load_checkpoint() == null, "The old expedition checkpoint is rejected")
	await check_tutorial_dialogue(run)
	check_shop_prices(run, data)
	await check_new_rainbow_rewards(run, data)
	await check_chest(run, data)
	var vending := {"id": "08"}
	var vendor_rng := RandomNumberGenerator.new()
	var health_before_vending: int = data.health
	data.curses.append(run.Curses.EXTRA_LOSS)
	for health in [75, 5]:
		data.health = health
		check(run.event_flow.unavailable(vending, 0).is_empty(), "Transient vending accepts health below the old cost")
		run.event_flow.apply(vending, "08", 0, 0, vendor_rng)
		check(data.health == 10 and data.event_relics.get("event_fleeting") == true,
			"Vending sets health to exactly 10 and grants the same relic, even with the extra-loss curse")
	data.health = health_before_vending
	data.curses.erase(run.Curses.EXTRA_LOSS)
	data.event_relics.erase("event_fleeting")
	await check_event_backdrop(run, data)
	await check_curse_choices(run, data)
	check(run.convert_boss_graft(1) == 5 and data.graft_inventory.count(1) == 5 and 1 not in data.collection,
		"Five-level boss exchange grants five copies and consumes the plant")
	data.graft_inventory.clear()
	data.collection.append(1)
	data.plant_levels[1] = 5
	data.level_index = 0
	var jump_rows: Array[Array] = run.route_rows()
	var last: int = jump_rows.size() - 1
	var target := Vector2i(jump_rows[last][0].lane, last)
	check(run.activate_route_jump(jump_rows, target) and data.level_index == last and data.route_lane == target.x,
		"Map test mode can select the boss directly from the starting layer")
	data.route_path.clear()
	data.route_lane = -1
	await check_graft_inventory(run, data)
	data.level_index = 0
	data.health = 100
	data.difficulty = 1
	data.route_service_started = false
	data.loadout.assign([2, 4, 33])
	data.event_contracts.lane_trial = true
	data.event_contracts.plant_trial = {"id": 8, "silver": 65}
	data.relics["nut_bite_cooldown"] = 1
	data.relics["shooter_seed_four"] = 1
	data.relics["ash_cherry_mine"] = 1
	var corn_support: Array[Dictionary] = run.apply_relic("ash_cob_support")
	check(corn_support.size() == 1 and corn_support[0].id == 48 and 48 in data.collection, "Cob support grants a Cob Cannon card")
	data.relics["support_neighbor_discount"] = 1
	data.support_discount_plant = 4
	check(8 in run.suggested_loadout() and run.plant_level(8) == 4, "Trial card is required and loaned at level 4")
	var tree := get_tree()
	tree.current_scene = null
	start_battle_test(run, original_profile, tree)


func check_route_samples(run: Node) -> void:
	var route = run.Route
	check(route.address(14) == "1-15" and route.address(15) == "2-1"
		and route.address(29) == "2-15" and route.address(30) == "3-1" and route.address(37) == "3-8",
		"The global node index follows the three new layer lengths")
	check([route.terrain(0), route.terrain(6), route.terrain(8), route.terrain(14),
		route.terrain(15), route.terrain(21), route.terrain(23), route.terrain(29),
		route.terrain(30), route.terrain(37)] == [0, 0, 1, 1, 2, 2, 3, 3, 4, 4],
		"Battle scenes follow the day, night and roof portions")
	for sample in 128:
		for chapter in route.ACTS:
			var rows: Array[Array] = route.build(sample, chapter, ["general"], sample % 2 == 0)
			run.Bounties.assign_nodes(rows, sample, chapter)
			check(valid_route(route, rows, chapter), "Valid quota and graph for seed %d layer %d" % [sample, chapter + 1])
		check(route.reveal_mystery(sample, 4, 1) != "shop", "Early mystery cannot be a shop")
	var revealed := {}
	for sample in 128:
		revealed[route.reveal_mystery(sample, 9, 1)] = true
	check(revealed.size() == 3, "Later question marks can reveal all three outcomes")


func valid_route(route, rows: Array[Array], chapter: int) -> bool:
	if rows.size() != route.ACT_DEPTHS[chapter] or rows[-1].size() != 1 or rows[-1][0].kind != "boss":
		return false
	if chapter < 2 and (rows[7].size() < 2 or not rows[7].all(func(node): return node.kind == "chest")):
		return false
	if rows[-2].size() < 2 or not rows[-2].all(func(node): return node.kind == "shop"):
		return false
	var counts := {"shop": 0, "elite": 0, "camp": 0, "mystery": 0, "bounty": 0}
	var reachable_without_elites := {}
	var pair_found := false
	for start: Dictionary in rows[0]:
		reachable_without_elites[start.lane] = true
	for depth in rows.size() - 1:
		var edges := {}
		var next_lanes := {}
		var safe_next := {}
		for node: Dictionary in rows[depth]:
			if counts.has(node.kind):
				counts[node.kind] += 1
			if node.has("bounty"):
				if node.kind != "battle":
					return false
				counts.bounty += 1
			if (chapter == 0 and depth < 5 and node.kind == "shop") or node.next.is_empty():
				return false
			for column: int in node.next:
				var target: Dictionary = route.node_at(rows, depth + 1, column)
				if target.is_empty() or absi(node.lane - column) > 1 or route.crosses(node.lane, column, edges):
					return false
				edges[Vector2i(node.lane, column)] = true
				next_lanes[column] = true
				if reachable_without_elites.has(node.lane) and target.kind != "elite":
					safe_next[column] = true
				pair_found = pair_found or (node.kind == "elite" and target.kind == "elite")
		if next_lanes.size() != rows[depth + 1].size():
			return false
		reachable_without_elites = safe_next
	if chapter < 2:
		return counts.shop == rows[-2].size() + 2 and counts.elite in range(6, 9) and counts.mystery in range(11, 14) \
			and counts.camp - rows[-2].size() == 7 and counts.bounty == 3
	return counts.shop == rows[-2].size() + 1 and counts.camp == rows[-2].size() + 1 and counts.elite in range(3, 5) and counts.mystery in range(3, 5) \
		and counts.bounty == 1 and pair_found and not reachable_without_elites.is_empty()


func check_curse_choices(run: Node, data: Resource) -> void:
	var fixture: Resource = data.duplicate(true)
	run.run_data = fixture
	check(run.Curses.ENTRIES.size() == 18, "All eighteen curses are available in the curse pool")
	check(run.Characters.MAX_DIFFICULTY == 20 and run.Characters.starting_health(90, 15) == 63,
		"Difficulty 15 reduces starting health and preserves max health")
	check(run.Characters.boss_curse_choices(10) == 0 and run.Characters.boss_curse_choices(11) == 3
		and run.Characters.boss_curse_choices(12) == 2 and run.Characters.boss_curse_choices(15) == 2,
		"Difficulty 12 replaces the three-choice boss roll with a two-choice roll")
	var picker := preload("res://scripts/roguelike/expedition_character_select.gd").new()
	add_child(picker)
	picker.set_difficulty(15)
	picker.select_character(run.Characters.ROBOT)
	check(picker.health_label.text == "生命 56/80" and not picker.next_difficulty.disabled,
		"Character selection previews difficulty 15 starting health")
	var gardener := picker.find_child("Character_gardener", true, false) as Button
	var frog := picker.find_child("Character_frog", true, false) as Button
	picker.select_character(run.Characters.GARDENER)
	check(gardener.get_index() + 1 == frog.get_index() and "嫁接槽 +1" in picker.trait_label.text,
		"Gardener is selectable directly to the left of Frog")
	check(picker.portrait.texture.atlas == picker.GARDENER_PORTRAIT and gardener.icon.atlas == picker.GARDENER_PORTRAIT,
		"Gardener uses the selected portrait and a matching character button")
	picker.set_difficulty(20)
	check(picker.next_difficulty.disabled, "Difficulty 20 is the new selection limit")
	check(run.Characters.mower_replacement_factor(15) == 1.0
		and run.Characters.mower_replacement_factor(16) == 2.0
		and run.Characters.mower_loss_factor(19) == 1 and run.Characters.mower_loss_factor(20) == 2,
		"Mower penalties activate at difficulties 16 and 20")
	check(run.Characters.boss_health_factor(16) == 1.0 and run.Characters.boss_health_factor(17) == 1.2
		and run.Characters.chest_graft_count(17) == 2 and run.Characters.chest_graft_count(18) == 1,
		"Boss health and chest graft changes activate at difficulties 17 and 18")
	var normal := CharacterRegistry.ZombieType.Z001Norm
	var cone := CharacterRegistry.ZombieType.Z003Cone
	check(run.Characters.grave_zombie_type(18, 1, 0.0) == normal
		and run.Characters.grave_zombie_type(19, 0, 0.499) == cone
		and run.Characters.grave_zombie_type(19, 0, 0.5) == normal
		and run.Characters.grave_zombie_type(19, 1, 0.999) == cone
		and run.Characters.grave_zombie_type(20, 2, 0.999) == cone,
		"Stronger graves use a half chance in act one and always spawn cones starting in act two")
	var confirm := picker.find_child("ConfirmExpeditionCharacter", true, false) as Button
	var rules: Array[Label] = picker.difficulty_info
	var viewport := get_viewport().get_visible_rect()
	check(not rules[1].text.is_empty() and rules[0].text + "\n" + rules[1].text == run.Characters.difficulty_description(20),
		"All difficulty 20 rules remain in the two-column layout")
	for character: String in run.Characters.CHARACTERS:
		picker.select_character(character)
		await get_tree().process_frame
		await get_tree().process_frame
		check(absf(rules[0].size.x - rules[1].size.x) < 2.0 and viewport.encloses(confirm.get_global_rect())
			and viewport.encloses(rules[0].get_global_rect()) and viewport.encloses(rules[1].get_global_rect()),
			"The difficulty rules and departure button fit for " + character)
	picker.queue_free()
	fixture.difficulty = 15
	fixture.silver = 100
	fixture.curses.assign(run.Curses.ENTRIES.keys().filter(func(id): return id not in [run.Curses.DOWNGRADE, run.Curses.SILVER_LOSS]))
	run.choose_curse(2, "测试诅咒")
	check(run.panel.find_children("*", "Button", true, false).size() == 2, "Curse picker shows exactly two distinct choices")
	var upgrades: Array = fixture.collection.filter(func(id): return fixture.plant_levels.get(id, 1) > 1)
	var levels: Dictionary = fixture.plant_levels.duplicate()
	run.panel.submitted.emit(run.Curses.DOWNGRADE)
	check(upgrades.any(func(id): return fixture.plant_levels[id] == levels[id] - 1), "The downgrade curse lowers an owned plant once")
	run.panel.submitted.emit(true)
	run.choose_curse(2, "测试诅咒")
	check(run.panel.find_children("*", "Button", true, false).size() == 1, "Acquired curses cannot appear again")
	run.panel.submitted.emit(run.Curses.SILVER_LOSS)
	check(fixture.silver in range(30, 71), "Silver curse immediately removes 30 to 70 percent")
	run.panel.submitted.emit(true)
	run.checkpoint()
	var saved: Resource = run.load_checkpoint()
	check(saved != null and saved.curses == fixture.curses, "Curses survive a checkpoint reload")
	run.run_data = data


func check_upgrade_picker_layout(run: Node, data: Resource) -> void:
	var fixture: Resource = data.duplicate(true)
	run.run_data = fixture
	fixture.collection.assign([1, 2, 4, 8, 11, 35, 40])
	fixture.plant_levels.clear()
	fixture.graft_slot_assignments[1] = [5, 2, 15, 29, 39]
	fixture.graft_slot_assignments[11] = [5, 2, 15, 29, 39]
	var lab_mode: bool = run.experiment_mode
	run.experiment_mode = false
	var picker := preload("res://scripts/roguelike/extra_plant_choice.gd").new()
	picker.use_original_style = true
	add_child(picker)
	picker.offer("首领奖励　选择一株植物强化", fixture.collection, 1, false, false, false, true)
	await get_tree().process_frame
	await get_tree().process_frame
	check(picker.find_children("PlantUpgradeComparison", "PanelContainer", true, false).size() == 7
		and get_viewport().get_visible_rect().encloses(picker.confirm.get_global_rect()),
		"Seven upgrade previews with graft effects leave the confirm button visible")
	picker.toggle(1)
	check(not picker.confirm.disabled, "The visible upgrade confirmation remains usable")
	picker.hide()
	picker.queue_free()
	run.run_data = data
	run.experiment_mode = lab_mode


func check_shop_layout(run: Node) -> void:
	var shop := preload("res://scripts/roguelike/expedition_shop.gd").new()
	add_child(shop)
	var stock: Array = run.build_shop_stock()
	var longest := ""
	for relic: Dictionary in run.Rules.RELICS.values():
		if relic.description.length() > longest.length() and relic.rarity < run.Rules.RAINBOW_RARITY:
			longest = relic.description
	stock[4] = run.make_offer("relic", "sun", "词条", "", longest, 1, 54)
	shop.display_stock(stock, func(): return 100, func(_offer): return false, func(): return false)
	await get_tree().process_frame
	await get_tree().process_frame
	var surface := shop.box.get_parent() as Control
	var shelf := shop.box.get_child(1) as GridContainer
	check(shelf.get_child_count() == 14 and get_viewport().get_visible_rect().encloses(surface.get_global_rect()),
		"All fourteen shop tiles and the footer fit in the stone panel without scrolling")
	shop.queue_free()


func check_tutorial_dialogue(run: Node) -> void:
	run.show_opening_tutorial()
	var tutorial := get_tree().current_scene.get_node("ExpeditionOpeningTutorial")
	var dave := tutorial.get_node("CrazyDave") as CrazyDave
	for frame in 240:
		if dave.bubble_2.visible:
			break
		await get_tree().process_frame
	check(dave.bubble_2.visible and "远征" in dave.speech_text_label.text, "Opening Dave tutorial starts from the real dialogue scene")
	if not dave.bubble_2.visible:
		tutorial.queue_free()
		return
	var voice_files := ["crazydaveshort1", "crazydaveshort2", "crazydavelong1", "crazydavelong3", "crazydaveshort3", "crazydavescream"]
	for page in voice_files.size():
		var voice := SoundManager.crazy_dave_player.stream
		check(voice != null and voice.resource_path.get_file() == voice_files[page] + ".ogg",
			"Opening tutorial plays the configured voice for page %d" % (page + 1))
		dave.dave_dialog_mouse_press_panel.signal_dave_dialog_press.emit()
		if page == 0:
			check("嫁接苗" in dave.speech_text_label.text, "A click advances to the graft lesson")
	for frame in 240:
		if not is_instance_valid(tutorial):
			break
		await get_tree().process_frame
	check(not is_instance_valid(tutorial), "The tutorial closes after the last line")
	run.show_opening_tutorial()
	tutorial = get_tree().current_scene.get_node("ExpeditionOpeningTutorial")
	var skip := tutorial.get_node("SkipDaveTutorial") as Button
	check(skip.visible and not skip.disabled, "Skip is available during the arrival animation")
	skip.pressed.emit()
	check(not tutorial.visible and not SoundManager.crazy_dave_player.playing, "Immediate skip hides the tutorial and stops its voice")
	await get_tree().process_frame


func check_shop_prices(run: Node, data: Resource) -> void:
	var fixture: Resource = data.duplicate(true)
	run.run_data = fixture
	fixture.difficulty = 0
	run.shop_stock = run.build_shop_stock()
	var plants := 0
	var grafts := 0
	var has_special := false
	for item in run.shop_stock:
		if item.kind == "plant":
			plants += 1
			var tags: Array = run.natural_plant_tags(item.id)
			has_special = has_special or "灰烬" in tags or "一次性" in tags
		if item.kind == "graft":
			grafts += 1
	check(plants == 4 and grafts == 2 and has_special, "Shop stocks four plants with a special plant and two grafts")
	for offer: Dictionary in run.shop_stock.filter(func(item): return item.kind == "potion"):
		check(run.shop_price(offer.base_price, offer.kind) in range(10, 39), "Potion price is in range")
	var promotions: Array = run.shop_stock.filter(func(offer): return offer.get("promotion", false))
	check(promotions.size() == 1 and promotions.all(func(offer):
		return offer.price * 2 == run.shop_price(offer.base_price, offer.kind)), "Exactly one offer is half price")
	fixture.route_shop_stock.assign(run.shop_stock.duplicate(true))
	check(run.restore_shop_stock().filter(func(offer): return offer.get("promotion", false)) == promotions,
		"Reopening preserves the promoted item and its price")
	fixture.route_shop_stock[9].base_price = 24
	check(run.restore_shop_stock()[9].price == run.shop_stock[9].price, "Reopening a shop updates and preserves the rolled potion price")
	fixture.shop_refreshes = 0
	fixture.silver = 29
	check(not run.refresh_shop_stock() and fixture.silver == 29, "Refreshing with fewer than 30 silver is blocked")
	fixture.silver = 30
	check(run.refresh_shop_stock() and fixture.silver == 0, "Refreshing costs 30 silver")
	check(run.shop_stock.filter(func(offer): return offer.get("promotion", false)).size() == 1, "Refresh rolls one promotion")
	check(run.shop_refresh_price() == 60, "The second refresh costs 60 silver")
	run.shop_stock.clear()
	run.run_data = data


func check_new_rainbow_rewards(run: Node, data: Resource) -> void:
	var fixture: Resource = data.duplicate(true)
	run.run_data = fixture
	fixture.difficulty = 15
	fixture.silver = 123
	fixture.route_service_started = false
	var grafts: Array[Dictionary] = run.apply_relic("rainbow_five_grafts")
	check(grafts.size() == 5 and grafts.all(func(grant): return grant.kind == "graft" and grant.id in run.Grafts.LAB_DONORS)
		and fixture.graft_inventory.size() == data.graft_inventory.size() + 5, "Rainbow relic awards five grafts and reveals all five")
	check(run.apply_relic("rainbow_five_grafts").is_empty(), "Rainbow graft payout can only be granted once")
	run.apply_relic("rainbow_free_shop")
	check(fixture.silver == 0 and fixture.next_shop_free and run.shop_price(40, "plant") > 0,
		"Rainbow shop relic immediately spends all silver and waits for the next shop")
	run.show_shop()
	var refresh := run.panel.find_child("RefreshExpeditionShop", true, false) as Button
	check(not fixture.next_shop_free and fixture.route_shop_free and run.shop_stock.all(func(item): return item.price == 0)
		and refresh.disabled and refresh.text == "本店无法刷新", "The next shop displays all zero prices and disables refresh")
	fixture.silver = 80
	check(not run.refresh_shop_stock() and fixture.silver == 80, "The refresh backend rejects attempts even with enough silver")
	var old_capacity: int = run.capacity()
	check(run.purchase_shop_offer(run.shop_stock[0]) and run.capacity() == old_capacity + 1
		and fixture.silver == 80, "Free card-slot purchase charges zero silver")
	var saved: Resource = run.load_checkpoint()
	check(saved.route_shop_free and not saved.next_shop_free and saved.route_shop_stock[0].sold,
		"Free-shop state and purchased stock survive a checkpoint")
	run.panel.submitted.emit(true)
	await get_tree().process_frame
	run.run_data = saved
	run.show_shop()
	check(run.shop_stock[0].sold and run.shop_stock[1].price == 0 and not run.refresh_shop_stock(),
		"Reopening the same shop keeps free prices and purchase state")
	run.panel.submitted.emit(true)
	await get_tree().process_frame
	saved.route_service_started = false
	saved.route_shop_free = false
	saved.route_shop_stock.clear()
	run.show_shop()
	check(run.shop_stock.any(func(item): return item.price > 0) and run.refresh_shop_stock(),
		"A subsequent shop uses normal prices and refreshes again")
	run.panel.submitted.emit(true)
	await get_tree().process_frame
	run.run_data = data


func check_event_backdrop(run: Node, data: Resource) -> void:
	var fixture: Resource = data.duplicate(true)
	run.run_data = fixture
	fixture.level_index = 1
	fixture.route_lane = run.route_rows()[1][0].lane
	fixture.route_event = {"id": "01"}
	var scene := get_tree().current_scene
	run.show_route_event()
	var map := scene.get_node_or_null("EventRouteBackdrop") as CanvasLayer
	check(map != null and map.visible and map.layer < run.panel.layer, "Event opens over a visible map")
	run.panel.submitted.emit(0)
	check(fixture.route_event.boxes.size() == 4, "Trading a plant earns four boxes")
	# Use passive boxes so every reward can be claimed without optional extra plant choices.
	fixture.route_event.boxes = ["zombie", "zombie", "zombie", "zombie"]
	run.panel.submitted.emit(0)
	check(is_instance_valid(map) and map.visible and map.layer < run.panel.layer, "Box announcement retains the event map")
	run.panel.submitted.emit(true)
	for i in 4:
		check(is_instance_valid(map) and map.visible and map.layer < run.panel.layer, "Box choice retains the event map")
		run.panel.submitted.emit(0)
	await get_tree().process_frame
	check(not is_instance_valid(map), "Event map is removed after claiming the last box")

	fixture.level_index = 14
	fixture.event_seed_order = "mix"
	run.advance_route()
	run.panel.submitted.emit()
	var cultivation_map := scene.get_node_or_null("CultivationRouteBackdrop") as CanvasLayer
	check(cultivation_map != null and cultivation_map.visible and cultivation_map.layer < run.bonus_panel.layer,
		"Cultivation delivery displays over the next layer's map")
	run.bonus_panel.submitted.emit()
	await get_tree().process_frame
	check(not is_instance_valid(cultivation_map), "Cultivation map is removed after confirming the plant reward")
	run.close_panel()
	run.run_data = data


func check_chest(run: Node, data: Resource) -> void:
	var normal_seed: int = data.run_seed
	var original_silver: int = data.silver
	var draw := RandomNumberGenerator.new()
	var pick_index := -1
	data.level_index = 7
	data.route_lane = 0
	var known_passive := ["cashback", "nut_healthy", "shooter_speed", "sun_bite_drop", "shovel_refund"]
	for seed_value in 128:
		draw.seed = hash([seed_value, 7, 0, "chest"])
		draw.randi_range(1, 60)
		var picks: Array = run.ModifierBoxes.draw_standard(data.relics, run.capacity(), draw, 3)
		pick_index = picks.find_custom(func(id): return id in known_passive)
		if pick_index >= 0:
			data.run_seed = seed_value
			break
	check(pick_index >= 0, "A seed without a follow-up reward screen is available")
	if pick_index >= 0:
		run.show_route_chest()
		var saved: Resource = run.load_checkpoint()
		check(saved != null and saved.route_chest.options.size() == 3 			and int(saved.route_chest.silver) in range(1, 61), "Chest saves its silver roll and three options before opening")
		check(data.route_chest.options.all(func(id): return run.Rules.RELICS[id].rarity < run.Rules.RAINBOW_RARITY),
			"Chest choices exclude rainbow rarity")
		var id: String = data.route_chest.options[pick_index]
		var amount: int = data.route_chest.silver
		var rewards := get_tree().current_scene.get_node("ExpeditionRewardList")
		check(rewards.rewards.size() == 3 and rewards.continue_button.disabled, "Chest lists silver, a relic and two grafts as separate claims")
		rewards.rewards[0].pressed.emit()
		await get_tree().process_frame
		rewards.rewards[0].pressed.emit()
		saved = run.load_checkpoint()
		check(saved.route_chest.silver_claimed and saved.silver == original_silver + amount and not saved.relics.has(id),
			"Claiming chest silver saves it once without selecting a relic")
		rewards.rewards[1].pressed.emit()
		run.panel.submitted.emit(pick_index)
		await get_tree().process_frame
		check(rewards.continue_button.disabled and rewards.rewards[1].disabled, "The chest still requires the graft reward")
		rewards.rewards[2].pressed.emit()
		var reel: Node = run.panel
		check(reel.reels.size() == 2 and reel.pull_button.text == "抽奖", "Both chest grafts appear in the manual reel")
		reel.pull_button.pressed.emit()
		await get_tree().create_timer(2.0, true, false, true).timeout
		reel.pull_button.pressed.emit()
		await get_tree().create_timer(0.4, true, false, true).timeout
		check(not rewards.continue_button.disabled and data.graft_inventory.size() == 2,
			"The chest grants both grafts and enables Continue")
		rewards.rewards[2].pressed.emit()
		check(data.graft_inventory.size() == 2, "The chest graft payout cannot be claimed twice")
		rewards.continue_button.pressed.emit()
		await get_tree().process_frame
		saved = run.load_checkpoint()
		check(saved.route_chest.claimed and saved.silver == original_silver + amount and saved.relics.has(id),
			"Chest persists the silver and chosen modifier together")
		check(run.panel == null and saved.graft_inventory.size() == 2, "Both chest grafts survive reloading")
		data.graft_inventory.clear()
		run.run_data = saved
		await run.show_route_chest()
		check(run.run_data.silver == saved.silver and run.panel == null, "Reopening a claimed chest grants nothing")
		run.run_data = data
		data.relics.erase(id)
	data.route_chest.clear()
	data.route_lane = -1
	data.run_seed = normal_seed
	data.silver = original_silver
	var original_slots: int = data.extra_slots
	run.grant_boss_slot()
	check(data.extra_slots == original_slots + 1, "Boss grants a permanent slot")
	data.extra_slots = 12
	run.grant_boss_slot()
	check(data.extra_slots == 12 and run.capacity() == 12, "Boss slot respects the twelve-slot cap")
	data.extra_slots = original_slots


func check_graft_inventory(run: Node, data: Resource) -> void:
	data.route_lane = -1
	data.level_index = 4
	data.pending_graft_offer.assign([1, 2])
	run.checkpoint()
	var saved: Resource = run.load_checkpoint()
	check(saved.pending_graft_offer.is_empty() and saved.graft_inventory.is_empty(),
		"Old four-node offers are discarded on load")
	data.pending_graft_offer.clear()
	check(run.obtain_graft(1) and run.obtain_graft(1) and data.graft_inventory.count(1) == 2,
		"Other graft rewards can still add multiple copies")
	data.graft_inventory.assign([1, 2, 3, 4, 5])
	var library: CanvasLayer = run.GraftPanel.new()
	add_child(library)
	library.manage(false)
	var donor_tile := library.find_child("GraftDonor5", true, false) as Button
	check(donor_tile != null and not donor_tile.disabled, "The expedition graft library displays the available illustrated donor")
	donor_tile.pressed.emit()
	check(library.donor_detail.visible and library.donor_grid.columns == 2
		and library.donor_detail_effect.text.begins_with(run.Grafts.description(5)),
		"Clicking a graft expands details and moves other cards aside")
	donor_tile.pressed.emit()
	check(not library.donor_detail.visible and library.donor_grid.columns == 3, "Clicking the same graft closes its details")
	var original_host: int = library.host
	await get_tree().process_frame
	await get_tree().process_frame
	var portrait: Control = library.preview_frame
	await drag_between(donor_tile.get_global_rect().get_center(), portrait.get_global_rect().get_center())
	check(run.grafts_for(original_host) == [5] and run.available_graft_copies(5) == 0,
		"Dragging a donor onto the portrait attaches it and spends one available copy")
	if not run.grafts_for(original_host).is_empty():
		var charms: Node2D = library.preview_plant.body.get_node("ExpeditionGraftCharms")
		var pendant: Node2D = charms.get_child(0)
		var viewport_frame := library.preview.get_parent() as Control
		var point := portrait.get_global_transform_with_canvas().affine_inverse() * (
			viewport_frame.get_global_transform_with_canvas() * pendant.to_global(Vector2(-3, 13)))
		check(library.pendant_at(point) == 0, "The displayed pendant can be grabbed directly")
		var library_area := library.find_child("GraftLibrary", true, false) as Control
		await drag_between(portrait.get_global_transform_with_canvas() * point, library_area.get_global_rect().get_center())
	check(run.grafts_for(original_host).is_empty() and run.available_graft_copies(5) == 1,
		"Dragging the pendant back to the library restores the available copy")
	var option := library.find_child("GraftHostOption%d" % library.hosts[0], true, false)
	var photo := option.find_child("PlantIcon", true, false) as TextureRect
	check(photo != null and photo.texture != null, "The host selector displays its plant art")
	library.host_picker.pressed.emit()
	check(library.host_popup.visible, "The host button opens the illustrated menu")
	library.host_picker.pressed.emit()
	check(not library.host_popup.visible, "Clicking the host button a second time collapses the menu")
	library.host_picker.pressed.emit()
	(option as Button).pressed.emit()
	check(not library.host_popup.visible and library.host == library.hosts[0], "Clicking a host closes the menu and keeps the chosen plant")
	library.hide()
	library.queue_free()
	check(run.equip_graft(2, 1) and run.equip_graft(4, 1) and run.equip_graft(5, 1)
		and not run.equip_graft(3, 1), "A permanent card cannot equip four grafts")
	check("射手" in run.plant_tags(1) and "阳光" in run.plant_tags(1) and "坚果" in run.plant_tags(1)
		and "一次性" in run.plant_tags(1) and "阳光" not in run.plant_tags(1, false),
		"Host retains its tags, gains raw donor tags and has its native tags on fleeting cards")
	check(run.equip_graft(3, 1, 4) and run.graft_host(4) == 0 and run.grafts_for(1).size() == 3,
		"Swapping returns the old graft to storage in a single action")
	check(run.equip_graft(3, 2) and run.graft_host(3) == 2 and 3 not in run.grafts_for(1),
		"Moving a graft leaves it on just one host")
	saved = run.load_checkpoint()
	check(saved.graft_inventory == data.graft_inventory and saved.graft_assignments == data.graft_assignments,
		"Inventory and assignment survive reloading")
	var before: Dictionary = run.graft_preview_stats(1, 1)
	var after: Dictionary = run.graft_preview_stats(1, 2)
	check(is_equal_approx(run.Grafts.speed_interval(2, before.speed), 30.0)
		and is_equal_approx(run.Grafts.speed_interval(2, after.speed), 25.0)
		and is_equal_approx(before.mine, 30.0) and is_equal_approx(after.mine, 27.0),
		"Graft production and mine cooldown scale separately")
	run.release_plant_grafts(1)
	run.release_plant_grafts(2)
	check(data.graft_assignments.is_empty() and data.graft_inventory.size() == 5, "Removed plants return their grafts")
	data.graft_inventory.clear()


func drag_between(from: Vector2, to: Vector2) -> void:
	var viewport := get_viewport()
	var move := InputEventMouseMotion.new()
	move.position = from
	viewport.push_input(move, true)
	var press := InputEventMouseButton.new()
	press.position = from
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	viewport.push_input(press, true)
	move = InputEventMouseMotion.new()
	move.position = from.lerp(to, 0.20)
	move.relative = move.position - from
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(move, true)
	await get_tree().process_frame
	move = InputEventMouseMotion.new()
	move.position = to
	move.relative = to - from.lerp(to, 0.20)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(move, true)
	var release := InputEventMouseButton.new()
	release.position = to
	release.button_index = MOUSE_BUTTON_LEFT
	viewport.push_input(release, true)
	await get_tree().process_frame


func start_battle_test(run: Node, original_profile: String, tree: SceneTree) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.apply_plant_reward(9)
	run.begin_level()
	var game: MainGameManager
	for attempt in 300:
		await tree.process_frame
		if run.in_battle() and Global.main_game.is_node_ready() \
				and Global.main_game.main_game_progress == MainGameManager.E_MainGameProgress.CHOOSE_CARD:
			game = Global.main_game
			break
	check(is_instance_valid(game), "Battle loads through the real selection screen")
	if not is_instance_valid(game):
		finish(tree, original_profile)
		return
	var rows: Array = game.plant_cell_manager.all_plant_cells
	check(run.blocked_lane >= 0 and run.run_data.mounted_mowers[run.blocked_lane], "Blocked lane keeps its regular mower")
	var blocked: PlantCell = rows[run.blocked_lane][0]
	check(blocked.create_plant(4) == null, "Blocked lane forbids actual planting")
	var slot: CardSlotBattle = game.card_manager.card_slot_battle
	check(is_instance_valid(run.health_badge) and not run.health_badge.visible, "Health stays clear of the card selection panel")
	check(slot.curr_cards.any(func(card: Card): return card.card_plant_type == 8), "Loan appears in actual card slots")
	var selector: CardSlotNorm = game.card_manager.card_slot_norm
	var puff_candidate: Control = selector.card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[9]]
	check(game.game_para.is_day and 9 in run.available_loadout_plants() and puff_candidate.visible,
		"A newly awarded Puff-shroom is displayed in the daytime seed picker")
	var graft_button := selector.find_child("ChooseCardGrafts", true, false) as Button
	var chosen := slot.curr_cards.duplicate()
	var previous_lane: int = run.run_data.route_lane
	run.run_data.route_lane = 0
	run.run_data.graft_inventory.append(9)
	graft_button.pressed.emit()
	check(is_instance_valid(run.graft_panel), "The pre-battle graft button opens the graft manager")
	var donor_slot: int = run.grafts_for(33).size()
	var pult_card := slot.curr_cards[chosen.find_custom(func(card: Card): return card.card_plant_type == 33)]
	var previous_cost := pult_card.sun_cost
	check(run.set_graft_slot(33, donor_slot, 9), "Grafts can be changed after committing to a node and before combat")
	run.graft_panel.submitted.emit(null)
	check(slot.curr_cards == chosen and pult_card.sun_cost == previous_cost - 50,
		"Returning from grafting preserves card order and refreshes the host price")
	run.set_graft_slot(33, donor_slot, 0)
	run.run_data.graft_inventory.pop_back()
	run.run_data.route_lane = previous_lane
	slot.refresh_expedition_prices(false)
	var supporter: Card
	for card in slot.curr_cards:
		if card.card_plant_type == 4:
			supporter = card
	check(is_instance_valid(supporter) and selector.preview_order(supporter, 0)[0] == supporter, "Support slot preview reorders cards")
	if is_instance_valid(supporter):
		selector.refresh_support_preview(supporter, 0)
		check(selector.support_labels[1].visible, "Adjacent support price appears")
	selector._on_texture_button_pressed()
	for attempt in 400:
		await tree.process_frame
		if run.battle_actions_running() and is_instance_valid(run.potion_belt):
			break
	check(run.battle_actions_running(), "Battle starts with a valid loan loadout")
	check(is_instance_valid(run.health_badge) and run.health_badge.visible, "Health meter is visible when battle begins")
	check(run.health_badge.get_parent() == slot.curr_sun_value
		and run.health_badge.get_global_rect().position.y > slot.curr_sun_value.get_global_rect().end.y,
		"Battle health meter is anchored below the current sun value")
	check(is_equal_approx(run.ash_modifiers.butter_chance(0.25), 0.25), "Cob Cannon does not boost butter while off the loadout")
	var cob_card: Card = selector.card_slot_candidate.all_card_candidate_containers_plant[AllCards.plant_card_ids[48]].card
	slot.curr_cards.append(cob_card)
	check(is_equal_approx(run.ash_modifiers.butter_chance(0.25), 0.50), "Cob Cannon in the loadout increases butter odds by 25 percentage points")
	slot.curr_cards.erase(cob_card)
	run.change_health(-5)
	check(run.health_badge.health == 95 and is_instance_valid(run.health_badge.loss), "Health change starts a losing-segment animation")
	if not run.battle_actions_running():
		finish(tree, original_profile)
		return
	await check_motorhome(game)
	var lane := 0 if run.blocked_lane != 0 else 1
	var first: PlantCell = rows[lane][0]
	var second: PlantCell = rows[lane][1]
	var wall := first.create_plant(4)
	var pult := second.create_plant(33)
	check(is_instance_valid(wall) and is_instance_valid(pult), "Test plants can be planted in a legal row")
	if not is_instance_valid(wall) or not is_instance_valid(pult):
		finish(tree, original_profile)
		return
	var base_wall_hp := wall.hp_component.max_hp
	run.run_data.relics["nut_ash"] = 1
	for pulse in 3:
		run.CombatModifiers.ash_harden(func(plant: Plant000Base): return plant == wall)
	check(wall.hp_component.max_hp == roundi(base_wall_hp * 1.45) and wall.get_meta(&"ash_hardened") == 3,
		"Ash coverage triggers on the same nut three times")
	run.run_data.relics["nut_healthy"] = 1
	run.CombatModifiers.refresh_plants()
	check(wall.hp_component.max_hp == roundi(base_wall_hp * 1.70 * 1.45), "Nut health modifier adds 70 percent maximum health")
	check(is_equal_approx(run.plant_cooldown(4, 30.0, 1), 60.0), "Nut health modifier still doubles base planting cooldown")
	var speed_kind := Plant000Base.E_Influence_Speed_Factor
	wall.update_speed_factor(1.2, speed_kind.PlantLevel)
	wall.update_combined_speed_factor(speed_kind.ExpeditionFamilies, {"射手支援": 0.1})
	wall.update_speed_factor(1.3, speed_kind.ExpeditionPotion)
	wall.update_speed_factor(0.7, speed_kind.ExpeditionStance)
	first.click_cell.emit(first)
	first.click_cell.emit(first)
	check(wall.speed_readout.visible and wall.speed_readout.text == "×1.3" and not is_instance_valid(wall.speed_details),
		"Left clicks only show the compact speed")
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	first.button.gui_input.emit(right_click)
	var details: String = wall.speed_details.text
	check(wall.speed_details.visible and is_equal_approx(wall.behavior_speed(), 1.3)
		and "植物等级" in details and "射手支援" in details and "速度药水" in details and "观者" in details,
		"Right click shows the additive speed total and contributing effects")
	wall.update_speed_factor(1.0, speed_kind.ExpeditionPotion)
	check("速度药水" not in wall.speed_details.text, "Open speed breakdown follows expiring effects")
	first.click_cell.emit(first)
	check(not wall.speed_details.visible and wall.speed_readout.visible, "Left click returns to the compact readout")
	wall.update_speed_factor(1.0, speed_kind.PlantLevel)
	wall.update_combined_speed_factor(speed_kind.ExpeditionFamilies, {})
	wall.update_speed_factor(1.0, speed_kind.ExpeditionStance)
	var seed: Card = slot.curr_cards[0]
	seed.card_cool()
	var before_cooldown := seed._cool_timer
	var attacker := Zombie000Base.new()
	wall.be_zombie_eat_once(attacker)
	check(is_equal_approx(seed._cool_timer, maxf(0.0, before_cooldown - 0.5)), "First bite reduces the active cooldown by half a second")
	wall.be_zombie_eat_once(attacker)
	attacker.free()
	check(is_equal_approx(seed._cool_timer, maxf(0.0, before_cooldown - 1.0)), "Second bite applies another half-second reduction")
	var shooter_cell: PlantCell = rows[lane][3]
	var shooter := shooter_cell.create_plant(1)
	await get_tree().process_frame
	var base_speed := shooter.behavior_speed()
	run.run_data.relics["shooter_speed"] = 1
	run.run_data.relics["support_all_speed"] = 1
	run.CombatModifiers.refresh_plants()
	var expected_speed := base_speed + 0.10 + 0.02 * slot.curr_cards.size()
	check(is_equal_approx(shooter.behavior_speed(), expected_speed), "Shooter and support relics increase actual combat speed additively")
	var almanac: AlmanacCharacterShowPanel = preload("res://scenes/almanac/almanac_character_show_panel.tscn").instantiate()
	tree.current_scene.add_child(almanac)
	almanac.almanac_update_plant_panel(CharacterRegistry.PlantType.P001PeaShooterSingle)
	var interval := almanac.PlantBehaviorIntervals.seconds(shooter.scaled_behavior_interval(shooter.get_node("AttackComponent").attack_cd))
	var preview_speed: float = run.almanac_plant_speed(1, run.plant_level(1))
	check(is_equal_approx(preview_speed, expected_speed), "Almanac speed matches combat (%f vs %f)" % [preview_speed, expected_speed])
	check(("攻击间隔：" + interval) in almanac.character_text_1.text,
		"Almanac uses the combat attack interval %s in %s" % [interval, almanac.character_text_1.text])
	check(run.Grafts.description(1) in almanac.character_text_1.text, "Almanac displays the matching graft effect")
	almanac.queue_free()
	run.run_data.relics.erase("shooter_speed")
	run.run_data.relics.erase("support_all_speed")
	run.CombatModifiers.refresh_plants()
	for placement in 3:
		run.on_manual_planting(1, shooter_cell, shooter)
	check(run.shooter_plantings == 3, "Shooter planting counts toward four")
	shooter.is_from_fleeting_card = true
	run.register_planted(shooter, 0)
	check(run.shooter_plantings == 3, "A fleeting shooter cannot trigger its own drop")
	shooter.is_from_fleeting_card = false
	run.on_manual_planting(1, shooter_cell, shooter)
	check(run.shooter_plantings == 0, "Fourth ordinary shooter releases the reward")
	var cherry_cell: PlantCell = rows[lane][4]
	var cherry := cherry_cell.create_plant(3)
	run.ash_modifiers.on_ability(cherry)
	cherry.character_death_disappear()
	await tree.process_frame
	var mine := cherry_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Norm] as Plant005PotatoMine
	check(is_instance_valid(mine) and mine.is_prepare_end and mine.bomb_component.is_auto_bomb_in_death, "Cherry leaves a fully armed potato mine")
	run.run_data.potions.assign(["guard"])
	run.potion_belt.refresh_belt()
	var potion_click := InputEventMouseButton.new()
	potion_click.pressed = true
	potion_click.button_index = MOUSE_BUTTON_RIGHT
	var potion_slot: Button = run.potion_belt.buttons[0]
	potion_slot.gui_input.emit(potion_click)
	check(run.potion_belt.details.visible and "护苗药水" in run.potion_belt.details_text.text
		and run.run_data.potions.size() == 1 and run.potion_belt.target_slot == -1,
		"Right-click describes the potion without consuming or targeting it")
	potion_slot.gui_input.emit(potion_click)
	check(not run.potion_belt.details.visible, "Right-click again closes the potion description")
	run.potion_belt.use(0)
	var empty: PlantCell = rows[lane][2]
	check(run.potion_belt.select_cell(empty) and run.run_data.potions.size() == 1, "Empty cell doesn't consume guard")
	check(run.potion_belt.select_cell(first) and run.run_data.potions.is_empty(), "Guard is consumed only on a plant")
	var hp: int = wall.hp_component.curr_hp
	wall.be_zombie_eat(hp + 1, null)
	wall.be_flattened()
	check(wall.hp_component.curr_hp == hp and wall.be_bungi() == null, "Guard prevents damage, flattening and theft")
	check(is_instance_valid(wall.get_node_or_null("ExpeditionProtection")), "Guard uses a game-time timer")
	var repeater := empty.create_plant(8)
	var shot_rng := RandomNumberGenerator.new()
	var shot_seed := -1
	for candidate in 4096:
		shot_rng.seed = candidate
		var roll := shot_rng.randf()
		if roll >= 0.005 and roll < 0.008:
			shot_seed = candidate
			break
	check(shot_seed >= 0 and is_instance_valid(repeater), "Shot test can compare the same roll between both thresholds")
	if shot_seed >= 0 and is_instance_valid(repeater):
		run.run_data.relics["shooter_pea_grow"] = 1
		run.run_data.relics["shooter_double_grow"] = 1
		var normal_rng: RandomNumberGenerator = run.rng
		run.rng = shot_rng
		shot_rng.seed = shot_seed
		run.CombatModifiers.on_shot(shooter)
		shot_rng.seed = shot_seed
		run.CombatModifiers.on_shot(repeater)
		run.rng = normal_rng
		await tree.process_frame
		var growth: Plant000Base = shooter_cell.plant_in_cell[CharacterRegistry.PlacePlantInCell.Norm]
		check(is_instance_valid(growth) and growth.plant_type == 41, "Peashooter evolves on a roll from 0.5 to 0.8 percent")
		var repeater_growth: Plant000Base = empty.plant_in_cell[CharacterRegistry.PlacePlantInCell.Norm]
		check(is_instance_valid(repeater_growth) and repeater_growth.plant_type == 41, "Repeater also evolves on a roll below 1 percent")
	var grave_cell: PlantCell = rows[lane][7]
	var graves := game.plant_cell_manager.tomb_stone_manager
	graves.warn_grave(grave_cell, game.main_game_slope)
	check(grave_cell.has_meta(&"grave_pending") and not is_instance_valid(grave_cell.tombstone), "Crack appears before a grave")
	var blocking_plant := grave_cell.create_plant(1)
	await tree.create_timer(1.6, false).timeout
	check(is_instance_valid(blocking_plant) and not is_instance_valid(grave_cell.tombstone), "Planting cancels an incoming grave")
	var eligible_rows: Array[Array] = []
	for row: Array in rows:
		eligible_rows.append(row.filter(func(cell: PlantCell):
			return graves.can_grow_grave(cell, game.main_game_slope)))
	run.level_elite_buff = run.Spawns.EliteBuff.GRAVE_ROW
	run.run_data.difficulty = 0
	run.start_growth_graves(game)
	var affected_rows := 0
	for available: Array in eligible_rows:
		var spawned := available.filter(func(cell: PlantCell): return is_instance_valid(cell.tombstone))
		if not spawned.is_empty():
			affected_rows += 1
			check(spawned.size() == available.size(), "Opening graves fill every eligible cell in the selected row")
	check(affected_rows == 1 and not is_instance_valid(grave_cell.tombstone) and is_instance_valid(blocking_plant),
		"Opening grave trait affects a single row and preserves occupied cells")
	run.battle_plantings[8] = 5
	var rewards: Dictionary = run.event_flow.finish_battle(200)
	check(rewards.bonus_box_choices == 3 and int(rewards.plant_trial.id) == 8, "Contracts award triple choices and successful trial")
	await check_battle_curses(run, game, lane, wall)
	await check_automatic_potion(run, tree)
	check_consecutive_grave_flags(game)
	check_mower_home_race(game)
	finish(tree, original_profile)


func check_motorhome(game: MainGameManager) -> void:
	var manager: ZombieManager = game.zombie_manager
	var row: ZombieRow = manager.all_zombie_rows[0]
	var type := CharacterRegistry.ZombieType.Z028Motorhome
	var car := manager.create_norm_zombie(type, row, {
		Zombie000Base.E_ZInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsNorm,
		Zombie000Base.E_ZInitAttr.Lane: 0,
	}, Vector2(560, row.zombie_create_position.global_position.y)) as Zombie028Motorhome
	check(is_instance_valid(car) and car.lane == 1 and car.hp_component.max_hp == 4000,
		"Motorhome has 4000 HP and an attempted first-row spawn is moved to row two")
	if not is_instance_valid(car):
		return
	var area := car.hurt_box_component.hurt_box_real
	var shape := area.get_child(0) as CollisionShape2D
	var footprint := shape.shape as RectangleShape2D
	var cell: PlantCell = game.plant_cell_manager.all_plant_cells[car.lane][0]
	var spacing := absf(manager.all_zombie_rows[1].zombie_create_position.global_position.y - row.zombie_create_position.global_position.y)
	check(is_equal_approx(footprint.size.x, cell.size.x * 3.0) and is_equal_approx(footprint.size.y, spacing * 2.0),
		"Motorhome hitbox is exactly three columns wide and two rows tall")
	var pea_scene: PackedScene = Global.bullet_registry.get_bullet_scenes(BulletRegistry.BulletType.Bullet001Pea)
	for lane in [0, 1, 2]:
		var bullet := pea_scene.instantiate() as BulletLinear000Base
		bullet.init_bullet({Bullet000NormBase.E_InitParasAttr.BulletLane: lane, Bullet000NormBase.E_InitParasAttr.Direction: Vector2.RIGHT})
		game.bullets.add_child(bullet)
		var hp := car.hp_component.curr_hp
		bullet._on_area_2d_attack_area_entered(area)
		check(car.hp_component.curr_hp == hp - (20 if lane < 2 else 0), "Projectile lane %d resolves against the correct Motorhome footprint" % lane)
		bullet.queue_free()
	var blocked := RoguelikeRun.blocked_lane
	RoguelikeRun.blocked_lane = -1
	var plants: Array[Plant000Base] = []
	for lane in [0, 1, 2]:
		var target: PlantCell = game.plant_cell_manager.all_plant_cells[lane][3]
		plants.append(target.create_plant(4))
	check(plants.all(func(plant): return is_instance_valid(plant)), "Motorhome crush fixtures are planted")
	check(plants.all(func(plant): return is_instance_valid(plant)), "Motorhome test plants were placed on all three rows")
	RoguelikeRun.blocked_lane = blocked
	var target_cell: PlantCell = game.plant_cell_manager.all_plant_cells[0][3]
	car.global_position.x = target_cell.get_global_rect().get_center().x + 16.0
	car.previous_x = car.global_position.x
	var starting_x := car.global_position.x
	await get_tree().create_timer(0.5).timeout
	check(car.wheel_angle < -0.2 and car.wheel_dust.emitting,
		"The wheels roll in the direction of travel and dust emits while driving")
	check(absf(starting_x - car.global_position.x - 12.41) < 1.0,
		"Motorhome drives continuously at 80% of Gargantuar's average walk speed")
	check((not is_instance_valid(plants[0]) or plants[0].is_death)
		and (not is_instance_valid(plants[1]) or plants[1].is_death)
		and is_instance_valid(plants[2]) and not plants[2].is_death,
		"Motorhome flattens both rows as it drives, leaving the neighboring row intact")
	if is_instance_valid(plants[2]):
		plants[2].character_death_disappear()
	var initial := manager.all_zombies_1d.duplicate()
	car.be_attack_to_death(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var passengers := manager.all_zombies_1d.filter(func(zombie: Zombie000Base): return zombie not in initial)
	check(passengers.size() == 6 and passengers.all(func(zombie: Zombie000Base): return zombie.lane in [0, 1] and zombie.zombie_type != type),
		"Destroying a Motorhome releases exactly six non-vehicle passengers")
	for passenger: Zombie000Base in passengers:
		passenger.character_death_disappear()
	await get_tree().process_frame


func check_mower_home_race(game: MainGameManager) -> void:
	var mowers := game.game_item_manager.gim_lawn_mover
	var lane := mowers.all_lawn_movers.find_custom(func(mower: LawnMover):
		return is_instance_valid(mower) and not mower.arriving and not mower.is_moving)
	check(lane >= 0, "Home interception test has an available mower")
	if lane < 0:
		return
	var mower := mowers.all_lawn_movers[lane]
	var row := game.zombie_manager.all_zombie_rows[lane]
	var zombie := game.zombie_manager.create_norm_zombie(CharacterRegistry.ZombieType.Z027BlackFootball, row, {
		Zombie000Base.E_ZInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsNorm,
		Zombie000Base.E_ZInitAttr.Lane: lane,
	}, mower.global_position - Vector2(12, 0))
	mower._start_mower()
	game.background_manager.home.resolve_home_entry(weakref(zombie))
	check(zombie.is_death and game.main_game_progress == MainGameManager.E_MainGameProgress.MAIN_GAME,
		"A starting mower kills a black football zombie before the home event can end the battle")


func check_automatic_potion(run: Node, tree: SceneTree) -> void:
	var belt: CanvasLayer = run.potion_belt
	var previous: Array[String] = run.run_data.potions.duplicate()
	run.run_data.potions.clear()
	belt.drop_potion("sun", Vector2(550, 300))
	await tree.create_timer(0.6, true, false, true).timeout
	check(run.run_data.potions == ["sun"] and belt.ground.is_empty(), "A landed potion is collected without a click")
	run.run_data.potions.resize(15)
	run.run_data.potions.fill("sun")
	run.run_data.potions[1] = "time"
	belt.drop_potion("ice", Vector2(550, 300))
	await tree.create_timer(0.6, true, false, true).timeout
	check(belt.replacing, "Automatic pickup offers a replacement when all fifteen potion slots are occupied")
	if belt.replacing:
		run.panel.submitted.emit(1)
	check(run.run_data.potions.size() == 15 and run.run_data.potions.count("sun") == 14
		and run.run_data.potions.back() == "ice" and belt.ground.is_empty(),
		"Replacing a potion keeps fifteen slots and collects the drop once")
	run.run_data.potions.assign(previous)
	belt.refresh_belt()


func check_consecutive_grave_flags(game: MainGameManager) -> void:
	var manager := game.zombie_manager
	var waves := manager.zombie_wave_manager
	var graves := game.plant_cell_manager.tombstone_list.size()
	check(graves > 0, "Consecutive flag test has actual graves")
	waves.is_have_tombston = true
	waves.planned_flags.assign([1, 2])
	waves.flag_progress_bar.flag_arr.append(waves.flag_progress_bar.flag_arr[0])
	waves.spawn_config = {"waves": {"2": {"flag": true, "only": true}, "3": {"flag": true, "only": true}}}
	for flag in waves.planned_flags:
		waves.curr_wave = flag
		waves.start_expedition_wave()
		var rising := manager.all_zombies_1d.filter(func(zombie: Zombie000Base):
			return zombie.curr_wave == flag and zombie.is_body_up_from_ground)
		check(rising.size() == graves, "Every grave spawns at flag %d with only specified zombies enabled" % flag)


func check_battle_curses(run: Node, game: MainGameManager, lane: int, wall: Plant000Base) -> void:
	var previous_kind: String = run.level_route_kind
	var producer := Plant000Base.new()
	producer.plant_type = CharacterRegistry.PlantType.P010SunShroom
	run.level_route_kind = "boss"
	check(run.produced_sun_value(producer, 15) == 40 and run.produced_sun_value(producer, 25) == 50
		and run.produced_sun_value(producer, 50) == 75, "Boss bonus adds 25 sun to every Sun-shroom stage")
	producer.plant_type = CharacterRegistry.PlantType.P002SunFlower
	check(run.produced_sun_value(producer, 25) == 50, "Boss Sunflower still produces 50 sun")
	run.level_route_kind = "battle"
	check(run.produced_sun_value(producer, 25) == 25, "Regular battles still use the base sun value")
	run.level_route_kind = previous_kind
	producer.free()
	var curses = run.Curses
	var all_rows := game.plant_cell_manager.all_plant_cells
	var count_filled_rows := func() -> int:
		return all_rows.filter(func(row: Array): return row.all(func(cell: PlantCell): return is_instance_valid(cell.tombstone))).size()
	var previous_grave_rows: int = count_filled_rows.call()
	run.level_elite_buff = run.Spawns.EliteBuff.NONE
	run.run_data.curses.assign([curses.GRAVE_ROW])
	run.start_growth_graves(game)
	check(int(count_filled_rows.call()) == previous_grave_rows + 1, "Opening grave curse fills one entire land row")
	var fog: Fog = game.background_manager.FOG.instantiate()
	game.background_manager.frontground.add_child(fog)
	var edge: PlantCell = all_rows[0][-1]
	fog.limit_to_right_column(edge)
	check(fog.get_parent() == game.background_manager.frontground
		and is_equal_approx(fog.start_global_positon_x + fog.dynamic_fog.size.x * 0.15, edge.get_global_rect().get_center().x),
		"Curse fog centers its fade on the last column without a clipping boundary")
	fog.queue_free()
	run.run_data.difficulty = 15
	run.run_data.curses.assign([curses.PRICE_FLOOR, curses.LOCKED_CARD, curses.NO_KNOCKBACK,
		curses.FRAGILE, curses.CRUSH_GRAVE, curses.SLOW_PLANTS, curses.LONG_COOLDOWN,
		curses.MOWER_LOSS, curses.REPEATED_PLANTING, curses.CONE_ZOMBIES, curses.FAST_FLAG,
		curses.NIGHT_SUN, curses.OPENING_LOSS, curses.EXTRA_LOSS])
	run.run_data.relics["priority_investment"] = 1
	var preview: Array[Card] = []
	check(run.plant_price(100, 100, 0, 1) == 25 and run.plant_price(75, 75, -1, 12, preview, true, 1) == 100,
		"Minimum price overrides a free slot and difficulty 14 raises the buster price")
	var base_cooldown: float = run.plant_cooldown(1, 10.0, 1)
	run.record_curse_planting(1)
	run.record_curse_planting(1)
	check(is_equal_approx(base_cooldown, 11.0) and is_equal_approx(run.plant_cooldown(1, 10.0, 1), 11.4),
		"General cooldown and same-plant stacking apply additively")
	var previous_speed := wall.behavior_speed()
	run.CombatModifiers.refresh_plants()
	check(is_equal_approx(wall.behavior_speed(), previous_speed - 0.15), "Slow plants curse affects real plant speed")
	var night: Array[String] = [curses.SLOW_PLANTS, curses.NIGHT_SUN]
	check(is_equal_approx(curses.speed_parts(night, 2, true)["昼夜易位诅咒"], -0.30)
		and is_equal_approx(curses.speed_parts(night, 10, true)["昼夜易位诅咒"], 0.30)
		and not curses.speed_parts(night, 2, false).has("昼夜易位诅咒"),
		"Night curse speeds up Sun-shroom and slows Sunflower at night only")
	run.locked_curse_plant = run.choose_locked_curse_plant()
	check(run.locked_curse_plant in run.run_data.collection and run.suggested_loadout()[0] == run.locked_curse_plant,
		"One eligible owned card is locked to the lead slot")
	var selector := game.card_manager.card_slot_norm
	selector.set_roguelike_selection(run.suggested_loadout())
	selector.set_roguelike_selection([])
	check(selector.card_slot_battle.curr_cards[0].card_plant_type == run.locked_curse_plant
		and selector.card_slot_battle.curr_cards.size() == 1, "Replacing the loadout keeps the lock")
	var manager := game.zombie_manager
	var wave := manager.zombie_wave_manager.planned_flags[-1]
	var zombie: Zombie000Base = manager.zombie_wave_manager.zombie_wave_create_manager.wave_create_zombie(CharacterRegistry.ZombieType.Z001Norm, lane, wave)
	check(zombie.zombie_type == CharacterRegistry.ZombieType.Z003Cone
		and is_equal_approx(zombie.move_component.expedition_movement_multiplier, 1.32),
		"Ordinary zombie converts to a conehead and receives the final flag speed buff")
	var tweens_before := get_tree().get_processed_tweens().size()
	zombie.move_component.push_back(30.0)
	check(get_tree().get_processed_tweens().size() == tweens_before, "Knockback immunity prevents recoil")
	var empty: PlantCell = game.plant_cell_manager.all_plant_cells[lane][6]
	var plant := empty.create_plant(1)
	await get_tree().process_frame
	check(run.CombatModifiers.plant_damage(plant, 10) == 100, "Fragile living plant takes tenfold damage")
	var fleeting := game.card_manager.spawn_fleeting_card(4, empty)
	check(fleeting.sun_cost == 25, "Temporary plant cards respect the minimum price")
	plant.be_flattened_from_enemy(zombie)
	await get_tree().process_frame
	check(is_instance_valid(empty.tombstone), "Crushed plant creates a tombstone at its position")
	run.level_route_kind = "elite"
	var health: int = run.run_data.health
	run.on_lawn_mower_started(lane)
	check(run.run_data.health == health - 8, "Mower and extra loss curses both apply")
	run.run_data.difficulty = 0
	run.start_economy_timers(game)
	check(run.run_data.health == health - 11, "Opening loss stacks with extra loss")


func finish(tree: SceneTree, original_profile: String) -> void:
	var folder := RoguelikeRun.checkpoint_path().get_base_dir()
	RoguelikeRun.clear_checkpoint()
	DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(folder.get_base_dir())
	Global.user_manager.curr_user_name = original_profile
	print("EXPEDITION GREYBOX: ", checks, " checks, ", failures.size(), " failures")
	tree.quit(0 if failures.is_empty() else 1)
