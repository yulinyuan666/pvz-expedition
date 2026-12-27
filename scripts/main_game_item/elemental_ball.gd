extends Node2D
class_name ElementalBall

const ICE := preload("res://assets/reanim/Zombie_boss_iceball.png")
const FIRE := preload("res://assets/reanim/Zombie_boss_fireball.png")
const ICE_OVERLAY := preload("res://assets/reanim/Zombie_boss_iceball_overlay.png")
const ICE_CRYSTAL_1 := preload("res://assets/reanim/Zombie_boss_iceball_crystal1.png")
const ICE_CRYSTAL_2 := preload("res://assets/reanim/Zombie_boss_iceball_crystal2.png")
const ICE_CRYSTAL_3 := preload("res://assets/reanim/Zombie_boss_iceball_crystal3.png")
const FIRE_CHUNKS := preload("res://assets/reanim/Zombie_boss_fireball_chunks.png")
const FIRE_GLOW := preload("res://assets/reanim/Zombie_boss_fireball_superglow.png")
const RELEASE_SFX := preload("res://assets/audio/sounds/bossboulderattack.ogg")
const SPEED := 135.0
const RADIUS := 35.0

var lane := -1
var fire := false
var manager: ZombieManager
var touched_plants: Dictionary[int, bool] = {}
var ball: Sprite2D
var warning := 1.25
var ground_y := 0.0


func _ready() -> void:
	var slope := manager.main_game.main_game_slope
	ground_y = global_position.y - (slope.get_all_slope_y(global_position.x) if is_instance_valid(slope) else 0.0)
	ball = Sprite2D.new()
	ball.texture = FIRE if fire else ICE
	ball.scale = Vector2.ONE * RADIUS * 2.0 / maxf(ball.texture.get_width(), ball.texture.get_height())
	ball.position.y = -RADIUS
	add_child(ball)
	add_boss_ball_layers()
	ball.modulate.a = 0.0
	var appear := create_tween()
	appear.tween_property(ball, "modulate:a", 1.0, 0.3)
	var audio := AudioStreamPlayer2D.new()
	audio.stream = RELEASE_SFX
	add_child(audio)
	audio.play()


func add_boss_ball_layers() -> void:
	# Reuse the rolling boulder's texture layers and registration from the boss reanimation.
	if fire:
		add_ball_layer(FIRE_CHUNKS, Vector2.ZERO, PI / 2.0)
		var glow := add_ball_layer(FIRE_GLOW, Vector2.ZERO)
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = additive
		return
	add_ball_layer(ICE_CRYSTAL_1, Vector2(41, -52), PI / 2.0)
	add_ball_layer(ICE_CRYSTAL_1, Vector2(-34, 54), PI / 2.0)
	add_ball_layer(ICE_CRYSTAL_2, Vector2(-43, -6), 3.0 * PI / 2.0)
	add_ball_layer(ICE_CRYSTAL_3, Vector2(32, 27), -PI / 2.0)
	add_ball_layer(ICE_OVERLAY, Vector2.ZERO, PI / 2.0)


func add_ball_layer(texture: Texture2D, offset: Vector2, angle := 0.0) -> Sprite2D:
	var layer := Sprite2D.new()
	layer.texture = texture
	layer.position = offset
	layer.rotation = angle
	ball.add_child(layer)
	return layer


func _physics_process(delta: float) -> void:
	var game := manager.main_game
	if game.main_game_progress != MainGameManager.E_MainGameProgress.MAIN_GAME:
		return
	if warning > 0.0:
		warning -= delta
		return
	var previous_x := global_position.x
	global_position.x -= SPEED * delta
	if is_instance_valid(game.main_game_slope):
		global_position.y = ground_y + game.main_game_slope.get_all_slope_y(global_position.x)
	ball.rotation -= SPEED * delta / RADIUS
	var front := global_position.x - RADIUS
	var back := previous_x + RADIUS
	for cell: PlantCell in game.plant_cell_manager.all_plant_cells[lane]:
		var x := cell.get_global_rect().get_center().x
		if x < front or x > back:
			continue
		for occupant in cell.plant_in_cell.values():
			if not is_instance_valid(occupant) or occupant.is_death:
				continue
			var plant: Plant000Base = occupant
			var id := plant.get_instance_id()
			if touched_plants.has(id):
				continue
			touched_plants[id] = true
			if plant.consume_graft_crush_guard():
				continue
			plant.be_flattened()
			if plant.is_death:
				RoguelikeRun.fleeting_modifiers.on_crush(plant)
	var mower: LawnMover = game.game_item_manager.gim_lawn_mover.all_lawn_movers[lane]
	if is_instance_valid(mower) and mower.global_position.x >= front and mower.global_position.x <= back:
		if not mower.is_moving:
			RoguelikeRun.on_lawn_mower_started(lane)
		mower.queue_free()
	if global_position.x < -125.0:
		dissipate()


func dissipate() -> void:
	manager.elemental_balls.erase(self)
	queue_free()
	manager.finish_wave_if_empty(global_position)
