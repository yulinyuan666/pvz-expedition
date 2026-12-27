extends AttackComponentBase
## 发射子弹攻击行为基础组件
class_name AttackComponentBulletBase

const STARBURST_COUNT := 60

@onready var animation_tree: AnimationTree = $"../AnimationTree"
## 冷却时间计时器
@onready var bullet_attack_cd_timer: Timer = $BulletAttackCdTimer

## 用检测组件对应的值赋值，仙人掌会修改值更新子弹属性
## 当前发射子弹可以攻击的敌人状态
##("1 正常", "2 悬浮", "4 地刺", "8 低矮")
var can_attack_plant_status:int = 1
##("1 正常", "2 跳跃", "4 水下", "8 空中", "16 地下")
var can_attack_zombie_status:int = 1
## 是否使用行属性进行攻击判断
var is_lane:=true

## 攻击参数,动画攻击一次的参数
@export var attack_para:StringName= &"parameters/OneShot/request"
### TODO:子弹攻击伤害(为正数时可以给子弹赋值,默认为子弹攻击力)
#@export var attack_value_bullet:int = -1
@export var attack_cd:float = 1.5
## 攻击子弹类型
@export var attack_bullet_type:BulletRegistry.BulletType = BulletRegistry.BulletType.Bullet001Pea
## 子弹生产位置
@export var markers_2d_bullet: Array[Marker2D]
@export_group("发射子弹音效")
## 攻击音效名字（发射子弹）
@export var attack_sfx:StringName = &"Throw"

## 发射一次子弹信号
signal signal_shoot_bullet

## 主游戏场景子弹父节点
var bullets: Node2D
var graft_first_shot := true
var graft_tracking := false
var extra_star_volleys := 0
func _ready() -> void:
	super()
	bullet_attack_cd_timer.wait_time = attack_cd
	if is_instance_valid(Global.main_game):
		bullets = Global.main_game.bullets
	## 用检测组件对应的值赋值，仙人掌会修改值更新子弹属性
	can_attack_plant_status = detect_component.can_attack_plant_status
	##("1 正常", "2 跳跃", "4 水下", "8 空中", "16 地下")
	can_attack_zombie_status = detect_component.can_attack_zombie_status
	## 是否使用行属性进行攻击判断
	is_lane = detect_component.is_lane


func enable_graft_tracking() -> void:
	graft_tracking = true
	if self is AttackComponentBulletTrack:
		return
	var global_detection: DetectComponent = Global.main_game.detect_component_global
	var signal_on := update_is_attack_factors.bind(true, E_IsAttackFactors.RayEnemy)
	var signal_off := update_is_attack_factors.bind(false, E_IsAttackFactors.RayEnemy)
	if detect_component.signal_can_attack.is_connected(signal_on):
		detect_component.signal_can_attack.disconnect(signal_on)
		detect_component.signal_not_can_attack.disconnect(signal_off)
	global_detection.signal_can_attack.connect(signal_on)
	global_detection.signal_not_can_attack.connect(signal_off)
	global_detection.enable_component(ComponentNormBase.E_IsEnableFactor.Global)
	if is_instance_valid(ExpeditionGraftCombat.tracking_target(owner.global_position, can_attack_zombie_status)):
		signal_on.call()


## 角色速度修改
func owner_update_speed(speed_product:float):
	var base_interval := attack_cd
	var anim := owner.anim_component as AnimComponentNorm
	if anim != null:
		base_interval = maxf(base_interval, anim.minimum_attack_cycle * speed_product)
	Plant000Base.update_behavior_timer(bullet_attack_cd_timer, base_interval, speed_product)

## 开始攻击
func attack_start():
	super()
	## 先随机等待一段时间调用一次攻击
	await get_tree().create_timer(randf_range(0, bullet_attack_cd_timer.wait_time/3)).timeout
	if is_attack_res:
		## 首次攻击还未使用计时器循环攻击
		if bullet_attack_cd_timer.is_stopped():
			_on_bullet_attack_cd_timer_timeout()
			bullet_attack_cd_timer.start()
	## 等待一段时间后可能为非攻击状态
	else:
		attack_end()

## 结束攻击
func attack_end():
	super()
	bullet_attack_cd_timer.stop()
	set_cancel_attack()


## 攻击间隔后触发执行攻击
func _on_bullet_attack_cd_timer_timeout() -> void:
	graft_first_shot = true
	# 在这里调用实际攻击逻辑
	animation_tree.set(attack_para, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func set_cancel_attack():
	#animation_tree.set(attack_para, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	pass

## 发射子弹（动画调用）
func _shoot_bullet():
	signal_shoot_bullet.emit()
	for i in markers_2d_bullet.size():
		launch_projectile(attack_bullet_type, i)
		play_throw_sfx()
	if extra_star_volleys > 0:
		launch_extra_stars()
	if owner is Plant000Base:
		RoguelikeRun.CombatModifiers.on_shot(owner)


func launch_extra_stars() -> void:
	for volley in extra_star_volleys:
		await get_tree().create_timer(0.10, false).timeout
		if owner.is_death or not RoguelikeRun.battle_actions_running():
			return
		for i in markers_2d_bullet.size():
			launch_projectile(attack_bullet_type, i)


func launch_projectile(type: BulletRegistry.BulletType, marker_index: int, offset := Vector2.ZERO) -> void:
	var origin := markers_2d_bullet[marker_index].global_position + offset
	var direction: Vector2 = detect_component.ray_area_direction[marker_index]
	add_native_bullet(type, get_bullet_paras(origin, direction))


func add_native_bullet(type: int, params: Dictionary) -> Bullet000NormBase:
	var bullet: Bullet000NormBase
	if owner is Plant000Base and is_instance_valid(owner.graft_combat):
		var first := graft_first_shot
		graft_first_shot = false
		bullet = owner.graft_combat.native_projectile(type, params, first)
	else:
		bullet = Global.bullet_registry.get_bullet_scenes(type).instantiate() as Bullet000NormBase
		bullet.init_bullet(params)
		bullets.add_child(bullet)
	if is_instance_valid(bullet) and owner is Plant014ScaredyShroom and type == BulletRegistry.BulletType.Bullet004Fume:
		bullet.max_distance = 2000.0
	return bullet

func get_bullet_paras(marker_2d_bullet_glo_pos:Vector2, ray_direction:Vector2) -> Dictionary[Bullet000NormBase.E_InitParasAttr,Variant]:
	return {
		Bullet000NormBase.E_InitParasAttr.IsActivateLane : is_lane,
		Bullet000NormBase.E_InitParasAttr.BulletLane : owner.lane,
		Bullet000NormBase.E_InitParasAttr.Position : bullets.to_local(marker_2d_bullet_glo_pos),
		Bullet000NormBase.E_InitParasAttr.Direction : ray_direction,
		Bullet000NormBase.E_InitParasAttr.CanAttackPlantState : can_attack_plant_status,
		Bullet000NormBase.E_InitParasAttr.CanAttackZombieState : can_attack_zombie_status,
		Bullet000NormBase.E_InitParasAttr.PlantPower : RoguelikeRun.CombatModifiers.plant_attack_factor(owner) if owner is Plant000Base else 1.0,
		Bullet000NormBase.E_InitParasAttr.SourcePlant : owner.plant_type if owner is Plant000Base else 0,
		Bullet000NormBase.E_InitParasAttr.SourceWasFleeting : owner is Plant000Base and owner.is_from_fleeting_card,
	}


func _shoot_bonus_bullet() -> void:
	if RoguelikeRun.has_battle_modifier("shooter_gatling"):
		_shoot_bullet()


func launch_starburst() -> void:
	launch_starburst_round(0.0)
	await get_tree().create_timer(0.18, false).timeout
	if RoguelikeRun.battle_actions_running():
		launch_starburst_round(0.5)


func launch_starburst_round(phase: float, count := STARBURST_COUNT) -> void:
	var origin := markers_2d_bullet[0].global_position
	var star_scene: PackedScene = Global.bullet_registry.get_bullet_scenes(BulletRegistry.BulletType.Bullet008Star)
	var parameters := get_bullet_paras(origin, Vector2.RIGHT)
	parameters[Bullet000NormBase.E_InitParasAttr.IsActivateLane] = false
	for i in count:
		var bullet: Bullet000Base = star_scene.instantiate()
		parameters[Bullet000NormBase.E_InitParasAttr.Direction] = Vector2.RIGHT.rotated(TAU * (i + phase) / count)
		bullet.init_bullet(parameters)
		bullets.add_child(bullet)
	play_throw_sfx()

func play_throw_sfx():
	## 播放音效
	SoundManager.play_character_SFX(attack_sfx)
