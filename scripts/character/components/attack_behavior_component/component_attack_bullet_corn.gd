extends AttackComponentBulletPultBase
class_name AttackComponentBulletCorn
## 玉米投手攻击行为组件

## 投射黄油的概率
@export_range(0,1,0.01) var p_butter:float = 0.5
## body中的黄油节点
@export var sprite_2d_butter_in_body:Sprite2D


## 随机选择黄油子弹或玉米子弹,攻击动画开始时调用
func random_choose_butter_or_corn():
	attack_bullet_type = projectile_for_roll(randf())
	sprite_2d_butter_in_body.visible = attack_bullet_type == BulletRegistry.BulletType.Bullet011Butter


func projectile_for_roll(roll: float) -> BulletRegistry.BulletType:
	var butter: float = RoguelikeRun.ash_modifiers.butter_chance(p_butter)
	if roll < butter:
		return BulletRegistry.BulletType.Bullet011Butter
	if RoguelikeRun.has_battle_modifier("ash_corn_shell") and roll < butter + RoguelikeRun.AshModifiers.CORN_SHELL_CHANCE:
		return BulletRegistry.BulletType.Bullet016CobCannon
	return BulletRegistry.BulletType.Bullet010Corn


func _shoot_bullet():
	if attack_bullet_type == BulletRegistry.BulletType.Bullet016CobCannon:
		launch_expedition_lob()
	else:
		super()
	sprite_2d_butter_in_body.visible = false

