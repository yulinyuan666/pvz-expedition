extends Node2D
class_name Sun

@export var sun_value := 25

## 阳光存在时间
@export var exist_time:float = 10.0
var is_natural_drop := false
var payout_resolved := false
var collected := false  # 是否已被点击收集
## 生产阳光移动的tween
var spawn_sun_tween:Tween

func _ready() -> void:
	_sun_scale(sun_value)
	## 启动一个10秒定时器
	await get_tree().create_timer(exist_time, false).timeout

	# 如果还没被点击收集，自动销毁
	if not collected and is_instance_valid(self):
		_start_fade_out()

func init_sun(curr_sun_value:int, pos:Vector2):
	sun_value = curr_sun_value
	position = pos

func _sun_scale(new_sun_value:int):
	var new_scale = new_sun_value/25.0
	scale = Vector2(new_scale,new_scale)


func play_value_drop(landing_offset: Vector2, auto_collect: bool, already_credited := false) -> void:
	payout_resolved = auto_collect
	if already_credited:
		collected = true
		$Button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var token_scale := maxf(scale.x, 0.5)
	if already_credited:
		token_scale = minf(token_scale, 1.0)
	var rest_scale := Vector2.ONE * token_scale

	var origin := position
	var crest := origin + Vector2(landing_offset.x * 0.6, -35)
	scale = rest_scale * 0.55
	spawn_sun_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	spawn_sun_tween.tween_property(self, "position", crest, 0.18).set_ease(Tween.EASE_OUT)
	spawn_sun_tween.parallel().tween_property(self, "scale", rest_scale, 0.18)
	spawn_sun_tween.tween_property(self, "position", origin + landing_offset, 0.24).set_ease(Tween.EASE_IN)
	spawn_sun_tween.tween_interval(0.25)
	if already_credited:
		spawn_sun_tween.finished.connect(fly_to_sun_counter)
	else:
		spawn_sun_tween.finished.connect(collect if auto_collect else on_sun_tween_finished)


func _on_button_pressed() -> void:
	collect(true)

func collect(mouse_pickup := false) -> void:
	if collected:
		return
	collected = true
	if spawn_sun_tween:
		spawn_sun_tween.kill()

	if is_instance_valid(Global.main_game):
		if payout_resolved:
			Global.main_game.card_manager.card_slot_battle.sun_value += sun_value
		else:
			EventBus.push_event("add_sun_value", [sun_value])
		if mouse_pickup and is_natural_drop and RoguelikeRun.in_battle():
			RoguelikeRun.on_clicked_sky_sun()

	fly_to_sun_counter()


func fly_to_sun_counter() -> void:
	var target_position := Vector2.ZERO
	var game: MainGameManager = Global.main_game
	if is_instance_valid(game):
		if is_instance_valid(game.marker_2d_sun_target):
			target_position = game.marker_2d_sun_target.global_position + game.camera_2d.global_position
		else:
			target_position = game.marker_2d_sun_target_default.global_position
	SoundManager.play_other_SFX("points")
	var tween:Tween = get_tree().create_tween()
	# 将节点从当前位置移动到(100, 200)，耗时0.5秒
	tween.tween_property(self, "global_position", target_position, 0.3).set_ease(Tween.EASE_OUT)
	$Button.queue_free()
	await tween.finished
	## 到达位置，变透明
	tween = create_tween()
	tween.set_parallel()
	tween.tween_property(self, "modulate:a", 0, 0.5)
	await tween.finished
	queue_free()


func _start_fade_out() -> void:
	var tween = get_tree().create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 1.0)  # 🌫️ 1秒淡出
	tween.finished.connect(func():
		if not collected and is_instance_valid(self):
			self.queue_free()
	)

func on_sun_tween_finished():
	if Global.config_service.auto_collect_sun:
		collect()
