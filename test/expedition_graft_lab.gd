extends Node

const ATTR = Bullet000NormBase.E_InitParasAttr
const INFO = CharacterRegistry.PlantInfoAttribute
const PLACE = CharacterRegistry.PlacePlantInCell
const VISUAL = preload("res://scripts/roguelike/expedition_graft_visual.gd")

var checks := 0
var failures := 0


func _ready() -> void:
	run_checks.call_deferred()


func check(condition: bool, title: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(title)


func run_checks() -> void:
	var tree := get_tree()
	reparent(tree.root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.save_service.stop_autosave()
	RoguelikeRun.start_experiment()
	if not await enter_battle():
		tree.quit(1)
		return
	if "--shop-preview" in OS.get_cmdline_user_args():
		RoguelikeRun.show_shop()
		await tree.create_timer(0.65).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("pvz-graft40-shop.png"))
		print("GRAFT SHOP PREVIEW READY")
		tree.quit()
		return
	if "--preview" in OS.get_cmdline_user_args():
		configure(1, [6, 27, 28])
		plant_at(1, 1, 2)
		Global.main_game.card_manager.card_slot_battle.sun_value = 1000
		await tree.process_frame
		await tree.process_frame
		RoguelikeRun.open_graft_collection()
		await get_tree().create_timer(0.65).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("pvz-graft40-lab.png"))
		print("GRAFT LAB PREVIEW READY")
		queue_free()
		return

	var spawner := Global.main_game.zombie_manager.zombie_wave_manager.zombie_wave_create_manager
	check(spawner.wave_create_zombie(CharacterRegistry.ZombieType.Z028Motorhome, 1, -1) == null,
		"Motorhome cannot be forced to spawn on a pool map")
	check([0, 1, 2, 3, 4].filter(func(area): return RoguelikeRun.Spawns.supported(28, area)) == [0, 1],
		"Motorhome is eligible only in daytime and nighttime lawn spawn pools")
	await check_cattail_retargeting()
	await check_elemental_gargantuars()
	await check_expanded_potion_belt()
	check_graft_anchor_coverage()
	await check_fleeting_cards()
	await check_revised_relics()
	await check_minor_relic_conditions()
	await check_starfruit_attack_relic()
	await check_screen_door_reflection()
	await check_cabbage_purchase_relic()
	await check_cactus_piercing_relic()
	await check_speed_inheritance()
	for donor: int in RoguelikeRun.Grafts.LAB_DONORS:
		check(RoguelikeRun.obtain_graft(donor), "Lab can obtain donor %d" % donor)
		check(not RoguelikeRun.Grafts.description(donor).is_empty() and VISUAL.texture_for(donor) != null,
			"Description and pendant exist for donor %d" % donor)
	check(17 in RoguelikeRun.Rules.STARTER and 34 in RoguelikeRun.Rules.STARTER
		and not RoguelikeRun.plant_can_upgrade(17) and not RoguelikeRun.plant_can_upgrade(34), "Both starter supports have fixed levels")
	check(17 not in RoguelikeRun.victory_upgrade_pool("elite") and 34 not in RoguelikeRun.victory_upgrade_pool("elite"),
		"Elite rewards never offer support plant upgrades")
	var stock := RoguelikeRun.build_shop_stock()
	var stock_counts := {}
	for offer: Dictionary in stock:
		stock_counts[offer.kind] = stock_counts.get(offer.kind, 0) + 1
	check(stock.size() == 14 and stock_counts == {"slot": 1, "plant": 3, "relic": 2, "box": 2, "potion": 3, "graft": 3},
		"Shop delivers exact category counts")
	RoguelikeRun.shop_stock.assign(stock)
	var potion: Dictionary = stock[8]
	var graft_offer: Dictionary = stock[11]
	var held := RoguelikeRun.graft_stock().count(graft_offer.id)
	check(RoguelikeRun.purchase_shop_offer(potion) and potion.id in RoguelikeRun.run_data.potions,
		"Potion purchase fills the real belt")
	check(RoguelikeRun.purchase_shop_offer(graft_offer) and RoguelikeRun.graft_stock().count(graft_offer.id) == held + 1,
		"Graft purchase adds a copy")
	RoguelikeRun.shop_stock.clear()
	check(RoguelikeRun.obtain_graft(9) and RoguelikeRun.obtain_graft(9), "Stock counts identical grafts")
	check(RoguelikeRun.set_graft_slot(1, 0, 9) and RoguelikeRun.set_graft_slot(1, 1, 9)
		and RoguelikeRun.set_graft_slot(1, 2, 9), "Three identical donors fit one card")
	check(not RoguelikeRun.set_graft_slot(1, 3, 6), "Fourth graft is refused")
	check(RoguelikeRun.plant_price(100, 100, -1, 1) == 0, "Three price reductions have a zero floor")
	check(42 in RoguelikeRun.run_data.collection and not RoguelikeRun.set_graft_slot(42, 0, 9)
		and not RoguelikeRun.equip_graft(9, 42) and "紫卡不可嫁接" in RoguelikeRun.purple_plant_hint(42),
		"Purple plants cannot equip grafts and display the restriction")
	var copies_before_removal := RoguelikeRun.available_graft_copies(9)
	check(RoguelikeRun.set_graft_slot(1, 1, 0) and RoguelikeRun.available_graft_copies(9) == copies_before_removal + 1, "Remove returns the chosen copy")

	configure(1, [6, 27, 28])
	configure(8, [8, 19, 40])
	configure(4, [24, 31, 13])
	configure(2, [12])
	configure(9, [17])
	var pea := plant_at(1, 1, 0)
	var repeater := plant_at(8, 2, 0)
	var walnut := plant_at(4, 3, 0)
	var target := spawn_zombie(1, 1)
	var pult_target := spawn_zombie(1, 2)
	var bite_target := spawn_zombie(1, 3)
	await tree.process_frame
	await tree.process_frame

	check(pea.get_node("Body/ExpeditionGraftCharms").get_child_count() == 3, "Three charms attach to the battle host")
	var shots := pea.graft_combat
	var bullet := shots.native_projectile(1, parameters(pea, target), true)
	check(bullet.max_attack_num == 2, "Cactus allows one additional zombie hit")
	var hp: int = target.hp_component.get_all_hp()
	bullet.attack_once(target)
	check(target.hp_component.get_all_hp() < hp, "First piercing hit deals damage")
	bullet.attack_once(target)
	check(bullet.curr_attack_num == 1, "Piercing cannot hit the same zombie twice")
	bullet.attack_once(pult_target)
	check(bullet.curr_attack_num == 2, "Piercing hits a second zombie")
	check(shots.ready_push_count() == 0, "Knockback enters its own cooldown")

	var volley := repeater.graft_combat
	for graft: Dictionary in volley.grafts:
		graft.cooldown = 0.0
	var bullets: Node2D = Global.main_game.bullets
	pea.attack_component.disable_component(ComponentNormBase.E_IsEnableFactor.Character)
	repeater.attack_component.disable_component(ComponentNormBase.E_IsEnableFactor.Character)
	var emitted: Array[int] = []
	var watch_shots := func(node: Node):
		if node is Bullet000NormBase and node.bullet_type in [BulletRegistry.BulletType.Bullet001Pea, BulletRegistry.BulletType.Bullet012Melon]:
			emitted.append(node.bullet_type)
	bullets.child_entered_tree.connect(watch_shots)
	var original_rng := RoguelikeRun.rng
	RoguelikeRun.rng = seeded_roll(0.35, false)
	volley.native_projectile(1, parameters(repeater, pult_target), true)
	volley.native_projectile(1, parameters(repeater, pult_target), false)
	check(emitted.size() == 2 and volley.attacks == 1,
		"Only the native shots appear immediately and a second native bullet does not count as another attack")
	await tree.create_timer(0.16, false).timeout
	check(emitted.size() == 2, "Double and three-lane grafts have not fired before 0.3 seconds")
	await tree.create_timer(0.17, false).timeout
	check(emitted.size() == 6, "Four independent double and three-lane follow-up shots are created after the delay, observed %s" % [emitted])
	check(shots.cooldown_display.entries.any(func(entry): return int(entry.id) == 28 and entry.text.ends_with("秒")),
		"Knockback graft displays a live cooldown beneath the plant")
	emitted.clear()
	RoguelikeRun.rng = seeded_roll(0.35, true)
	volley.native_projectile(1, parameters(repeater, pult_target), true)
	RoguelikeRun.rng = original_rng
	check(emitted == [BulletRegistry.BulletType.Bullet001Pea], "A successful watermelon graft roll only queues the extra shot")
	await tree.create_timer(0.32, false).timeout
	check(emitted == [BulletRegistry.BulletType.Bullet001Pea, BulletRegistry.BulletType.Bullet012Melon],
		"Successful melon graft roll releases a visible watermelon after the attack")
	bullets.child_entered_tree.disconnect(watch_shots)

	check(walnut.graft_count(24) == 1 and walnut.hp_component.max_hp == 8000 and not walnut.is_can_ladder,
		"Tall-nut graft grants 4000 health and blocks ladders")
	hp = walnut.hp_component.curr_hp
	walnut.be_zombie_eat(100, bite_target)
	check(walnut.hp_component.curr_hp == hp - 60 and bite_target.is_hypno, "Pumpkin and Hypno-shroom apply on the same bite")

	var cells: Array = Global.main_game.plant_cell_manager.all_plant_cells
	var grave: PlantCell = cells[0][4]
	if not is_instance_valid(grave.tombstone):
		grave.create_tombstone()
	var sunflower: ResourcePlantCondition = Global.character_registry.get_plant_info(2, INFO.PlantConditionResource)
	check(sunflower.judge_is_can_plant(grave, 2), "Grave graft passes real placement predicate")
	var standing := plant_at(2, 0, 4)
	check(is_instance_valid(standing) and (not is_instance_valid(grave.tombstone) or grave.tombstone.is_queued_for_deletion()),
		"Grave graft clears the tombstone on placement")
	var pool: PlantCell = cells[2][1]
	var puff: ResourcePlantCondition = Global.character_registry.get_plant_info(9, INFO.PlantConditionResource)
	check(puff.judge_is_can_plant(pool, 9), "Lily graft passes a pool placement predicate")
	var aquatic := plant_at(9, 2, 1)
	check(is_instance_valid(aquatic) and pool.plant_in_cell[PLACE.Down] is Plant017LilyPad, "Pool placement installs a real Lily Pad")
	check(aquatic.is_sleeping and aquatic.wake_from_click() and not aquatic.is_sleeping and aquatic.click_wake_timer.wait_time == 15.0,
		"Sleeping daytime mushroom wakes for 15 seconds")
	aquatic.return_to_daylight_sleep()
	check(aquatic.is_sleeping, "Daytime mushroom returns to sleep")

	configure(6, [10, 15, 39])
	var cold_host := plant_at(6, 0, 1)
	await tree.process_frame
	await tree.process_frame
	var cold := cold_host.graft_combat
	var native_speed: float = cold_host.behavior_speed()
	var old_cold_hp := cold_host.hp_component.max_hp
	check(cold.grafts[0].period == 45.0, "Sun-shroom graft grows at 45 seconds")
	check(cold.trigger_periodic(cold.grafts[0]) and is_equal_approx(cold_host.behavior_speed(), native_speed + 0.3),
		"Sun-shroom graft grows in place and adds speed")
	check(cold_host.hp_component.max_hp == roundi(old_cold_hp * 1.5), "Sun-shroom graft growth grants fifty percent health")
	check(cold.trigger_periodic(cold.grafts[1])
		and target.influence_speed_factors.get(Character000Base.E_Influence_Speed_Factor.IceFreezeSpeed, 1.0) == 0.0,
		"Ice-shroom graft applies the native battlefield freeze")
	check(cold.grafts[2].period >= 15.0 and cold.grafts[2].period <= 20.0, "Marigold graft waits 15 to 20 seconds")
	var marigold := plant_at(39, 4, 3) as Plant039MariGold
	var sun_shroom := plant_at(10, 5, 3) as Plant010SunShroom
	var data := RoguelikeRun.run_data
	var base_speed := sun_shroom.behavior_speed()
	var base_growth := sun_shroom.growth_time()
	data.plant_levels[10] = 3
	sun_shroom.update_expedition_level(3)
	check(is_equal_approx(sun_shroom.behavior_speed(), base_speed + 0.40)
		and is_equal_approx(sun_shroom.growth_time(), base_growth)
		and is_equal_approx(sun_shroom.grow_timer.wait_time, base_growth),
		"Sun-shroom levels speed up production while removing the level bonus from growth")
	data.plant_levels.erase(10)
	sun_shroom.character_death_disappear()
	RoguelikeRun.reward_waiting = true
	marigold._on_silver_coin_timer_timeout()
	check(marigold.silver_produced == 0 and not cold.trigger_periodic(cold.grafts[2]) and cold.silver_produced == 0,
		"Native and grafted Marigolds stop producing immediately at victory")
	RoguelikeRun.reward_waiting = false
	marigold.character_death_disappear()
	cold.silver_produced = 99
	cold.trigger_periodic(cold.grafts[2])
	check(cold.silver_produced == 100 and cold.grafts[2].period == 0.0, "Marigold caps silver at 100")
	var bullet_count := bullets.get_child_count()
	cold.fire(1)
	check(bullets.get_child_count() == bullet_count + 1 and bullets.get_child(-1).bullet_type == 2,
		"An independent graft shot uses its Snow Pea host's projectile type")
	configure(19, [14])
	var spore_host := plant_at(19, 1, 1)
	await tree.process_frame
	bullet_count = bullets.get_child_count()
	RoguelikeRun.rng = seeded_roll(0.50, false)
	spore_host.graft_combat.native_projectile(1, parameters(spore_host, target), true)
	check(bullets.get_child_count() == bullet_count + 1, "Scaredy-shroom graft adds no spore on a failed roll")
	bullet_count = bullets.get_child_count()
	RoguelikeRun.rng = seeded_roll(0.50, true)
	spore_host.graft_combat.native_projectile(1, parameters(spore_host, target), false)
	RoguelikeRun.rng = original_rng
	check(bullets.get_child_count() == bullet_count + 1, "Successful Scaredy-shroom roll queues the spore")
	await tree.create_timer(0.32, false).timeout
	check(bullets.get_children().any(func(projectile):
		return projectile is Bullet000NormBase and projectile.bullet_type == BulletRegistry.BulletType.Bullet003Puff and projectile.lane == spore_host.lane),
		"Scaredy-shroom graft releases a real Puff-shroom spore on a successful per-projectile roll")
	await check_cabbage_graft()
	configure(5, [21])
	var chili_target := spawn_zombie(1, 5)
	plant_at(5, 5, 1)
	await tree.process_frame
	await tree.process_frame
	check(chili_target.hp_component.curr_hp == 4100, "Jalapeno graft deals 900 damage in its lane")
	await check_rare_grafts()

	RoguelikeRun.run_data.level_index = 16
	RoguelikeRun.begin_level()
	if await enter_battle():
		configure(1, [34])
		var roof: PlantCell = Global.main_game.plant_cell_manager.all_plant_cells[0][0]
		var peashooter: ResourcePlantCondition = Global.character_registry.get_plant_info(1, INFO.PlantConditionResource)
		check(peashooter.judge_is_can_plant(roof, 1), "Flower Pot graft passes rooftop placement predicate")
		pea = plant_at(1, 0, 0)
		check(is_instance_valid(pea) and roof.plant_in_cell[PLACE.Down].plant_type == 34,
			"Rooftop placement installs a real Flower Pot")
		for attempt in 4:
			await tree.process_frame
		await check_victory_dance(pea)
	print("EXPEDITION GRAFT LAB: %d checks, %d failures" % [checks, failures])
	tree.quit(0 if failures == 0 else 1)


func check_revised_relics() -> void:
	var run := RoguelikeRun
	var data := run.run_data
	var backup: Dictionary = data.relics.duplicate()
	var previous: Array[int] = data.graft_inventory.duplicate()
	var previous_sun: int = Global.main_game.card_manager.card_slot_battle.sun_value
	var shop := Global.main_game.card_manager.card_slot_battle
	var received: Array[Dictionary] = run.apply_relic("graft_two_distinct")
	check(received.size() == 2 and received[0].id != received[1].id, "Distinct graft reward grants two different donors")
	received = run.apply_relic("graft_two_same")
	check(received.size() == 2 and received[0].id == received[1].id, "Duplicate graft reward grants two matching donors")
	run.apply_relic("graft_capacity")
	run.apply_relic("graft_speed")
	run.apply_relic("graft_three_speed")
	run.apply_relic("graft_three_level")
	check(run.graft_capacity() == 4 and is_equal_approx(run.graft_relic_speed(3), 0.4)
		and run.graft_relic_level(3, 3) == 4, "Graft modifiers extend capacity and stack threshold bonuses")
	run.apply_relic("graft_health_loss")
	var health: int = data.health
	var count_before := data.graft_inventory.size()
	run.change_health(-4)
	run.change_health(-6)
	check(data.graft_inventory.size() == count_before + 1, "Two losses adding to 10 health grant one graft")
	data.health = health
	run.apply_relic("graft_purchase")
	run.fleeting_modifiers.show_purchase(Global.main_game, run.FleetingModifiers.PurchaseButton.Kind.GRAFT)
	shop.sun_value = 1000
	run.fleeting_modifiers.graft_button.pressed.emit()
	check(shop.sun_value == 0 and data.graft_inventory.size() == count_before + 2, "The actual graft button spends 1000 sun and adds a donor")
	check(run.ModifierBoxes.category_ids("shooter").has("shooter_as_pult")
		and run.ModifierBoxes.category_ids("fleeting").has("fleeting_potion_drop"),
		"Relics without heading markup still appear in their intended boxes")
	check(run.ModifierBoxes.category_ids("graft").size() == 11, "The graft box contains all eleven new modifiers")
	check(is_equal_approx(run.Rules.silver_attack_multiplier(1000), 1.5), "Silver attack keeps scaling beyond the old cap")
	var game := Global.main_game
	var before_cards := game.card_manager.curr_temp_cards.size()
	run.apply_relic("fleeting_potion_drop")
	run.potion_belt.contents().append("sun")
	run.potion_belt.use(run.potion_belt.contents().size() - 1)
	await get_tree().create_timer(run.FLEETING_DROP_DELAY + 0.1).timeout
	check(game.card_manager.curr_temp_cards.size() == before_cards + 10, "Using a potion creates all ten fleeting cards")
	run.apply_relic("fleeting_opening_walls")
	run.fleeting_modifiers.opening_processed = false
	run.fleeting_modifiers.start_level(game)
	await get_tree().create_timer(run.FLEETING_DROP_DELAY + 0.1).timeout
	var walls := game.card_manager.curr_temp_cards.filter(func(card: Card):
		return card.is_fleeting and card.card_plant_type == 4)
	check(walls.size() >= 3, "The opening relic drops three fleeting Wall-nuts")
	for card in game.card_manager.curr_temp_cards.duplicate():
		if card.is_fleeting:
			card.queue_free()
	data.relics = backup
	data.graft_inventory.assign(previous)
	data.graft_health_remainder = 0
	run.fleeting_modifiers.graft_button.queue_free()
	shop.sun_value = previous_sun


func check_minor_relic_conditions() -> void:
	var run := RoguelikeRun
	var data := run.run_data
	var original_relics := data.relics.duplicate()
	var battle := Global.main_game.card_manager.card_slot_battle
	var previous_sun: int = battle.sun_value
	var previous_silver: int = data.silver
	var previous_spending: int = data.silver_spent
	data.relics["nut_pay_heal"] = 1
	data.relics["silver_spending"] = 1
	data.silver_spent = 175
	battle.sun_value = 25
	var wall := plant_at(4, 0, 0)
	wall.hp_component.curr_hp = roundi(wall.hp_component.max_hp * 0.5)
	run.CombatModifiers.on_plant_hit(wall)
	check(battle.sun_value == 0 and data.silver == previous_silver + 1 and data.silver_spent == 0,
		"Paid nut healing counts toward the 200-sun silver threshold")
	wall.character_death_disappear()

	data.relics["silver_corn_kill"] = 1
	var zombie := spawn_zombie(1, 0)
	var first_counts := get_tree().get_nodes_in_group("expedition_coin")
	var butter_sprite := Sprite2D.new()
	Global.main_game.bullets.add_child(butter_sprite)
	run.single_use_modifiers.land_butter(butter_sprite, weakref(zombie), 0)
	var coins := get_tree().get_nodes_in_group("expedition_coin").filter(func(coin): return coin not in first_counts)
	check(coins.size() >= 1 and coins.size() <= 3, "Butter thrown by Blover also drops one to three silver coins")
	for coin in coins:
		coin.queue_free()
	zombie.character_death_disappear()
	data.relics = original_relics
	data.silver = previous_silver
	data.silver_spent = previous_spending
	battle.sun_value = previous_sun
	await get_tree().process_frame


func check_starfruit_attack_relic() -> void:
	var run := RoguelikeRun
	check(run.ModifierBoxes.category_ids("shooter").has("shooter_star_cycle"), "The Starfruit attack relic belongs in the shooter box")
	run.apply_relic("shooter_star_cycle")
	var first := plant_at(30, 0, 1) as Plant030StarFruit
	var second := plant_at(30, 1, 1) as Plant030StarFruit
	var bullets := Global.main_game.bullets
	var original_bullets := bullets.get_children()
	for index in 8:
		var before := bullets.get_child_count()
		first.attack_component._shoot_bullet()
		var expected := first.attack_component.markers_2d_bullet.size()
		if index % 4 == 3:
			expected += 30
		check(bullets.get_child_count() - before == expected, "Starfruit attack %d emits the expected number of stars" % (index + 1))
	var before := bullets.get_child_count()
	second.attack_component._shoot_bullet()
	check(bullets.get_child_count() - before == second.attack_component.markers_2d_bullet.size(),
		"Each Starfruit has its own attack counter")
	for bullet in bullets.get_children():
		if bullet not in original_bullets:
			bullet.queue_free()
	first.character_death_disappear()
	second.character_death_disappear()
	run.run_data.relics.erase("shooter_star_cycle")
	await get_tree().process_frame


func check_screen_door_reflection() -> void:
	var wall := plant_at(4, 0, 2)
	var door := spawn_zombie(CharacterRegistry.ZombieType.Z007ScreenDoor, 0)
	var wall_hitbox := wall.hurt_box_component.hurt_box_real.get_child(0) as CollisionShape2D
	door.global_position.x = wall.global_position.x + 150.0
	var door_hitbox := door.hurt_box_component.hurt_box_real.get_child(0) as CollisionShape2D
	var bullets := Global.main_game.bullets
	var scene: PackedScene = Global.bullet_registry.get_bullet_scenes(BulletRegistry.BulletType.Bullet001Pea)
	var pea := scene.instantiate() as BulletLinear000Base
	pea.init_bullet({
		ATTR.BulletLane: 0,
		ATTR.Position: bullets.to_local(Vector2(door_hitbox.global_position.x - 62.0, wall_hitbox.global_position.y)),
		ATTR.Direction: Vector2.RIGHT,
		ATTR.PlantPower: 2.0,
	})
	bullets.add_child(pea)
	var original_armor: int = door.hp_component.curr_hp_armor2
	var original_health: int = wall.hp_component.curr_hp
	for frame in 15:
		await get_tree().physics_frame
		if pea.bullet_camp == CharacterRegistry.CharacterType.Zombie:
			break
	check(pea.bullet_camp == CharacterRegistry.CharacterType.Zombie and pea.direction == Vector2.LEFT,
		"A front-on pea physically collides with the door and reverses")
	check(door.hp_component.curr_hp_armor2 == original_armor - 40, "A reflected pea also damages the door")
	for frame in 50:
		await get_tree().physics_frame
		if wall.hp_component.curr_hp < original_health:
			break
	check(wall.hp_component.curr_hp == original_health - 40, "The reflected pea collides with a plant for its original scaled damage")

	door.hp_component.curr_hp_armor2 = 0
	var unblocked := scene.instantiate() as BulletLinear000Base
	unblocked.init_bullet({ATTR.BulletLane: 0})
	bullets.add_child(unblocked)
	var zombie_health: int = door.hp_component.curr_hp
	unblocked.attack_once(door)
	check(door.hp_component.curr_hp == zombie_health - 20, "A Screen Door zombie without its door takes normal pea damage")
	wall.character_death_disappear()
	door.character_death_disappear()
	await get_tree().process_frame


func check_cabbage_purchase_relic() -> void:
	var run := RoguelikeRun
	check(run.ModifierBoxes.category_ids("pult").has("pult_cabbage_purchase"),
		"The cabbage purchase relic belongs in the pult box")
	var game := Global.main_game
	var battle := game.card_manager.card_slot_battle
	var original_sun: int = battle.sun_value
	run.add_experiment_relic("pult_cabbage_purchase")
	var button := run.fleeting_modifiers.cabbage_button
	var cabbage := plant_at(33, 0, 2)
	var target := spawn_zombie(1, 0)
	var attack := cabbage.get_node("AttackComponent") as AttackComponentBulletPultBase
	attack.last_target_enemy = target
	var original_bullets := game.bullets.get_children()
	battle.sun_value = 2499
	button.pressed.emit()
	check(battle.sun_value == 1499 and button.price == 1500, "The first purchase costs 1000 and the next costs 1500")
	button.pressed.emit()
	check(battle.sun_value == 1499 and run.cabbage_bonus_throws == 1, "Insufficient sun does not change the price or bonus")
	battle.sun_value = 3750
	button.pressed.emit()
	check(battle.sun_value == 2250 and button.price == 2250, "The second purchase costs 1500 and the next costs 2250")
	var before := game.bullets.get_child_count()
	attack._shoot_bullet()
	check(game.bullets.get_child_count() - before == 3, "Two purchases make an already planted Cabbage-pult throw three cabbages")
	button.pressed.emit()
	check(battle.sun_value == 0 and run.cabbage_bonus_throws == 3 and button.price == 3375, "The third purchase increases the cumulative bonus and price")
	for bullet in game.bullets.get_children():
		if bullet not in original_bullets:
			bullet.queue_free()
	cabbage.character_death_disappear()
	target.character_death_disappear()
	button.queue_free()
	run.run_data.relics.erase("pult_cabbage_purchase")
	battle.sun_value = original_sun
	await get_tree().process_frame


func check_cactus_piercing_relic() -> void:
	var run := RoguelikeRun
	var type := CharacterRegistry.PlantType.P027Cactus
	var base_price: int = Global.character_registry.get_plant_info(type, INFO.SunCost)
	var before := run.plant_price(base_price, base_price, -1, type)
	check(run.ModifierBoxes.category_ids("shooter").has("shooter_cactus_pierce"), "Cactus piercing belongs in the shooter box")
	run.add_experiment_relic("shooter_cactus_pierce")
	check(run.plant_price(base_price, base_price, -1, type) == before + 50, "Cactus costs 50 more sun with piercing")

	var cactus := plant_at(type, 0, 2) as Plant027Cactus
	var first := spawn_zombie(1, 0)
	var second := spawn_zombie(1, 0)
	var first_health: int = first.hp_component.curr_hp
	var second_health: int = second.hp_component.curr_hp
	cactus.attack_component._shoot_bullet()
	var projectile := Global.main_game.bullets.get_child(-1) as BulletLinear007Cactus
	projectile._on_area_2d_attack_area_entered(first.hurt_box_component.hurt_box_real)
	projectile._on_area_2d_attack_area_entered(second.hurt_box_component.hurt_box_real)
	projectile._on_area_2d_attack_area_entered(first.hurt_box_component.hurt_box_real)
	check(projectile.bullet_mode == BulletRegistry.AttackMode.Penetration and not projectile.is_queued_for_deletion()
		and first.hp_component.curr_hp == first_health - projectile.attack_value
		and second.hp_component.curr_hp == second_health - projectile.attack_value,
		"One cactus spike pierces two zombies and only hits each once")
	projectile.queue_free()
	cactus.character_death_disappear()
	first.character_death_disappear()
	second.character_death_disappear()
	run.run_data.relics.erase("shooter_cactus_pierce")
	await get_tree().process_frame

	configure(type, [8, 19])
	cactus = plant_at(type, 1, 2) as Plant027Cactus
	await get_tree().process_frame
	await get_tree().process_frame
	var attack := cactus.attack_component
	attack.animation_tree.active = false
	var spikes: Array[BulletLinear007Cactus] = []
	var watch := func(node: Node):
		if node is BulletLinear007Cactus:
			spikes.append(node)
	var bullets: Node2D = Global.main_game.bullets
	bullets.child_entered_tree.connect(watch)
	for raised in [false, true]:
		attack.on_cactus_update_is_rise(raised)
		attack.update_bullet_can_attack_zombie_status(raised)
		cactus.graft_combat._process(7.0)
		attack._on_bullet_attack_cd_timer_timeout()
		attack._shoot_bullet()
		await get_tree().create_timer(0.34, false).timeout
		var lanes := spikes.map(func(spike: BulletLinear007Cactus): return spike.lane)
		check(lanes.count(0) == 1 and lanes.count(1) == 3 and lanes.count(2) == 1
			and spikes.all(func(spike): return spike.can_attack_zombie_status == attack.can_attack_zombie_status),
			"Cactus triggers both grafts on each eligible volley and its spikes keep the ground or air target mask")
		for spike in spikes:
			spike.queue_free()
		spikes.clear()
	bullets.child_entered_tree.disconnect(watch)
	cactus.character_death_disappear()
	run.lab_graft_slots.erase(type)
	await get_tree().process_frame


func check_cattail_retargeting() -> void:
	var battle: MainGameManager = Global.main_game
	var tree := get_tree()
	var original := spawn_zombie(CharacterRegistry.ZombieType.Z001Norm, 0)
	var closest := spawn_zombie(CharacterRegistry.ZombieType.Z001Norm, 1)
	var farther := spawn_zombie(CharacterRegistry.ZombieType.Z001Norm, 4)
	original.global_position.x = 510.0
	closest.global_position.x = 520.0
	farther.global_position.x = 650.0
	var params: Dictionary[Bullet000NormBase.E_InitParasAttr, Variant] = {
		ATTR.Position: battle.bullets.to_local(original.global_position + Vector2(-100, -50)),
		ATTR.Direction: Vector2.RIGHT,
		ATTR.BulletLane: original.lane,
	}
	var shot := ExpeditionGraftCombat.spawn_bullet(BulletRegistry.BulletType.Bullet001Pea, params)
	ExpeditionGraftCombat.enable_tracking(shot, original)
	var flight := shot.get_node("GraftTrackingFlight") as ExpeditionGraftCombat.TrackingFlight
	flight.set_physics_process(false)
	flight._physics_process(1.0 / 60.0)
	original.character_death_disappear()
	await tree.process_frame
	await tree.process_frame
	check(not is_instance_valid(original), "Cattail's original target was freed before the next flight tick")
	var before := shot.global_position
	var expected_direction := before.direction_to(closest.hurt_box_component.hurt_box_real.get_node("CollisionShape2D").global_position)
	flight._physics_process(1.0 / 60.0)
	check(not shot.is_queued_for_deletion() and shot.global_position.distance_to(before) > 0.0
		and shot.direction.dot(expected_direction) > 0.999,
		"Cattail shot immediately turns toward the closest eligible zombie after its original target is freed")
	closest.character_death_disappear()
	farther.character_death_disappear()
	flight._physics_process(1.0 / 60.0)
	check(shot.is_queued_for_deletion(), "Cattail shot clears immediately when no eligible targets remain")
	await tree.process_frame


func check_elemental_gargantuars() -> void:
	var game: MainGameManager = Global.main_game
	var manager := game.zombie_manager
	var ice := spawn_zombie(CharacterRegistry.ZombieType.Z029IceGargantuar, 0) as ZombieElementalGargantuar
	var fire := spawn_zombie(CharacterRegistry.ZombieType.Z030FireGargantuar, 1) as ZombieElementalGargantuar
	check(is_instance_valid(ice) and is_instance_valid(fire), "Both elemental giants can enter the lab")
	if ice == null or fire == null:
		return
	var ice_walk = ice.get_node("Body/ElementalPortrait/ElementalWalk")
	var fire_walk = fire.get_node("Body/ElementalPortrait/ElementalWalk")
	var normal := spawn_zombie(CharacterRegistry.ZombieType.Z024Gargantuar, 4) as Zombie024Gargantuar
	var speed_factor := Character000Base.E_Influence_Speed_Factor.InitRandomSpeed
	await get_tree().process_frame
	for giant: Zombie024Gargantuar in [normal, ice, fire]:
		giant.update_speed_factor(1.0, speed_factor)
	var normal_start := normal.global_position.x
	var fire_start := fire.global_position.x
	var initial_x := ice.global_position.x
	await get_tree().create_timer(0.35, false).timeout
	var ice_back: PackedVector2Array = ice_walk.back_leg.polygon
	var ice_front: PackedVector2Array = ice_walk.front_leg.polygon
	var fire_back: PackedVector2Array = fire_walk.back_leg.polygon
	var fire_front: PackedVector2Array = fire_walk.front_leg.polygon
	await get_tree().create_timer(0.7, false).timeout
	check(ice.global_position.x < initial_x and ice_walk.previous_frame > 0.0 and fire_walk.previous_frame > 0.0
		and ice_walk.playback.get_current_node() == &"Zombie_gargantuar_walk"
		and fire_walk.playback.get_current_node() == &"Zombie_gargantuar_walk",
		"Elemental portraits follow Gargantuar's live walk animation as the giants advance")
	check(ice_walk.back_leg.polygon != ice_back and ice_walk.front_leg.polygon != ice_front
		and fire_walk.back_leg.polygon != fire_back and fire_walk.front_leg.polygon != fire_front,
		"Both artwork variants animate each boot independently during a stride")
	check(absf((normal_start - normal.global_position.x) - (initial_x - ice.global_position.x)) < 2.0
		and absf((normal_start - normal.global_position.x) - (fire_start - fire.global_position.x)) < 2.0,
		"All three giant types travel the same distance at the same speed roll")
	normal.character_death_disappear()
	for giant: ZombieElementalGargantuar in [ice, fire]:
		var previous_x := giant.global_position.x
		giant.global_position.x = 700.0
		var hp_loss: int = giant.hp_component.curr_hp - 1300
		giant.be_bomb(hp_loss, false)
		check(giant.hp_component.curr_hp == 1300 and not giant.is_throw and not giant.is_throw_once,
			"Elemental giant can cross the Imp throw threshold without throwing")
		giant.global_position.x = previous_x
	var factors := ice.influence_speed_factors.duplicate()
	ice.be_ice_decelerate(3.0)
	ice.be_ice_freeze(3.0, 5.0)
	ice.be_butter()
	ice.update_speed_factor(0.8, Character000Base.E_Influence_Speed_Factor.ExpeditionZombie)
	check(ice.influence_speed_factors == factors, "Ice giant ignores frost, butter and generic slow effects")
	var hp := fire.hp_component.curr_hp
	fire.be_bomb(500, true)
	check(fire.hp_component.curr_hp == hp and fire.immune_to_ash_source(3), "Fire giant ignores ash damage")
	fire.be_bomb(200, false)
	check(fire.hp_component.curr_hp == hp - 200, "A non-ash mine can damage the fire giant")
	var target: PlantCell = game.plant_cell_manager.all_plant_cells[0][4]
	var victim := target.create_plant(CharacterRegistry.PlantType.P004WallNut)
	ice.global_position.x = target.get_global_rect().get_center().x + 10.0
	ice.be_attack_to_death(false)
	fire.be_attack_to_death(false)
	check(manager.elemental_balls.size() == 2, "Elemental giants drop one ball each on death")
	if manager.elemental_balls.size() != 2:
		return
	var iceball: ElementalBall = manager.elemental_balls[0]
	var fireball: ElementalBall = manager.elemental_balls[1]
	check(iceball.ball.texture == ElementalBall.ICE and iceball.ball.get_child_count() == 5
		and fireball.ball.texture == ElementalBall.FIRE and fireball.ball.get_child_count() == 2,
		"Elemental drops use the boss boulder textures and visual layers")
	iceball.warning = 0.0
	iceball._physics_process(0.01)
	check(is_instance_valid(victim) and victim.is_death, "Iceball crushes the plant in its path")
	manager.jalapeno_bomb_item_lane(1)
	check(manager.elemental_balls.size() == 2, "Off-lane Jalapeno does not melt ice")
	manager.jalapeno_bomb_item_lane(0)
	check(manager.elemental_balls.size() == 1 and manager.elemental_balls[0].fire, "Same-lane Jalapeno melts only the iceball")
	manager.ice_all_zombie(0.1, 0.1)
	check(manager.elemental_balls.is_empty(), "Ice-shroom extinguishes the fireball")
	await get_tree().process_frame


func check_expanded_potion_belt() -> void:
	var run := RoguelikeRun
	var belt := run.potion_belt
	var held := belt.contents()
	var previous := held.duplicate()
	held.resize(14)
	held.fill("sun")
	check(await belt.grant("ice") and held.size() == 15 and held.back() == "ice",
		"Fifteenth potion is stored directly")
	await get_tree().process_frame
	check(belt.buttons.size() == 15 and belt.slot_rows.size() == 3
		and belt.buttons[0].get_index() == 4 and belt.buttons[14].visible
		and get_viewport().get_visible_rect().encloses(belt.buttons[14].get_global_rect()),
		"Fifteen potion buttons fit under the menu in rows filled right to left")
	belt.grant("guard")
	var replace_first := run.panel.find_child("ReplacePotionSlot1", true, false) as Button
	check(is_instance_valid(replace_first) and run.panel.find_child("ReplacePotionSlot15", true, false) != null,
		"Full potion belt offers all fifteen slots for replacement")
	if is_instance_valid(replace_first):
		replace_first.pressed.emit()
	else:
		run.panel.submitted.emit(-1)
	check(held.size() == 15 and held.back() == "guard", "Replacing a potion keeps the fifteen-slot limit")
	held.assign(previous)
	belt.refresh_belt()


func check_fleeting_cards() -> void:
	var tree := get_tree()
	var run := RoguelikeRun
	var game: MainGameManager = Global.main_game
	var previous_character := run.run_data.character_id
	run.run_data.character_id = run.Characters.ROBOT
	run.fleeting_modifiers.opening_processed = false
	run.fleeting_modifiers.start_level(game)
	await tree.create_timer(run.FLEETING_DROP_DELAY + 0.1).timeout
	var carried: Array[Card] = []
	for card: Card in game.card_manager.curr_temp_cards:
		if card.is_fleeting and card.card_plant_type == 24:
			carried.append(card)
	check(carried.size() == 2, "Robot drops two fleeting Tall-nuts at the first layer")
	var rows := game.plant_cell_manager.all_plant_cells
	var grass: PlantCell = rows[0][0]
	carried.append(game.card_manager.spawn_fleeting_card(9, grass, Vector2.ZERO, true))
	carried.append(game.card_manager.spawn_fleeting_card(1, grass))
	run.apply_relic("fleeting_copy")
	var expected := [24, 24, 9, 1]
	var slot := game.card_manager.card_slot_battle
	var previous_sun: int = slot.sun_value
	slot.sun_value = 0
	for index in carried.size():
		var cell: PlantCell = rows[0][index % 2] if index < 2 else rows[1][index % 2]
		var card := carried[index]
		card.button.pressed.emit()
		game.hand_manager._on_cell_mouse_enter(cell)
		check(game.hand_manager.hm_character.is_shadow_in_cell, "A dropped card shows placement preview on grass")
		game.hand_manager._on_click_cell(cell)
		var planted: Plant000Base = cell.plant_in_cell[PLACE.Norm]
		check(is_instance_valid(planted) and planted.plant_type == expected[index] and planted.is_from_fleeting_card
			and card.is_queued_for_deletion(), "Placing consumes a dropped card and plants the matching plant")
		if is_instance_valid(planted):
			planted.character_death_disappear()
		game.hand_manager._on_cell_mouse_exit(cell)
		await tree.process_frame
	check(slot.sun_value == 0, "All dropped cards plant without charging sun")
	await tree.create_timer(run.FLEETING_DROP_DELAY + 0.1).timeout
	var copies := game.card_manager.curr_temp_cards
	check(run.run_data.fleeting_copies_used == 3 and copies.size() == 3
		and copies[0].card_plant_type == 24 and copies[1].card_plant_type == 24
		and copies[2].card_plant_type == 9 and copies[2].potion_awake
		and copies.all(func(card: Card): return card.is_fleeting), "Only the first three plantings drop matching fleeting copies")
	for copy: Card in copies.duplicate():
		game.card_manager.card_use_end(copy)
	run.run_data.relics.erase("fleeting_copy")
	slot.sun_value = previous_sun
	run.run_data.character_id = previous_character


func check_victory_dance(pea: Plant000Base) -> void:
	var tree := get_tree()
	var game: MainGameManager = Global.main_game
	plant_at(34, 1, 0)
	var wall := plant_at(4, 1, 0)
	var resting := pea.body.resting_scale()
	var rooted_at := pea.position
	var body_at := pea.body.position
	RoguelikeRun.experiment_mode = false
	game.create_trophy(wall.global_position)
	await tree.create_timer(0.16, true, false, true).timeout
	check(RoguelikeRun.reward_waiting and game.get_node_or_null("LevelRewardDrop") != null,
		"Expedition victory leaves the reward drop available on the field")
	check(pea.body.victory_pose.y > 1.15 and pea.body.victory_pose.is_equal_approx(wall.body.victory_pose),
		"Both live plants stretch in sync at victory")
	check(pea.position.is_equal_approx(rooted_at) and pea.body.position.is_equal_approx(body_at)
		and pea.body.resting_scale().is_equal_approx(resting), "Dance leaves the planting position and resting scale intact")
	TreePauseManager.start_tree_pause(TreePauseManager.E_PauseFactor.Reward)
	await tree.create_timer(0.22, true, false, true).timeout
	check(pea.body.victory_pose.y < 0.85, "Dance reaches its squash pose while the reward pauses gameplay")
	TreePauseManager.end_tree_pause(TreePauseManager.E_PauseFactor.Reward)

	var run := RoguelikeRun
	var original_kind: String = run.level_route_kind
	for kind in ["elite", "boss"]:
		run.level_route_kind = kind
		var rows := run.victory_reward_entries(false, {"cards": [], "boxes": []}, Vector2.ZERO)
		var titles := rows.map(func(row: Dictionary): return row.title)
		check(titles.has("强化一株植物") and titles.has("为你的植物获得一条词条"),
			"%s lists plant upgrading and a modifier" % kind)
		if kind == "boss":
			check(titles.has("出战卡槽 +1") and titles.has("将一株植物转换成嫁接苗"),
				"Boss lists its slot and graft conversion rewards")
	run.level_route_kind = "battle"
	run.run_data.route_bounty_choice = "mower"
	var drop := game.get_node("LevelRewardDrop")
	await tree.create_timer(1.0, true, false, true).timeout
	drop.pickup.pressed.emit()
	await tree.create_timer(0.32, true, false, true).timeout
	var list := tree.current_scene.get_node_or_null("ExpeditionRewardList")
	check(list != null, "Opening the actual victory gift shows a reward list first")
	if list != null:
		if "--reward-preview" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("pvz-reward-list-preview.png"))
		var graft_reward := run.Bounties.offers_graft(run.run_data.run_seed, run.run_data.level_index, run.run_data.route_lane)
		var reward_title := "额外一株嫁接苗" if graft_reward else "额外一株植物"
		check(list.rewards.size() == 4 and list.rewards[3].accessibility_name == reward_title,
			"A normal win shows the bounty reward fixed for this node")
		var before: int = run.run_data.silver
		list.rewards[0].pressed.emit()
		var amount: int = run.run_data.silver - before
		check(amount >= 1 and amount <= 10, "Claiming the normal battle silver gives one to ten")
		list.rewards[0].pressed.emit()
		check(run.run_data.silver == before + amount and list.continue_button.disabled,
			"Silver cannot be collected twice and other rewards remain pending")
	run.level_route_kind = original_kind
	RoguelikeRun.experiment_mode = true


func check_speed_inheritance() -> void:
	var tree := get_tree()
	var speed_factor := Character000Base.E_Influence_Speed_Factor.ExpeditionGraft
	var source := plant_at(1, 0, 0)
	var cell := source.plant_cell
	source.update_speed_factor(1.6, speed_factor)
	var old_speed := source.behavior_speed()
	RoguelikeRun.CombatModifiers.evolve(source, 8)
	await tree.process_frame
	await tree.process_frame
	var evolved: Plant000Base = cell.plant_in_cell[PLACE.Norm]
	check(evolved.plant_type == 8 and is_equal_approx(evolved.behavior_speed(), old_speed), "Growth preserves former plant speed")

	configure(2, [4])
	var faster := plant_at(2, 4, 0)
	faster.update_speed_factor(1.75, speed_factor)
	var fast_speed := faster.behavior_speed()
	var twins := plant_at(42, 4, 0)
	await tree.process_frame
	await tree.process_frame
	check(twins.plant_type == 42 and is_equal_approx(twins.behavior_speed(), fast_speed)
		and twins.graft_count(4) == 0 and RoguelikeRun.grafts_for(2) == [4],
		"Manual purple card upgrade keeps the faster speed while the graft stays on the white card")
	RoguelikeRun.run_data.plant_levels[42] = 3
	var slower := plant_at(2, 5, 0)
	slower.update_speed_factor(0.8, speed_factor)
	var fast_purple := plant_at(42, 5, 0)
	await tree.process_frame
	await tree.process_frame
	check(is_equal_approx(fast_purple.behavior_speed(), 1.4), "Purple card retains its own speed when faster")
	fast_purple.update_speed_factor(1.30, Character000Base.E_Influence_Speed_Factor.ExpeditionPotion)
	check(is_equal_approx(fast_purple.behavior_speed(), 1.7), "Later speed effects still work")
	configure(2, [5, 4])
	var sunflower := plant_at(2, 4, 1)
	await get_tree().process_frame
	sunflower.graft_combat.grafts[0].cooldown = 12.0
	sunflower.update_speed_factor(1.2, speed_factor)
	var sunflower_speed := sunflower.behavior_speed()
	var sunflower_cell := sunflower.plant_cell
	RoguelikeRun.SunPlantModifiers.evolve_sunflower(sunflower)
	await tree.process_frame
	await tree.process_frame
	var grown_twins: Plant000Base = sunflower_cell.plant_in_cell[PLACE.Norm]
	check(grown_twins.plant_type == 42 and is_equal_approx(grown_twins.behavior_speed(), sunflower_speed),
		"Sunflower evolution keeps its old speed even when the new species has a higher card level")
	check(grown_twins.graft_count(5) == 1 and grown_twins.graft_count(4) == 1
		and grown_twins.graft_combat.grafts[0].cooldown > 11.5
		and grown_twins.body.get_node(NodePath(VISUAL.GROUP_NAME)).get_child_count() == 2,
		"Growth carries both graft effects, active cooldown and full pendants")
	RoguelikeRun.lab_graft_slots.erase(2)

	var corn_left := plant_at(35, 5, 1)
	var corn_right := plant_at(35, 5, 2)
	corn_right.update_speed_factor(1.5, speed_factor)
	var corn_speed := corn_right.behavior_speed()
	var cannon := plant_at(48, 5, 1)
	await tree.process_frame
	await tree.process_frame
	check(is_instance_valid(cannon) and is_equal_approx(cannon.behavior_speed(), corn_speed),
		"Cob Cannon checks the speed of both Kernel-pults")
	check(not is_instance_valid(corn_left) or corn_left.is_death, "Upgrade consumes the original left Kernel-pult")
	RoguelikeRun.run_data.plant_levels.erase(42)
	evolved.character_death_disappear()
	twins.character_death_disappear()
	fast_purple.character_death_disappear()
	grown_twins.character_death_disappear()
	cannon.character_death_disappear()
	await tree.process_frame


func enter_battle() -> bool:
	for attempt in 1200:
		await get_tree().process_frame
		if RoguelikeRun.in_experiment() and is_instance_valid(Global.main_game) and Global.main_game.is_node_ready() \
				and Global.main_game.main_game_progress == MainGameManager.E_MainGameProgress.CHOOSE_CARD:
			await get_tree().create_timer(0.5).timeout
			Global.main_game.card_manager.card_slot_norm._on_texture_button_pressed()
			break
	for attempt in 1200:
		await get_tree().process_frame
		if RoguelikeRun.battle_actions_running():
			return true
	check(false, "Lab battle starts")
	return false


func check_graft_anchor_coverage() -> void:
	for id: int in RoguelikeRun.Rules.PLANTS:
		var scene: PackedScene = Global.character_registry.get_plant_info(id, INFO.PlantScenes)
		var plant := scene.instantiate() as Plant000Base
		plant.init_plant({Plant000Base.E_PInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsShow})
		plant.position = Vector2(-2000, -2000)
		add_child(plant)
		VISUAL.attach(plant, [1, 2, 3, 4, 5])
		var group := plant.body.get_node("ExpeditionGraftCharms")
		check(group.get_child_count() == 5 and charms_touch_host(group), "Five grafts touch visible plant pixels on %d" % id)
		var first: VISUAL.Pendant = group.get_child(0)
		if is_instance_valid(first.mount.anchor):
			first.mount.anchor.flip_h = not first.mount.anchor.flip_h
			check(charms_touch_host(group), "Flipped graft roots stay on the host on %d" % id)
		plant.free()

	var scene: PackedScene = Global.character_registry.get_plant_info(48, INFO.PlantScenes)
	var cannon := scene.instantiate() as Plant000Base
	cannon.init_plant({Plant000Base.E_PInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsShow})
	add_child(cannon)
	VISUAL.attach(cannon, [1, 45])
	var group := cannon.body.get_node("ExpeditionGraftCharms")
	var first: VISUAL.Pendant = group.get_child(0)
	var original := first.mount.anchor
	original.hide()
	check(charms_touch_host(group) and first.mount.anchor != original, "Grafts bind to a visible replacement when the cannon animation hides its anchor")
	cannon.free()


func charms_touch_host(group: Node2D) -> bool:
	for charm: VISUAL.Pendant in group.get_children():
		charm._update_pose()
		if not charm.visible or not charm.mount.anchor.is_pixel_opaque(charm.mount.anchor.to_local(charm.global_position)):
			return false
	return true


func seeded_roll(threshold: float, succeeds: bool) -> RandomNumberGenerator:
	var draw := RandomNumberGenerator.new()
	for value in 100:
		draw.seed = value
		if (draw.randf() < threshold) == succeeds:
			draw.seed = value
			break
	return draw


func check_cabbage_graft() -> void:
	const CABBAGE := BulletRegistry.BulletType.Bullet009Cabbage
	var run := RoguelikeRun
	var rng := run.rng
	configure(35, [33])
	var plant := plant_at(35, 0, 0)
	var enemy := spawn_zombie(1, 0)
	await get_tree().process_frame
	plant.attack_component.disable_component(ComponentNormBase.E_IsEnableFactor.Character)
	var bullets: Node2D = Global.main_game.bullets
	var launched: Array[Node] = []
	var watch := func(node: Node):
		if node is Bullet000NormBase and node.bullet_type == CABBAGE and node.lane == 0:
			launched.append(node)
	bullets.child_entered_tree.connect(watch)
	run.rng = seeded_roll(0.35, false)
	plant.graft_combat.native_projectile(10, parameters(plant, enemy), true)
	await get_tree().create_timer(0.33, false).timeout
	check(launched.is_empty(), "A failed cabbage graft roll produces no lob")
	run.rng = seeded_roll(0.35, true)
	var shot := plant.graft_combat.native_projectile(10, parameters(plant, enemy), true)
	run.rng = rng
	check(shot.bullet_type == BulletRegistry.BulletType.Bullet010Corn and launched.is_empty()
		and plant.graft_combat.cooldown_display == null, "Corn fires immediately, without a cooldown badge for the chance-based graft")
	await get_tree().create_timer(0.20, false).timeout
	check(launched.is_empty(), "Cabbage graft projectile has not been drawn at 0.20 game seconds")
	await get_tree().create_timer(0.13, false).timeout
	check(launched.size() == 1, "A successful cabbage graft roll draws one cabbage at 0.30 game seconds")
	bullets.child_entered_tree.disconnect(watch)


func check_rare_grafts() -> void:
	var run := RoguelikeRun
	var previous_role := run.run_data.character_id
	run.run_data.character_id = run.Characters.GARDENER
	var count := run.graft_stock().count(44)
	run.receive_opening_graft(44)
	check(run.graft_stock().count(44) == count + 2, "Gardener receives a copy of the same opening graft")
	check(run.graft_capacity() == 4, "Gardener gains a fourth graft slot")
	run.run_data.relics["graft_capacity"] = 1
	check(run.graft_capacity() == 5, "Gardener capacity stacks with the capacity modifier")
	configure(4, [47, 4, 24, 31, 25])
	configure(6, [46, 43, 42])
	configure(8, [41])
	configure(33, [44, 11, 30])
	configure(2, [1])
	configure(27, [48])
	configure(29, [6, 45])
	var guarded := plant_at(4, 4, 0)
	var shooter := plant_at(6, 4, 1)
	var rapid := plant_at(8, 4, 2)
	var tracked := plant_at(33, 0, 2)
	var sun_host := plant_at(2, 5, 0)
	var mini_host := plant_at(27, 5, 2)
	var chilled_host := plant_at(29, 1, 2)
	var enemy := spawn_zombie(3, 4)
	var neighbor := spawn_zombie(1, 3)
	var cannon_target := spawn_zombie(1, 5)
	neighbor.global_position.x = enemy.global_position.x
	await get_tree().process_frame
	await get_tree().process_frame
	check(guarded.graft_count(47) == 1 and guarded.get_node("Body/ExpeditionGraftCharms").get_child_count() == 5,
		"All five grafts are active and visible on the Gardener host")
	for index in 3:
		guarded.be_flattened_from_enemy(enemy)
	check(not guarded.is_death, "Spike Rock graft survives the first three crushes")
	guarded.be_flattened_from_enemy(enemy)
	check(guarded.is_death, "The fourth crush is no longer blocked")

	var bullets: Node2D = Global.main_game.bullets
	var suns: Node2D = Global.main_game.suns
	var shot := shooter.graft_combat.native_projectile(2, parameters(shooter, enemy), true)
	var armor_before: int = enemy.hp_component.curr_hp_armor1
	var health_before: int = enemy.hp_component.curr_hp
	var neighbor_before: int = neighbor.hp_component.curr_hp
	shot.attack_once(enemy)
	check(enemy.hp_component.curr_hp == health_before and enemy.hp_component.curr_hp_armor1 < armor_before - 20,
		"Gold Magnet increases damage to armor, without amplifying health damage")
	check(neighbor.hp_component.curr_hp == neighbor_before - 8, "Gloom graft deals 40 percent of one Gloom pulse in adjacent lanes")
	await get_tree().create_timer(0.32, false).timeout
	var sun_shot := bullets.get_children().find_custom(func(child):
		return child is Bullet000NormBase and child.graft_sun_drop == 5)
	var sun_bullet := bullets.get_child(sun_shot) as Bullet000NormBase if sun_shot >= 0 else null
	var suns_before := suns.get_child_count()
	if is_instance_valid(sun_bullet):
		sun_bullet.attack_once(cannon_target)
	check(is_instance_valid(sun_bullet) and sun_bullet.attack_value == 10 and suns.get_child_count() == suns_before + 1,
		"Twin Sunflower adds a 10-damage sun shot that drops 5 sun on hit")

	var original_rng := run.rng
	run.rng = seeded_roll(0.35, true)
	var pea_params := parameters(sun_host, cannon_target)
	var pea_native := sun_host.graft_combat.native_projectile(5, pea_params, true)
	check(pea_native.bullet_type == BulletRegistry.BulletType.Bullet005PuffLongTime, "The host retains its projectile type")
	await get_tree().create_timer(0.32, false).timeout
	check(bullets.get_children().any(func(child):
		return (child is Bullet000NormBase and child.bullet_type == BulletRegistry.BulletType.Bullet001Pea
			and child.lane == sun_host.lane and child.graft_sun_drop == 0)),
		"Peashooter graft adds an actual pea after the attack")
	var cold_roll := RandomNumberGenerator.new()
	for seed_value in 100:
		cold_roll.seed = seed_value
		if cold_roll.randf() < 0.35 and cold_roll.randf() < 0.35:
			cold_roll.seed = seed_value
			break
	run.rng = cold_roll
	chilled_host.graft_combat.native_projectile(1, parameters(chilled_host, enemy), true)
	await get_tree().create_timer(0.32, false).timeout
	var cold_types := bullets.get_children().filter(func(child):
		return child is Bullet000NormBase and child.lane == chilled_host.lane).map(func(child): return child.bullet_type)
	check(BulletRegistry.BulletType.Bullet002PeaSnow in cold_types and BulletRegistry.BulletType.Bullet015WinterMelon in cold_types,
		"Cold grafts add an actual Snow Pea spike and Winter Melon to a successful roll")
	run.rng = seeded_roll(0.35, true)
	var cob_shot := mini_host.graft_combat.native_projectile(7, parameters(mini_host, cannon_target), true)
	check(is_instance_valid(cob_shot), "The host bullet is visible before the attached mini cannon")
	await get_tree().create_timer(0.32, false).timeout
	var mini: Bullet016CobCannon
	for child in bullets.get_children():
		if child is Bullet016CobCannon and child.is_graft_mini:
			mini = child
	check(is_instance_valid(mini) and is_equal_approx(mini.expedition_plant_power, 0.12) and mini.bomb_component.bomb_lane == 0,
		"Cob graft launches a small cannon blast at 12 percent power")

	run.rng = seeded_roll(0.15, true)
	var gatling_params := parameters(rapid, enemy)
	gatling_params[ATTR.SourcePlant] = 9998
	rapid.graft_combat.native_projectile(1, gatling_params, true)
	var tracking_params: Dictionary = tracked.attack_component.get_bullet_paras(tracked.global_position, Vector2.RIGHT)
	tracking_params[ATTR.Enemy] = enemy
	var cross_lane := tracked.graft_combat.native_projectile(9, tracking_params, true)
	check(tracked.attack_component.graft_tracking and not cross_lane.is_physics_processing()
		and cross_lane.bullet_type == BulletRegistry.BulletType.Bullet009Cabbage,
		"Cattail graft grants tracking while preserving the host's projectile")
	check(is_equal_approx(cross_lane.expedition_plant_power, 0.8), "Tracked cabbage projectile loses twenty percent damage")
	var cross_lane_health: int = enemy.hp_component.get_all_hp()
	var hit_shape := enemy.hurt_box_component.hurt_box_real.get_node("CollisionShape2D") as CollisionShape2D
	var torso := hit_shape.global_position
	cross_lane.global_position = torso + Vector2(1.0, 0.0)
	var flight := cross_lane.get_node("GraftTrackingFlight") as ExpeditionGraftCombat.TrackingFlight
	flight._physics_process(1.0 / 60.0)
	check(cross_lane.global_position.is_equal_approx(torso) and torso.y < enemy.global_position.y,
		"Cattail tracking projectile hits the center of the zombie's active body shape")
	check(enemy.hp_component.get_all_hp() < cross_lane_health, "Tracking projectile can damage a zombie in a different lane")
	tracked.graft_combat.trigger_periodic({"id": 11})
	var fume := bullets.get_child(-1) as Bullet000NormBase
	check(fume.bullet_type == BulletRegistry.BulletType.Bullet004Fume and fume.max_attack_num == -1
		and fume.bullet_mode == BulletRegistry.AttackMode.Penetration
		and not fume.has_node("GraftTrackingFlight") and fume.get_node("Body/BulletBody").texture != null,
		"Cattail plus Fume-shroom fires a visible piercing shot independently of the homing attack")
	var existing := bullets.get_child_count()
	tracked.graft_combat.trigger_periodic({"id": 30})
	var star_directions := {}
	for star: Bullet000NormBase in bullets.get_children().slice(existing):
		if star.bullet_type == BulletRegistry.BulletType.Bullet008Star and not star.has_node("GraftTrackingFlight"):
			star_directions[star.direction] = true
	check(star_directions.size() == 5, "Cattail plus Starfruit still fires in five distinct directions")
	await get_tree().create_timer(0.60, false).timeout
	var burst := bullets.get_children().filter(func(bullet):
		return bullet is Bullet000NormBase and bullet.expedition_source_plant == 9998)
	check(burst.size() == 4, "Gatling graft emits a timed four-shot burst on a successful roll")
	run.rng = original_rng
	run.run_data.relics.erase("graft_capacity")
	run.run_data.character_id = previous_role


func configure(host: int, donors: Array[int]) -> void:
	RoguelikeRun.lab_graft_slots.erase(host)
	for index in donors.size():
		var donor := donors[index]
		if RoguelikeRun.available_graft_copies(donor) <= 0:
			RoguelikeRun.obtain_graft(donor)
		RoguelikeRun.set_graft_slot(host, index, donor)


func plant_at(id: int, row: int, column: int) -> Plant000Base:
	var cell: PlantCell = Global.main_game.plant_cell_manager.all_plant_cells[row][column]
	return cell.create_plant(id, false, true, false, false, false, false, 0, {}, false, true)


func spawn_zombie(id: int, lane: int) -> Zombie000Base:
	var manager: ZombieManager = Global.main_game.zombie_manager
	var row: ZombieRow = manager.all_zombie_rows[lane]
	var zombie := manager.create_norm_zombie(id, row, {
		Zombie000Base.E_ZInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsNorm,
		Zombie000Base.E_ZInitAttr.Lane: lane,
	}, row.zombie_create_position.global_position - Vector2(200, 0))
	zombie.hp_component.curr_hp = 5000
	return zombie


func parameters(plant: Plant000Base, target: Zombie000Base) -> Dictionary[Bullet000NormBase.E_InitParasAttr, Variant]:
	return {
		ATTR.BulletLane: plant.lane, ATTR.Position: plant.global_position - Vector2(0, 45), ATTR.Direction: Vector2.RIGHT,
		ATTR.Enemy: target, ATTR.EnemyGloPos: target.global_position
	}
