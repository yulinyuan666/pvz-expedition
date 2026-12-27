extends RefCounted

const STRETCHED := Vector2(0.81, 1.30)
const SQUASHED := Vector2(1.17, 0.72)
const DANCE_SPEED := 0.8


static func play(game: MainGameManager) -> Tween:
	var dancers: Array[Plant000Base] = []
	RoguelikeRun.SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
		if plant not in dancers:
			dancers.append(plant))
	if dancers.is_empty():
		return null

	var pose := func(value: Vector2):
		for plant: Plant000Base in dancers:
			if is_instance_valid(plant) and is_instance_valid(plant.body):
				plant.body.set_victory_pose(Vector2.ONE if plant.is_death else value)
	var intro := game.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	intro.set_speed_scale(DANCE_SPEED)
	intro.tween_method(pose, Vector2.ONE, STRETCHED, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var dance := game.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_loops()
	dance.set_speed_scale(DANCE_SPEED)
	dance.stop()
	dance.tween_interval(0.10)
	dance.tween_method(pose, STRETCHED, SQUASHED, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	dance.tween_interval(0.10)
	dance.tween_method(pose, SQUASHED, STRETCHED, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro.finished.connect(dance.play)
	return dance
