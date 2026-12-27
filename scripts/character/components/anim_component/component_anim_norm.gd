extends AnimComponentBase
class_name AnimComponentNorm
## 普通动画组件,使用AnimationTree的角色使用

const IdleAnimation = preload("res://scripts/character/components/anim_component/plant_idle_animation.gd")
var idle_parameters: Array[String] = []

@onready var animation_tree: AnimationTree = $"../AnimationTree"

## 连发动画的时长配置（x 为最短攻击间隔，y 为整段时长）。
@export var burst_timings: Dictionary[StringName, Vector2] = {}
var original_burst_speeds: Dictionary[StringName, float] = {}
var minimum_attack_cycle := 0.0

func _ready() -> void:
	animation_origin_speed = animation_tree.get("parameters/TimeScale/scale")
	for parameter in burst_timings:
		original_burst_speeds[parameter] = animation_tree.get(parameter)
	animation_tree.animation_finished.connect(_on_animation_finished)
	if owner is Plant000Base and owner.character_init_type == Character000Base.E_CharacterInitType.IsNorm and RoguelikeRun.in_battle():
		idle_parameters = IdleAnimation.install(animation_tree)

## 更新动画速度
func owner_update_speed(speed_factor_product:float):
	var speed := animation_origin_speed * speed_factor_product
	animation_tree.set("parameters/TimeScale/scale", speed)
	if not idle_parameters.is_empty() and speed_factor_product > 0.0:
		var idle_speed: float = owner.influence_speed_factors.get(Character000Base.E_Influence_Speed_Factor.InitRandomSpeed, 1.0)
		for parameter in idle_parameters:
			animation_tree.set(parameter, idle_speed / speed_factor_product)
	minimum_attack_cycle = 0.0
	if speed <= 0.0 or burst_timings.is_empty() or not RoguelikeRun.in_battle():
		return
	for parameter in burst_timings:
		var timing := burst_timings[parameter]
		var max_burst_speed := timing.x / (RoguelikeRun.Rules.MIN_BEHAVIOR_INTERVAL * speed)
		var burst_speed := minf(original_burst_speeds[parameter], max_burst_speed)
		animation_tree.set(parameter, burst_speed)
		if burst_speed < original_burst_speeds[parameter]:
			# The next volley must not restart an animation with shots still pending.
			minimum_attack_cycle = maxf(minimum_attack_cycle, timing.y / (speed * burst_speed))

## 更新动画速度(动画播放速度)
func update_anim_speed_scale(speed_scale:float):
	animation_tree.set("parameters/TimeScale/scale", speed_scale)

## 停止动画
func stop_anim():
	animation_tree.active = false
