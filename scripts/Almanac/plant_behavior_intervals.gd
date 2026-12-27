extends RefCounted

const PlantType = CharacterRegistry.PlantType
const Rules = preload("res://scripts/roguelike/roguelike_rules.gd")

static func describe(plant: Plant000Base, level: int, show_run_stats := false) -> PackedStringArray:
	var lines := PackedStringArray()
	var multiplier := Rules.plant_interval_multiplier(level)
	if show_run_stats:
		var speed := RoguelikeRun.almanac_plant_speed(plant.plant_type, level)
		lines.append("本局预览速度：×%s" % formatted_number(speed))
		multiplier = 1.0 / speed
	var attack := plant.get_node_or_null("AttackComponent") as AttackComponentBulletBase
	if attack != null:
		append_attacks(lines, plant, attack.attack_cd, multiplier)

	var sun := plant.get_node_or_null("CreateSunComponent") as CreateSunComponent
	if sun != null:
		lines.append("首次产光：%s" % format_range(sun.create_time_range_first, multiplier))
		lines.append("产光间隔：%s" % format_range(sun.create_time_range_other, multiplier))
	var coin := plant.get_node_or_null("CreateCoinComponent") as CreateCoinComponent
	if coin != null:
		lines.append("首次产币：%s" % format_range(coin.create_time_range_first, multiplier))
		lines.append("产币间隔：%s" % format_range(coin.create_time_range_other, multiplier))

	append_special(lines, plant, multiplier)
	return lines

static func append_attacks(lines: PackedStringArray, plant: Plant000Base, base_interval: float, multiplier: float) -> void:
	var interval := maxf(Rules.MIN_BEHAVIOR_INTERVAL, base_interval * multiplier)
	var anim := plant.anim_component as AnimComponentNorm
	if anim == null or anim.burst_timings.is_empty():
		lines.append("攻击间隔：%s" % seconds(interval))
		return

	var gaps := PackedStringArray()
	for parameter in anim.burst_timings:
		var timing := anim.burst_timings[parameter]
		var base_speed := anim.animation_origin_speed * anim.original_burst_speeds[parameter]
		var raw_gap := timing.x * multiplier / base_speed
		var gap := maxf(Rules.MIN_BEHAVIOR_INTERVAL, raw_gap)
		if gap > raw_gap:
			interval = maxf(interval, timing.y * gap / timing.x)
		gaps.append(seconds(gap))
	lines.append("每轮攻击：%s" % seconds(interval))
	lines.append("轮内连发：%s" % " / ".join(gaps))

static func append_special(lines: PackedStringArray, plant: Plant000Base, multiplier: float) -> void:
	var timings: Dictionary[String, float] = {}
	match plant.plant_type:
		PlantType.P005PotatoMine:
			timings["布雷准备"] = (plant as Plant005PotatoMine).prepare_time
		PlantType.P007Chomper:
			timings["消化僵尸"] = (plant as Plant007Chomper).eat_CD
		PlantType.P010SunShroom:
			var mushroom := plant as Plant010SunShroom
			var growth := maxf(Rules.MIN_BEHAVIOR_INTERVAL, mushroom.time_grow * multiplier - mushroom.growth_time_reduction())
			lines.append("成长时间：%s" % seconds(growth))
		PlantType.P012GraveBuster:
			timings["吞噬墓碑"] = animation_time(plant, &"_end_eat_grave")
		PlantType.P018Squash:
			timings["跳跃移动"] = Plant018Squash.JUMP_MOVE_TIME
		PlantType.P019ThreePeater:
			timings["边路补射延迟"] = AttackComponentBulletThreePea.EDGE_SHOT_DELAY
		PlantType.P020TangleKelp:
			timings["入水前等待"] = Plant020Tanglekelp.SPLASH_DELAY
			timings["下潜时间"] = Plant020Tanglekelp.DIVE_TIME
		PlantType.P022Caltrop, PlantType.P047SpikeRock:
			timings["攻击间隔"] = animation_time(plant, &"_attack_once", true)
		PlantType.P028Blover:
			timings["吹风准备"] = animation_time(plant, &"blow_away_fog")
			timings["种下后消失"] = (plant as Plant028Blover).blover_time
		PlantType.P032MagnetShroom:
			timings["消化铁器"] = (plant as Plant032MagnetShroom).magnet_component.attack_cd
		PlantType.P036CoffeeBean:
			var phase := maxf(Rules.MIN_BEHAVIOR_INTERVAL, Plant036CoffeeBean.AWAKE_PHASE_TIME * multiplier)
			lines.append("唤醒过程：%s" % seconds(phase * 3.0))
		PlantType.P039MariGold:
			lines.append("银币产出：每 %s" % format_range(Vector2(10.0, 15.0), multiplier))
		PlantType.P046GoldMagnet:
			timings["每批铁器消化"] = Plant046GoldMagnet.DIGEST_TIME
		PlantType.P048CobCannon:
			timings["炮弹充能"] = (plant as Plant048CobCannon).charge_cd
		PlantType.P003CherryBomb, PlantType.P015IceShroom, PlantType.P016DoomShroom, PlantType.P021Jalapeno:
			timings["发动准备"] = animation_time(plant, &"bomb_once")

	for label in timings:
		if timings[label] > 0.0:
			lines.append("%s：%s" % [label, seconds(maxf(Rules.MIN_BEHAVIOR_INTERVAL, timings[label] * multiplier))])

static func animation_time(plant: Plant000Base, action: StringName, repeating := false) -> float:
	var player := plant.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var anim := plant.anim_component as AnimComponentNorm
	if player == null or anim == null:
		return 0.0
	for name in player.get_animation_list():
		var clip := player.get_animation(name)
		for track in clip.get_track_count():
			if clip.track_get_type(track) != Animation.TYPE_METHOD or not clip.track_is_enabled(track):
				continue
			for key in clip.track_get_key_count(track):
				if clip.method_track_get_name(track, key) == action:
					var time := clip.length if repeating else clip.track_get_key_time(track, key)
					return time / anim.animation_origin_speed
	return 0.0

static func format_range(period: Vector2, multiplier: float) -> String:
	var low := maxf(Rules.MIN_BEHAVIOR_INTERVAL, period.x * multiplier)
	var high := maxf(Rules.MIN_BEHAVIOR_INTERVAL, period.y * multiplier)
	if is_equal_approx(low, high):
		return seconds(low)
	return "%s–%s秒" % [formatted_number(low), formatted_number(high)]

static func seconds(value: float) -> String:
	return "%s秒" % formatted_number(value)

static func formatted_number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")
