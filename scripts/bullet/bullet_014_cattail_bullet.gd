extends Bullet000TrackBase

const SUN_CORE := preload("res://assets/reanim/Sun1.png")
const SUN_RAYS := preload("res://assets/reanim/Sun2.png")
const SUN_VALUE := 15

var is_sun_shot := false


func _ready() -> void:
	super()
	is_sun_shot = RoguelikeRun.battle_actions_running() and RoguelikeRun.layer_count("cattail_sun_shot") > 0
	if not is_sun_shot:
		return
	var sprite: Sprite2D = $Body/BulletBody
	sprite.texture = SUN_CORE
	sprite.scale = Vector2.ONE * 0.42
	var rays := Sprite2D.new()
	rays.texture = SUN_RAYS
	rays.scale = Vector2.ONE * 0.52
	rays.show_behind_parent = true
	body.add_child(rays)


func _attack_zombie(zombie: Zombie000Base) -> void:
	if is_sun_shot and not zombie.is_death and RoguelikeRun.battle_actions_running():
		RoguelikeRun.spawn_sun_drops([SUN_VALUE], global_position, false)
	super(zombie)
