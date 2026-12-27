extends Node

var errors := 0
var checks := 0
var original_profile: String


func _ready() -> void:
	run_checks.call_deferred()


func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		push_error(message)


func run_checks() -> void:
	var run := RoguelikeRun
	original_profile = Global.user_manager.curr_user_name
	var expected := ["mower", "backline", "shovel", "slot", "variety", "eaten", "reserve", "coverage"]
	expect(run.Bounties.ENTRIES.keys() == expected, "Bounty pool must contain exactly eight requested challenges.")
	expect(run.Bounties.reserved_sun(0) == 750 and run.Bounties.reserved_sun(15) == 1500 and run.Bounties.reserved_sun(30) == 2250,
		"Bounty sun requirement scales by layer.")
	var graft_rewards := 0
	for seed_value in 1000:
		graft_rewards += int(run.Bounties.offers_graft(seed_value, 0, 1))
	expect(graft_rewards >= 450 and graft_rewards <= 550, "Each bounty has an approximately even reward split.")
	var options := {}
	for value in 64:
		options[run.BossRules.roll(value, 14, 3)] = true
		expect(run.BossRules.roll(value, 29, 3) != run.BossRules.Kind.RED_EYES
			and run.BossRules.roll(value, 37, 3) != run.BossRules.Kind.RED_EYES, "Only the first boss can roll red eyes.")
	expect(options.size() == 4, "All four buffs are available for the first boss.")
	Global.user_manager.curr_user_name = "_expedition_boss_bounties_%d" % Time.get_ticks_usec()
	var data := run.RunData.new()
	run.run_data = data
	data.character_id = run.Characters.WARRIOR
	data.difficulty = 0
	data.collection.assign([1, 2, 4])
	data.loadout.assign([1, 2, 4])
	data.level_index = 14
	for value in 64:
		data.run_seed = value
		data.route_lane = int(run.route_rows()[14][0].lane)
		if run.BossRules.roll(value, 14, data.route_lane) == run.BossRules.Kind.LINE:
			break
	var tree := get_tree()
	process_mode = PROCESS_MODE_ALWAYS
	tree.current_scene = null
	run.begin_level()
	await tree.scene_changed
	var game: MainGameManager = Global.main_game
	expect(is_instance_valid(game) and run.level_boss_buff == run.BossRules.Kind.LINE, "Seed selects red-line boss in a real scene.")
	if not is_instance_valid(game):
		finish(tree)
		return
	var line: Node2D = game.get_node_or_null("ExpeditionBossLine")
	expect(is_instance_valid(line) and line.length > 100.0, "Red line spans the playable rows.")
	if not is_instance_valid(line):
		finish(tree)
		return
	var preview := game.canvas_layer_ui.get_node_or_null("CardSelectionBattleRules") as PanelContainer
	await tree.process_frame
	expect(is_instance_valid(preview) and preview.visible and "跨过红线" in run.card_selection_battle_rules(),
		"The boss effect is visible in the actual card selector.")
	if is_instance_valid(preview):
		var rect := preview.get_global_rect()
		var viewport := game.get_viewport().get_visible_rect()
		expect(rect.position.x > viewport.get_center().x and rect.position.y > viewport.get_center().y
			and viewport.grow(1.0).encloses(rect), "The rules fit within the lower-right corner.")
	game.card_manager.card_slot_norm._on_texture_button_pressed()
	for attempt in 500:
		await tree.process_frame
		if run.battle_actions_running():
			break
	expect(run.battle_actions_running(), "Selected battle begins.")
	expect(is_instance_valid(preview) and not preview.visible, "The battle rule preview hides when the fight starts.")
	if not run.battle_actions_running():
		finish(tree)
		return
	var wave := game.zombie_manager.zombie_wave_manager.zombie_wave_create_manager
	var zombie: Zombie000Base = wave.wave_create_zombie(CharacterRegistry.ZombieType.Z001Norm, 0, -1)
	var start_health: int = data.health
	zombie.global_position.x = line.global_position.x + 10
	line._physics_process(0.0)
	zombie.global_position.x = line.global_position.x - 10
	line._physics_process(0.0)
	expect(data.health == start_health - 1, "A zombie crossing the line costs one health.")
	line._physics_process(0.0)
	expect(data.health == start_health - 1, "A zombie counts only once at the line.")
	line.set_physics_process(false)

	run.level_boss_buff = run.BossRules.Kind.RED_EYES
	run.equip_zombie(zombie)
	expect(is_equal_approx(zombie.move_component.expedition_movement_multiplier, 3.0)
		and is_equal_approx(zombie.attack_component.expedition_bite_speed_multiplier, 3.0)
		and zombie.has_node("Body/BodyCorrect/Anim_head/Anim_head1/ExpeditionRedEyes"), "Red-eye normal zombies move and chew at triple speed.")
	run.level_boss_buff = run.BossRules.Kind.PLANT_LOSS
	run.equip_zombie(zombie)
	expect(is_equal_approx(zombie.attack_component.expedition_bite_speed_multiplier, 1.2), "Plant-loss boss multiplies chew rate by 1.2.")
	var rows: Array = game.plant_cell_manager.all_plant_cells
	var plant: Plant000Base = rows[0][0].create_plant(CharacterRegistry.PlantType.P004WallNut)
	start_health = data.health
	plant.be_shovel_kill()
	expect(data.health == start_health - 1 and run.level_plants_eaten == 0, "Shovel costs boss health without counting as an eaten plant.")
	plant = rows[0][1].create_plant(CharacterRegistry.PlantType.P004WallNut)
	plant.replace_with_plant()
	expect(data.health == start_health - 1, "Plant upgrades or transformations do not cost boss health.")
	var buster_scene: PackedScene = Global.character_registry.get_plant_info(12, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var buster := buster_scene.instantiate() as Plant012GraveBuster
	run.on_boss_plant_lost(buster)
	expect(data.health == start_health - 1, "The loss of a Grave Buster does not cost boss health.")
	buster.free()
	for col in range(2, 5):
		plant = rows[0][col].create_plant(CharacterRegistry.PlantType.P004WallNut)
		plant.be_zombie_eat(plant.hp_component.curr_hp + 1, zombie)
		expect(run.Bounties.fulfilled("eaten", run, game) == (col < 4), "Actual lethal bites qualify only up to two plants.")
	expect(run.Bounties.progress("eaten", run, game).failed, "The third bite loss immediately fails the bounty.")
	game.card_manager.card_slot_battle.sun_value = 640
	expect(run.Bounties.progress("reserve", run, game).text == "剩余阳光 640／750", "Sun bounty shows a live counter.")
	run.boss_blocked_mower_lane = 1
	var mowers := run.deploy_starting_mowers(rows.size())
	expect(not mowers[1] and mowers.count(false) == 1 and not run.reserve_replacement_mower(1),
		"Missing-mower boss suppresses exactly one row, including replacements.")
	run.level_route_kind = "battle"
	data.route_bounty_choice = "slot"
	expect(run.battle_card_capacity() == run.capacity() - 1, "Slot bounty counts only one temporary slot.")
	data.route_bounty_choice = "backline"
	var first_banned: PlantCell = rows[1][-2]
	var last_allowed: PlantCell = rows[1][-3]
	expect(not run.can_plant_cell(first_banned) and run.can_plant_cell(last_allowed), "Rightmost two planting columns are blocked.")
	expect(first_banned.create_plant(CharacterRegistry.PlantType.P004WallNut) == null, "Direct placement respects bounty restriction.")
	expect(not run.can_plant_cell(last_allowed, CharacterRegistry.PlantType.P048CobCannon), "The restriction checks both tiles of a Cob Cannon.")
	var count := 0
	for row: Array in rows:
		for cell: PlantCell in row.slice(0, row.size() - 2):
			if count < 20 and cell.create_plant(CharacterRegistry.PlantType.P001PeaShooterSingle) != null:
				count += 1
	expect(count == 20 and run.Bounties.fulfilled("coverage", run, game), "At least 20 actual plants fulfill coverage.")
	run.change_health(1 - data.health)
	run.lose_battle_health(1)
	expect(data.health == 0 and run.ending, "Loss at zero health uses the ordinary defeat flow.")
	finish(tree)


func finish(tree: SceneTree) -> void:
	var folder := RoguelikeRun.checkpoint_path().get_base_dir()
	RoguelikeRun.clear_checkpoint()
	DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(folder.get_base_dir())
	Global.user_manager.curr_user_name = original_profile
	print("EXPEDITION BOSS AND BOUNTIES: ", checks, " checks, ", errors, " errors")
	tree.quit(errors)
