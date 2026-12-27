extends Node2D

const SUN_RAYS := preload("res://assets/reanim/Sun2.png")
const SUN_CENTER := preload("res://assets/reanim/Sun1.png")
const GREEN_GLOW := preload("res://assets/image/particles/glow_particle1.png")

var pulse := -1.0:
	set(value):
		pulse = value
		queue_redraw()
var paid_heal := false


func play(paid: bool) -> void:
	paid_heal = paid
	z_as_relative = false
	z_index = 739
	var animation := create_tween()
	if paid:
		var game: MainGameManager = Global.main_game
		var marker := game.marker_2d_sun_target_default
		var start := marker.global_position
		if is_instance_valid(game.marker_2d_sun_target):
			start = game.marker_2d_sun_target.global_position + game.camera_2d.global_position

		var sun := Sprite2D.new()
		sun.texture = SUN_RAYS
		sun.position = to_local(start)
		add_child(sun)
		var center := Sprite2D.new()
		center.texture = SUN_CENTER
		sun.add_child(center)
		var origin := sun.position
		var peak := origin * 0.53 + Vector2(0, -26)
		sun.scale = Vector2.ONE * 0.64
		animation.tween_property(sun, "position", peak, 0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		animation.parallel().tween_property(sun, "rotation", 0.62, 0.21)
		animation.tween_property(sun, "position", Vector2.ZERO, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		animation.parallel().tween_property(sun, "scale", Vector2.ONE * 0.26, 0.20)
		animation.tween_callback(sun.hide)
	animation.tween_property(self, "pulse", 1.0, 0.46 if paid else 0.35).from(0.0)
	animation.tween_callback(queue_free)


func _draw() -> void:
	if pulse < 0.0:
		return
	var alpha := (1.0 - smoothstep(0.35, 1.0, pulse)) * minf(pulse * 9.0, 1.0)
	var radius := lerpf(19.0, 45.0 if paid_heal else 34.0, pulse)
	var glow := Color(0.64, 1.0, 0.39, alpha * 0.55)
	draw_texture_rect(GREEN_GLOW, Rect2(Vector2.ONE * -radius, Vector2.ONE * radius * 2.0), false, glow)
	draw_arc(Vector2(0, 10), radius, 0.12, TAU - 0.12, 40, Color(0.78, 1.0, 0.54, alpha * 0.68), 2.0, true)
	var shadow := Color(0.20, 0.37, 0.12, alpha)
	var light := Color(0.88, 1.0, 0.63, alpha)
	for index in (5 if paid_heal else 3):
		var angle := (index + 0.5) * 2.40
		var at := Vector2(cos(angle) * radius * 0.80, sin(angle) * radius * 0.58 - 24.0 * pulse)
		var horizontal := Vector2(4.5, 0)
		var vertical := Vector2(0, 4.5)
		draw_line(at - horizontal, at + horizontal, shadow, 4.0, true)
		draw_line(at - vertical, at + vertical, shadow, 4.0, true)
		draw_line(at - horizontal, at + horizontal, light, 2.0, true)
		draw_line(at - vertical, at + vertical, light, 2.0, true)
