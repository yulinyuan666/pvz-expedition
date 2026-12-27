extends RefCounted

const Route := preload("res://scripts/roguelike/expedition_route.gd")
const REPLACING_PLANT := &"boss_replacing_plant"

enum Kind { NONE, LINE, PLANT_LOSS, MOWER, RED_EYES }


static func roll(run_seed: int, index: int, lane: int) -> Kind:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, index, lane, "boss-effect"])
	var last := Kind.RED_EYES if Route.act(index) == 0 else Kind.MOWER
	return rng.randi_range(Kind.LINE, last) as Kind


static func mower_lane(run_seed: int, index: int, lane: int, terrain: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, index, lane, "boss-mower-lane"])
	return rng.randi_range(0, 5 if terrain in [2, 3] else 4)


static func describe(kind: Kind, run_seed: int, index: int, lane: int, terrain: int) -> String:
	match kind:
		Kind.LINE:
			return "首领效果｜敌方僵尸每有一只跨过红线，生命 −1。"
		Kind.PLANT_LOSS:
			return "首领效果｜僵尸啃食速度 +20%。每损失一株植物（含铲除，墓碑吞噬者除外），生命 −1。"
		Kind.MOWER:
			return "首领效果｜第 %d 行没有小推车。" % (mower_lane(run_seed, index, lane, terrain) + 1)
		Kind.RED_EYES:
			return "首领效果｜普通僵尸变为红眼，移动与啃食速度为 3 倍。"
	return ""


static func add_line(game: MainGameManager) -> void:
	var rows := game.plant_cell_manager.all_plant_cells
	if rows.is_empty() or rows[0].is_empty():
		return
	@warning_ignore("integer_division")
	var middle: int = rows[0].size() / 2
	var first: Rect2 = rows[0][middle].get_global_rect()
	var last: Rect2 = rows.back()[middle].get_global_rect()
	var line := CrossingLine.new()
	line.name = "ExpeditionBossLine"
	line.game = game
	line.position = game.to_local(Vector2(first.position.x, first.position.y))
	line.length = last.end.y - first.position.y
	game.add_child(line)


static func apply_red_eyes(zombie: Zombie000Base) -> void:
	if is_instance_valid(zombie.move_component):
		zombie.move_component.expedition_movement_multiplier = 3.0
	if zombie.attack_component is AttackComponentZombieNorm:
		zombie.attack_component.expedition_bite_speed_multiplier *= 3.0
	var head := zombie.get_node_or_null("Body/BodyCorrect/Anim_head/Anim_head1") as Sprite2D
	if head == null or head.has_node("ExpeditionRedEyes"):
		return
	var eyes := Node2D.new()
	eyes.name = "ExpeditionRedEyes"
	eyes.draw.connect(func():
		for center: Vector2 in [Vector2(4.5, 27.5), Vector2(33.5, 24.5)]:
			eyes.draw_circle(center, 4.2, Color("#a42526a0"), true, -1.0, true)
			eyes.draw_circle(center, 2.6, Color("#ff422f"), true, -1.0, true)
			eyes.draw_circle(center + Vector2(-0.5, -0.6), 1.0, Color("#ffd38d"), true, -1.0, true))
	head.add_child(eyes)


class CrossingLine extends Node2D:
	const APPROACHED := &"boss_line_approached"
	const PAID := &"boss_line_paid"
	var game: MainGameManager
	var length := 0.0


	func _draw() -> void:
		draw_line(Vector2.ZERO, Vector2(0.0, length), Color("#4d2419"), 6.0, true)
		draw_line(Vector2.ZERO, Vector2(0.0, length), Color("#f15649"), 3.0, true)


	func _physics_process(_delta: float) -> void:
		if not RoguelikeRun.battle_actions_running():
			return
		for zombie: Zombie000Base in game.zombie_manager.all_zombies_1d:
			if not is_instance_valid(zombie) or zombie.is_death or zombie.is_hypno or zombie.has_meta(PAID):
				continue
			var on_right := zombie.global_position.x >= global_position.x
			if not zombie.has_meta(APPROACHED):
				if on_right:
					zombie.set_meta(APPROACHED, true)
			elif not on_right:
				zombie.set_meta(PAID, true)
				RoguelikeRun.lose_battle_health(1)
				if RoguelikeRun.ending:
					break
