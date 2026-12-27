extends ComponentNormBase
class_name MagnetComponent

## 当前持有铁器容器
@export var curr_iron_container: Node2D
@onready var attack_cd_timer: Timer = $AttackCdTimer
@onready var area_2d: Area2D = $Area2D

const DEFAULT_DIGEST_TIME := 30.0
## 消化铁器的时间
@export var attack_cd := DEFAULT_DIGEST_TIME

## 当前持有铁器
var curr_iron : Node2D
## 是否已攻击
var is_attack_cd:=false
var uses_battlefield_range := false

## 开始攻击
signal signal_attack_start
## 攻击完毕(冷却完成)
signal signal_attack_cd_end

func _ready() -> void:
	super()
	attack_cd_timer.wait_time = attack_cd

## 启用组件
func enable_component(is_enable_factor:E_IsEnableFactor):
	super(is_enable_factor)
	if is_enabling:
		for area in area_2d.get_overlapping_areas():
			_on_area_2d_area_entered(area)

func enable_battlefield_range() -> void:
	if uses_battlefield_range:
		return
	uses_battlefield_range = true
	get_viewport().size_changed.connect(update_battlefield_range)
	update_battlefield_range()


func update_battlefield_range() -> void:
	var hitbox := area_2d.get_node("CollisionShape2D") as CollisionShape2D
	var viewport_rect := get_viewport_rect()
	var rectangle := RectangleShape2D.new()
	rectangle.size = viewport_rect.size
	hitbox.rotation = 0.0
	hitbox.global_position = get_canvas_transform().affine_inverse() * viewport_rect.get_center()
	hitbox.shape = rectangle


## Claim the iron before removing it so only one magnet can receive it.
static func pull_iron(target: Node, destination: Node2D, flight_time: float) -> Node2D:
	var iron_node: IronNode
	if target is Zombie000Base and not target.is_death and target.iron_type != Zombie000Base.IronType.Null:
		iron_node = target.iron_node
	elif target is Ladder and not target.is_queued_for_deletion():
		iron_node = target.iron_node
	if not is_instance_valid(iron_node) or iron_node.is_be_magnet:
		return null

	iron_node.is_be_magnet = true
	var origin := iron_node.global_position
	iron_node.preprocessing_be_magnet()
	var pulled_iron := iron_node.duplicate() as Node2D
	destination.add_child(pulled_iron)
	pulled_iron.global_position = origin
	pulled_iron.show()
	var tween := pulled_iron.create_tween()
	tween.tween_property(pulled_iron, "position", Vector2.ZERO, flight_time)

	if target is Zombie000Base:
		target.be_magnet_iron()
	else:
		target.ladder_death()
	return pulled_iron

## 消化铁器完成
func _on_attack_cd_timer_timeout() -> void:
	signal_attack_cd_end.emit()
	is_attack_cd = false
	curr_iron.queue_free()
	for area in area_2d.get_overlapping_areas():
		_on_area_2d_area_entered(area)

## 有僵尸或梯子进入吸铁范围
func _on_area_2d_area_entered(area: Area2D) -> void:
	if not is_enabling or is_attack_cd:
		return
	curr_iron = pull_iron(area.owner, curr_iron_container, 0.5)
	if curr_iron == null:
		return
	SoundManager.play_character_SFX("magnetshroom")
	is_attack_cd = true
	signal_attack_start.emit()
	attack_cd_timer.start()

## 角色速度修改
func owner_update_speed(speed_product:float):
	Plant000Base.update_behavior_timer(attack_cd_timer, attack_cd, speed_product)
