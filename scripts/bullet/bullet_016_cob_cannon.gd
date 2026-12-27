extends Bullet000Base
class_name Bullet016CobCannon

var target_global_pos :Vector2
var expedition_plant_power := 1.0
var expedition_source_type := CharacterRegistry.PlantType.P048CobCannon
var expedition_from_fleeting := false
var is_lob := false
var is_cherry_lob := false
var is_graft_mini := false
var graft_tracking_target: WeakRef
var graft_hit: Dictionary = {}
var lane := -1
var launch_offset := Vector2.ZERO
@onready var bomb_component: BombComponentNorm = %BombComponent
@onready var area_2d_bomb: Area2D = $BombComponent/Area2DBomb

func init_cannon(curr_target_global_pos:Vector2):
	self.target_global_pos = curr_target_global_pos
	z_index = 4000


func init_lob(start: Vector2, destination: Vector2, source_lane: int, source: int, cherry := false) -> void:
	init_cannon(destination)
	is_lob = true
	is_cherry_lob = cherry
	lane = source_lane
	launch_offset = start - destination
	expedition_source_type = source


func _ready() -> void:
	bullet_shadow.visible = false
	if is_lob:
		if is_cherry_lob:
			configure_cherry_lob()
		if is_graft_mini:
			body.scale *= 0.55
			area_2d_bomb.scale *= 0.50
			bomb_component.bomb_lane = 0
		play_lob()
		return
	var tween:Tween = get_tree().create_tween()
	tween.tween_property(body, ^"position:y", -1000, 0.8)
	await tween.finished

	await get_tree().create_timer(1, false).timeout
	if graft_tracking_target != null:
		var target := graft_tracking_target.get_ref() as Zombie000Base
		if is_instance_valid(target) and not target.is_death:
			target_global_pos = target.global_position
	global_position = target_global_pos
	bullet_shadow.visible = true
	await get_tree().create_timer(1, false).timeout

	align_explosion_on_roof()

	body.rotation_degrees = 90
	tween = get_tree().create_tween()
	tween.set_parallel()
	tween.tween_property(body, ^"position:y", 0, 1)
	tween.tween_property(bullet_shadow, ^"modulate:a", 1.5, 0.8)
	tween.tween_property(bullet_shadow, ^"scale", Vector2(3.5, 3), 0.8)
	await tween.finished
	explode()


func configure_cherry_lob() -> void:
	var scene: PackedScene = Global.character_registry.get_plant_info(CharacterRegistry.PlantType.P003CherryBomb,
		CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var cherry := scene.instantiate()
	var sprite := cherry.get_node("Body/BodyCorrect") as Node2D
	body.get_node("BulletBody").hide()
	move_cherry_art(sprite, body)
	sprite.position = Vector2(-43, -28)

	var original_bomb := cherry.get_node("BombComponent") as BombComponentNorm
	var effect := original_bomb.get_node("BombEffect") as BombEffectBase
	bomb_component.bomb_effect.queue_free()
	move_cherry_art(effect, bomb_component)
	bomb_component.bomb_effect = effect
	bomb_component.bomb_lane = original_bomb.bomb_lane
	bomb_component.bomb_value = original_bomb.bomb_value
	cherry.free()


func move_cherry_art(art: Node2D, parent: Node2D) -> void:
	art.owner = null
	for child in art.find_children("*", "", true, false):
		child.owner = null
	art.reparent(parent, false)


func play_lob() -> void:
	align_explosion_on_roof()
	var height := clampf(absf(launch_offset.x) * 0.15, 38.0, 92.0)
	var battle: CardSlotBattle = Global.main_game.card_manager.card_slot_battle
	if is_instance_valid(battle):
		var midpoint := get_viewport().get_canvas_transform() * (global_position + launch_offset * 0.5)
		var available_height := midpoint.y - battle.get_global_rect().end.y - 22.0
		height = minf(height, maxf(22.0, available_height))
	var duration := clampf(absf(launch_offset.x) / 550.0, 0.42, 0.85)
	var rest := body.position
	body.scale *= 0.56
	var animate_shell := func(progress: float):
		var y := -4.0 * height * progress * (1.0 - progress)
		body.position = rest + launch_offset.lerp(Vector2.ZERO, progress) + Vector2(0, y)
		body.rotation = (-launch_offset + Vector2(0, -4.0 * height * (1.0 - 2.0 * progress))).angle()
	animate_shell.call(0.0)
	var flight := create_tween()
	flight.tween_method(animate_shell, 0.0, 1.0, duration)
	await flight.finished
	explode()


func align_explosion_on_roof() -> void:
	if is_instance_valid(Global.main_game.main_game_slope):
		area_2d_bomb.position.y -= Global.main_game.main_game_slope.get_all_slope_y(global_position.x)


func explode() -> void:
	body.hide()
	bomb_component.bomb_once()
	queue_free()
