extends RefCounted

const PLANT = CharacterRegistry.PlantType
const ICE_PRICE_STEP := 5
const HYPNO_COOLDOWN_BONUS := 0.50
const BUTTER_DAMAGE := 40
const BUTTER_TEXTURE := preload("res://assets/reanim/Cornpult_butter.png")


func refresh_on_kill(plant: int, modifier: String) -> void:
	if not RoguelikeRun.has_battle_modifier(modifier) or RoguelikeRun.reward_open:
		return
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	for card in battle.curr_cards:
		if card.card_plant_type == plant:
			card.reduce_and_flash_cooldown(card._cool_timer)


func has_hypno_cooldown_boost() -> bool:
	if not RoguelikeRun.has_battle_modifier("hypno_cooldown_speed") or not RoguelikeRun.battle_actions_running():
		return false
	for zombie: Zombie000Base in Global.main_game.zombie_manager.all_zombies_be_hypno:
		if is_instance_valid(zombie) and not zombie.is_death and zombie.hypnotized_by_mushroom:
			return true
	return false


func on_mushroom_hypnosis(zombie: Zombie000Base) -> void:
	zombie.hypnotized_by_mushroom = true
	if not RoguelikeRun.has_battle_modifier("hypno_enhanced"):
		return
	var hp := zombie.hp_component as HpComponentZombie
	var stages := zombie.hp_stage_change_component
	stages.boundary_value_hp = double_thresholds(stages.boundary_value_hp)
	hp.set_death_hp(hp.death_hp * 2)
	hp.max_hp *= 2
	hp.curr_hp *= 2
	if hp.curr_hp_armor1 > 0:
		stages.boundary_value_hp_armor1 = double_thresholds(stages.boundary_value_hp_armor1)
		hp.max_hp_armor1 *= 2
		hp.curr_hp_armor1 *= 2
	if hp.curr_hp_armor2 > 0:
		stages.boundary_value_hp_armor2 = double_thresholds(stages.boundary_value_hp_armor2)
		hp.max_hp_armor2 *= 2
		hp.curr_hp_armor2 *= 2
	zombie.set_hypno_attack_speed(2.0)


func double_thresholds(thresholds: Array[int]) -> Array[int]:
	var result: Array[int] = []
	for threshold in thresholds:
		result.append(threshold * 2)
	return result


func on_ability(plant: Plant000Base) -> void:
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	match plant.plant_type:
		PLANT.P018Squash:
			if RoguelikeRun.has_battle_modifier("squash_longest_cooldown"):
				reduce_longest_cooldown(battle)
		PLANT.P015IceShroom:
			if RoguelikeRun.has_battle_modifier("ice_shroom_discount"):
				RoguelikeRun.run_data.ice_shroom_activations += 1
				battle.refresh_expedition_prices()
		PLANT.P028Blover:
			if RoguelikeRun.has_battle_modifier("blover_butter"):
				throw_butter(plant)


func reduce_longest_cooldown(battle: CardSlotBattle) -> void:
	var longest: Card
	for card in battle.curr_cards:
		if card._is_cooling and (longest == null or card._cool_timer > longest._cool_timer):
			longest = card
	if longest != null:
		longest.reduce_and_flash_cooldown(longest._cool_timer * 0.8)


func throw_butter(plant: Plant000Base) -> void:
	var game: MainGameManager = Global.main_game
	var origin := plant.global_position - Vector2(0, 42)
	var damage := roundi(BUTTER_DAMAGE * RoguelikeRun.CombatModifiers.plant_attack_factor(plant))
	for zombie: Zombie000Base in game.zombie_manager.all_zombies_1d:
		if not is_instance_valid(zombie) or zombie.is_death or zombie.is_hypno:
			continue
		var butter := Sprite2D.new()
		butter.name = "BloverButter"
		butter.texture = BUTTER_TEXTURE
		butter.scale = Vector2.ONE * 0.8
		butter.z_index = 740
		game.bullets.add_child(butter)
		butter.global_position = origin
		var flight_time := clampf(0.30 + origin.distance_to(zombie.global_position) / 1200.0, 0.36, 0.68)
		var target_ref: WeakRef = weakref(zombie)
		var flight := butter.create_tween()
		flight.tween_method(move_butter.bind(butter, target_ref, origin), 0.0, 1.0, flight_time)
		flight.tween_callback(land_butter.bind(butter, target_ref, damage))


func move_butter(progress: float, butter: Sprite2D, target_ref: WeakRef, origin: Vector2) -> void:
	var zombie := target_ref.get_ref() as Zombie000Base
	if zombie == null or zombie.is_death:
		butter.queue_free()
		return
	var target := zombie.butter_target_position()
	var height := clampf(absf(target.x - origin.x) * 0.30, 52.0, 145.0)
	butter.global_position = origin.lerp(target, progress) - Vector2(0, 4.0 * height * progress * (1.0 - progress))
	butter.rotation = progress * TAU + sin(progress * PI) * 0.3


func land_butter(butter: Sprite2D, target_ref: WeakRef, damage: int) -> void:
	butter.queue_free()
	var zombie := target_ref.get_ref() as Zombie000Base
	if zombie != null and not zombie.is_death and not zombie.is_hypno and RoguelikeRun.battle_actions_running():
		SoundManager.play_bullet_attack_SFX(SoundManagerClass.TypeBulletSFX.Butter)
		RoguelikeRun.on_butter_hit(zombie.global_position)
		zombie.be_attacked_bullet(damage, BulletRegistry.AttackMode.Real)
		zombie.be_butter()
