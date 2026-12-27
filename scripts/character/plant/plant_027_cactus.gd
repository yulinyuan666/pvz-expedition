extends Plant000Base
class_name Plant027Cactus

const HEIGHT_PER_STACK := 0.30
const MAX_STACKS := 4
const SPEED_PER_STACK := 0.20

var stack_count := 0
var growth_tween: Tween
var stack_size := 1.0:
	set(value):
		stack_size = value
		crown.position = crown_base_position * Vector2(1.0, value)
		crown.scale = crown_base_scale * Vector2(1.0, value)

@onready var crown: Node2D = $Body/BodyCorrect
@onready var crown_base_position: Vector2 = crown.position
@onready var crown_base_scale: Vector2 = crown.scale

@export_group("动画状态")
@export var is_rise:= false
@onready var attack_component: AttackComponentBulletCactus = $AttackComponent


## 初始化正常出战角色信号连接
func ready_norm_signal_connect():
	super()
	signal_update_speed.connect(attack_component.owner_update_speed)

	attack_component.signal_change_is_attack.connect(
		## 可以攻击时禁用眨眼
		func(_value):
			is_rise = attack_component.detect_component.judge_zombie_in_sky()
			attack_component.on_cactus_update_is_rise(is_rise)
	)


func can_add_stack() -> bool:
	return stack_count < MAX_STACKS and not is_death and not is_queued_for_deletion()


func add_stack() -> bool:
	if not RoguelikeRun.has_battle_modifier("cactus_stack") or not can_add_stack():
		return false
	set_stack_count(stack_count + 1, true)
	var effect: PlantStartEffect = SceneRegistry.PLANT_START_EFFECT.instantiate()
	effect.is_growth = true
	body.add_child(effect)
	return true


func set_stack_count(value: int, animated := false) -> void:
	stack_count = clampi(value, 0, MAX_STACKS)
	var size := size_for_stack(stack_count)
	if growth_tween != null:
		growth_tween.kill()
	if animated:
		growth_tween = create_tween()
		growth_tween.tween_property(self, "stack_size", size, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		stack_size = size
	update_speed_factor(1.0 + stack_count * SPEED_PER_STACK, E_Influence_Speed_Factor.CactusStack)


static func size_for_stack(layers: int) -> float:
	return 1.0 + HEIGHT_PER_STACK * clampi(layers, 0, MAX_STACKS)


func gat_save_game_data_plant() -> Dictionary:
	var data := super()
	if stack_count > 0:
		data["stack_count"] = stack_count
		data["paid_sun"] = get_meta("roguelike_paid_sun", 0)
	return data


func load_game_data_plant(data: Dictionary) -> void:
	super(data)
	if RoguelikeRun.has_battle_modifier("cactus_stack") and int(data.get("stack_count", 0)) > 0:
		set_stack_count(data["stack_count"])
		set_meta("roguelike_paid_sun", maxi(0, int(data.get("paid_sun", 0))))


## 起落动画开始，设置不能攻击
func anim_rise_start():
	attack_component.update_is_attack_factors(false, AttackComponentBase.E_IsAttackFactors.Anim)


## 起落动画结束，设置可以攻击
func anim_rise_end():
	attack_component.update_is_attack_factors(true, AttackComponentBase.E_IsAttackFactors.Anim)
	attack_component.update_bullet_can_attack_zombie_status(is_rise)
