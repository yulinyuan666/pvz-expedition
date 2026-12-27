extends Plant000Base
class_name Plant046GoldMagnet

const RANGE_RADIUS := 2
const SUN_PER_IRON := 50
const IRON_FLIGHT_TIME := 0.5
const DIGEST_TIME := MagnetComponent.DEFAULT_DIGEST_TIME / 1.5

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var iron_destination: Marker2D = $Body/BodyCorrect/Marker2DIron

var digest_timer: Timer

func ready_norm() -> void:
	super()
	digest_timer = Timer.new()
	digest_timer.one_shot = true
	digest_timer.wait_time = DIGEST_TIME
	add_child(digest_timer)
	signal_update_speed.connect(update_digest_speed)
	digest_timer.timeout.connect(clear_digested_iron)

func update_digest_speed(speed: float) -> void:
	update_behavior_timer(digest_timer, DIGEST_TIME, speed)

func _physics_process(_delta: float) -> void:
	if digest_timer == null or digest_timer.paused or not digest_timer.is_stopped() or is_death or is_sleeping:
		return
	var game: MainGameManager = Global.main_game
	if not is_instance_valid(game) or game.main_game_progress != MainGameManager.E_MainGameProgress.MAIN_GAME:
		return
	var rewards := collect_nearby_iron(game)
	if rewards.is_empty():
		return
	digest_timer.start()
	animation_tree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	SoundManager.play_character_SFX("magnetshroom")
	RoguelikeRun.spawn_sun_drops(rewards, iron_destination.global_position, false)

func collect_nearby_iron(game: MainGameManager) -> Array[int]:
	var rows := game.plant_cell_manager.all_plant_cells
	var column: int = rows[lane].find(plant_cell)
	var rewards: Array[int] = []
	if column < 0:
		return rewards
	var flight_time := scaled_behavior_interval(IRON_FLIGHT_TIME)
	for row_index in range(maxi(0, lane - RANGE_RADIUS), mini(rows.size(), lane + RANGE_RADIUS + 1)):
		var row: Array = rows[row_index]
		var first_col := maxi(0, column - RANGE_RADIUS)
		var last_col := mini(row.size() - 1, column + RANGE_RADIUS)
		var first_cell: PlantCell = row[first_col]
		var last_cell: PlantCell = row[last_col]
		var left_x := minf(first_cell.get_global_rect().position.x, last_cell.get_global_rect().position.x)
		var right_x := maxf(first_cell.get_global_rect().end.x, last_cell.get_global_rect().end.x)
		for zombie in game.zombie_manager.all_zombies_2d[row_index]:
			if not is_instance_valid(zombie):
				continue
			var x: float = zombie.shadow.global_position.x
			if x >= left_x and x < right_x and MagnetComponent.pull_iron(zombie, iron_destination, flight_time):
				rewards.append(SUN_PER_IRON)
		for col in range(first_col, last_col + 1):
			var ladder = row[col].ladder
			if is_instance_valid(ladder) and MagnetComponent.pull_iron(ladder, iron_destination, flight_time):
				rewards.append(SUN_PER_IRON)
	return rewards

func clear_digested_iron() -> void:
	for iron in iron_destination.get_children():
		iron.queue_free()


func produce_bonus_sun() -> void:
	RoguelikeRun.spawn_sun_drops([SUN_PER_IRON], iron_destination.global_position, false)
