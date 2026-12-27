extends AttackComponentBulletBase
class_name AttackComponentBulletCactus

var is_rise:= false

func _ready() -> void:
	super()
	can_attack_zombie_status = 1

## 攻击间隔后触发执行攻击
func _on_bullet_attack_cd_timer_timeout() -> void:
	graft_first_shot = true
	if is_rise:
		animation_tree.set("parameters/StateMachine/BlendTree 2/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	else:
		animation_tree.set("parameters/StateMachine/BlendTree/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func get_bullet_paras(marker_position: Vector2, ray_direction: Vector2) -> Dictionary[Bullet000NormBase.E_InitParasAttr, Variant]:
	var unscaled_position := marker_position
	if not is_equal_approx(owner.stack_size, 1.0):
		var plant_body: Node2D = owner.body
		unscaled_position = plant_body.to_global(plant_body.to_local(marker_position) / owner.stack_size)
	var bullet_params := super(unscaled_position, ray_direction)
	bullet_params[Bullet000NormBase.E_InitParasAttr.VisualLaunchOffset] = marker_position - unscaled_position
	return bullet_params


func set_cancel_attack():
	animation_tree.set("parameters/StateMachine/BlendTree/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	animation_tree.set("parameters/StateMachine/BlendTree 2/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)

## 当仙人掌起落时
func on_cactus_update_is_rise(value:bool):
	is_rise = value

func update_bullet_can_attack_zombie_status(value:bool):
	if value:
		can_attack_zombie_status = 8
	else:
		can_attack_zombie_status = ~8
	print(can_attack_zombie_status)
