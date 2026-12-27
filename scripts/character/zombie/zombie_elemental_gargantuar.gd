extends Zombie024Gargantuar
class_name ZombieElementalGargantuar

const CUTOUT := preload("res://shaders/my_shader/dark_backdrop_cutout.gdshader")
const WALK_RIG := preload("res://scripts/character/zombie/elemental_gargantuar_walk.gd")

@export var releases_fire := false
@onready var portrait: Sprite2D = $Body/ElementalPortrait
var death_ball_released := false
var despawning := false


func ready_norm() -> void:
	super()
	var height := 141.0
	setup_portrait(height)
	var gait := WALK_RIG.new()
	gait.name = "ElementalWalk"
	portrait.add_child(gait)
	var playback := $AnimationTree.get("parameters/StateMachine/playback") as AnimationNodeStateMachinePlayback
	gait.setup(portrait.texture, releases_fire, playback, art_anchor(), 1.0 / portrait.scale.y)
	portrait.texture = null


func ready_show() -> void:
	super()
	setup_portrait(112.0)


func setup_portrait(height: float) -> void:
	$Body/BodyCorrect.hide()
	portrait.texture = load("res://assets/image/ui/expedition/spawn_portraits/zombie_%02d.png" % zombie_type)
	var anchor := art_anchor()
	var top := 36.0 if releases_fire else 27.0
	portrait.scale = Vector2.ONE * (height / (anchor.y - top))
	portrait.offset = portrait.texture.get_size() * 0.5 - anchor
	portrait.position = Vector2(-10, -3)
	if releases_fire:
		portrait.material = fire_cutout()


# The supplied portraits have different transparent margins. Align the front soles to the lane.
func art_anchor() -> Vector2:
	return Vector2(portrait.texture.get_width() * 0.5, 1291.0 if releases_fire else 900.0)


static func fire_cutout() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CUTOUT
	return material


func update_speed_factor(value: float, factor: E_Influence_Speed_Factor) -> void:
	if not releases_fire and value < 1.0 and factor not in [
			E_Influence_Speed_Factor.InitRandomSpeed, E_Influence_Speed_Factor.HammerZombieSpeed]:
		return
	super(value, factor)


func be_ice_decelerate(duration: float) -> void:
	if releases_fire:
		super(duration)


func be_ice_freeze(duration: float, thaw_slow: float) -> void:
	if releases_fire:
		super(duration, thaw_slow)


func be_butter(duration: float = 4.0) -> void:
	if releases_fire:
		super(duration)


func immune_to_ash_source(source: int, fleeting := false) -> bool:
	return releases_fire and source > 0 and (source in RoguelikeRun.AshModifiers.ASH_PLANTS
		or "灰烬" in RoguelikeRun.plant_tags(source, not fleeting))


func be_bomb(damage: int, ash_visual := false, armor_factor := 1.0) -> void:
	if not releases_fire or not ash_visual:
		super(damage, ash_visual, armor_factor)


func character_death_disappear() -> void:
	despawning = true
	super()


func character_death() -> void:
	if not death_ball_released and not despawning and not is_hypno and is_instance_valid(Global.main_game):
		death_ball_released = true
		Global.main_game.zombie_manager.spawn_elemental_ball(lane, global_position, releases_fire)
	super()
	if is_instance_valid(portrait):
		portrait.create_tween().tween_property(portrait, "modulate:a", 0.0, 0.55)
