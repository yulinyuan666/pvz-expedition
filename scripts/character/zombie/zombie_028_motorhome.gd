extends Zombie000Base
class_name Zombie028Motorhome

const FIRST_LANE := 1
const LAST_LANE := 4
const LAND_PASSENGERS := [1, 3, 5, 6, 7, 8, 16, 22]
const PASSENGER_COUNT := 6
const FRONT_OFFSET := -12.0
const WHEEL_SHADER := preload("res://shaders/my_shader/motorhome_wheels.gdshader")
const GARGANTUAR_WALK := preload("res://animation/character/zombie/024_zombie_gargantuar/Zombie_gargantuar_walk.tres")

@onready var motorhome: Sprite2D = $Body/MotorhomeSprite
var passengers_dispatched := false
var removed_without_breaking := false
var footprint_length := 0.0
var previous_x := 0.0
var body_rest_y := 0.0
var wheel_angle := 0.0
var wheel_material: ShaderMaterial
var wheel_dust: CPUParticles2D
var contacted_plants: Dictionary[int, bool] = {}


static func can_spawn_in(scene: MainSceneRegistry.MainScenes) -> bool:
	return scene == MainSceneRegistry.MainScenes.MainGameFront


static func driving_speed() -> float:
	# Gargantuar gets its movement from the walk animation's ground track.
	var track := GARGANTUAR_WALK.find_track(^"Body/BodyCorrect/_ground:position", Animation.TYPE_VALUE)
	var first: Vector2 = GARGANTUAR_WALK.track_get_key_value(track, 0)
	var last: Vector2 = GARGANTUAR_WALK.track_get_key_value(track, GARGANTUAR_WALK.track_get_key_count(track) - 1)
	return absf(last.x - first.x) / GARGANTUAR_WALK.length * 0.8


func occupies_lane(row: int) -> bool:
	return row == lane or row == lane - 1


func ready_show() -> void:
	super()
	$Body/BodyCorrect.hide()
	motorhome.scale = Vector2(110, 71) / motorhome.texture.get_size()
	motorhome.position = Vector2(19, -42)


func ready_norm() -> void:
	super()
	$Body/BodyCorrect.hide()
	$SwimBoxComponent/Area2D.set_deferred("monitoring", false)
	attack_component.disable_component(ComponentNormBase.E_IsEnableFactor.Character)
	attack_component.detect_component.disable_component(ComponentNormBase.E_IsEnableFactor.Character)
	move_component.update_move_mode(MoveComponent.E_MoveMode.Speed)
	move_component.ori_speed = driving_speed()
	move_component.owner_update_speed(1.0)
	previous_x = global_position.x
	var game: MainGameManager = Global.main_game
	var rows: Array[ZombieRow] = game.zombie_manager.all_zombie_rows
	var cell: PlantCell = game.plant_cell_manager.all_plant_cells[lane][0]
	var lane_height := absf(rows[lane].zombie_create_position.global_position.y - rows[lane - 1].zombie_create_position.global_position.y)
	var footprint := Vector2(cell.size.x * 3.0, lane_height * 2.0)
	footprint_length = footprint.x
	var center := Vector2(footprint_length * 0.5 + FRONT_OFFSET, -footprint.y * 0.5 + 9.0)
	motorhome.scale = footprint / motorhome.texture.get_size()
	motorhome.position = body.to_local(to_global(center))
	body_rest_y = motorhome.position.y
	setup_driving_art(center, footprint)
	var hitbox := RectangleShape2D.new()
	hitbox.size = footprint
	for area: Area2D in [hurt_box_component.hurt_box_real, $HurtBoxComponent/HurtBoxDetection, %HurtBoxDetectionOnAttack]:
		var shape := area.get_child(0) as CollisionShape2D
		shape.shape = hitbox
		shape.position = area.to_local(to_global(center))


func setup_driving_art(center: Vector2, footprint: Vector2) -> void:
	wheel_material = ShaderMaterial.new()
	wheel_material.shader = WHEEL_SHADER
	motorhome.material = wheel_material

	var fade := Gradient.new()
	fade.set_color(0, Color("#dbc38eb8"))
	fade.set_color(1, Color("#a9885300"))
	var puff := GradientTexture2D.new()
	puff.gradient = fade
	puff.width = 18
	puff.height = 18
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	wheel_dust = CPUParticles2D.new()
	wheel_dust.name = "MotorhomeDust"
	wheel_dust.texture = puff
	wheel_dust.position = center + footprint * Vector2(0.22, 0.41)
	wheel_dust.emitting = false
	wheel_dust.amount = 9
	wheel_dust.lifetime = 0.5
	wheel_dust.direction = Vector2(1, -0.35)
	wheel_dust.spread = 24.0
	wheel_dust.gravity = Vector2(0, -15)
	wheel_dust.initial_velocity_min = 13.0
	wheel_dust.initial_velocity_max = 31.0
	wheel_dust.scale_amount_min = 0.50
	wheel_dust.scale_amount_max = 1.15
	wheel_dust.z_index = 1
	add_child(wheel_dust)


func animate_driving(travel: float, delta: float) -> void:
	wheel_dust.emitting = travel < -0.01
	if is_zero_approx(travel):
		motorhome.position.y = move_toward(motorhome.position.y, body_rest_y, delta * 6.0)
		return
	wheel_angle = wrapf(wheel_angle + travel / (footprint_length * 0.075), -PI, PI)
	wheel_material.set_shader_parameter("wheel_angle", wheel_angle)
	motorhome.position.y = body_rest_y + sin(wheel_angle * 2.0) * 0.9


func judge_battlefield_update_speed() -> void:
	# Keep the vehicle at its driving speed from the moment it spawns.
	if not is_death:
		RoguelikeRun.equip_zombie(self)


func _process(delta: float) -> void:
	if footprint_length == 0.0 or is_death:
		return
	var current_x := global_position.x
	animate_driving(current_x - previous_x, delta)
	if is_hypno:
		previous_x = current_x
		return
	var previous_end := previous_x + FRONT_OFFSET + footprint_length
	var front := current_x + FRONT_OFFSET
	var back := front + footprint_length
	var moving_forward := current_x < previous_x
	if current_x == previous_x:
		return
	previous_x = current_x
	var sweep_end := maxf(back, previous_end)

	var overlapping: Dictionary[int, bool] = {}
	var cells: Array = Global.main_game.plant_cell_manager.all_plant_cells
	for row: int in [lane - 1, lane]:
		for cell: PlantCell in cells[row]:
			var center_x := cell.get_global_rect().get_center().x
			if center_x < front or center_x > sweep_end:
				continue
			for occupant in cell.plant_in_cell.values():
				if not is_instance_valid(occupant):
					continue
				var plant: Plant000Base = occupant
				if plant.is_death:
					continue
				var id := plant.get_instance_id()
				if moving_forward and not contacted_plants.has(id):
					plant.be_flattened_from_enemy(self)
				if center_x <= back and (moving_forward or contacted_plants.has(id)):
					overlapping[id] = true
			if is_death:
				return
	contacted_plants = overlapping


func update_lane_on_eat_garlic() -> void:
	# The vehicle already spans two rows and keeps the same driving line.
	pass


func character_death_disappear() -> void:
	removed_without_breaking = true
	super()


func character_death() -> void:
	if passengers_dispatched:
		return
	passengers_dispatched = true
	if is_instance_valid(wheel_dust):
		wheel_dust.emitting = false
	if not removed_without_breaking and not is_hypno:
		var manager: ZombieManager = Global.main_game.zombie_manager
		manager.spawn_motorhome_passengers.call_deferred(lane, global_position.x, curr_wave)
		var impact := create_tween()
		impact.tween_property(motorhome, "rotation", -0.05, 0.10)
		impact.tween_property(motorhome, "rotation", 0.025, 0.20)
	is_can_death_language = false
	super()
	_fade_and_remove()
