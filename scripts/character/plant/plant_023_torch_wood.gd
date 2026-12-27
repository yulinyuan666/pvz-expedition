extends Plant000Base
class_name Plant023TorchWood

## 当前升级的子弹
var curr_bullet_up :Array[Bullet000Base] = []
const BLUE_FLAME = preload("res://scripts/roguelike/blue_flame.tres")
const NeonFireAura = preload("res://scripts/roguelike/neon_fire_aura.gd")
## 子弹根节点
var bullets:Node2D

## 子弹升级数据
const bullet_upgrade_data = {
	BulletRegistry.BulletType.Bullet001Pea: BulletRegistry.BulletType.Bullet006PeaFire,
	BulletRegistry.BulletType.Bullet002PeaSnow: BulletRegistry.BulletType.Bullet001Pea,
}

func ready_norm() -> void:
	super()
	var main_game:MainGameManager = get_tree().current_scene
	bullets = main_game.bullets
	refresh_flame()


func refresh_flame() -> void:
	if not RoguelikeRun.has_battle_modifier("rainbow_blue_torch"):
		return
	var flame: Sprite2D = $Body/BodyCorrect/Torchwood_fire1
	if flame.material == BLUE_FLAME:
		return
	flame.material = BLUE_FLAME
	NeonFireAura.attach(flame.get_parent(), Vector2(88.0, 96.0), flame.position + Vector2(21.0, 9.0))

## 子弹进入升级区域
func _on_area_2d_up_bullet_area_entered(area: Area2D) -> void:
	var bullet := area.owner as Bullet000NormBase
	if is_instance_valid(bullet) and not bullet.is_queued_for_deletion() and bullet.is_can_up and bullet_upgrade_data.has(bullet.bullet_type):
		_up_bullet(bullet)

## 子弹离开当前区域
func _on_area_2d_up_bullet_area_exited(area: Area2D) -> void:
	var bullet:Bullet000Base = area.owner
	if bullet in curr_bullet_up:
		curr_bullet_up.erase(bullet)

## 升级子弹
func _up_bullet(curr_bullet: Bullet000NormBase):
	if curr_bullet not in curr_bullet_up:
		var blue := RoguelikeRun.has_battle_modifier("rainbow_blue_torch")
		var type: int = BulletRegistry.BulletType.Bullet006PeaFire if blue else bullet_upgrade_data[curr_bullet.bullet_type]
		var bullet_scene: PackedScene = Global.bullet_registry.get_bullet_scenes(type)
		var bullet_up: Bullet000NormBase = bullet_scene.instantiate()
		bullet_up.init_bullet(curr_bullet.get_bullet_paras())
		if blue:
			(bullet_up as Bullet006PeaFire).enable_blue_flame(curr_bullet.attack_value)
		curr_bullet_up.append(bullet_up)
		bullets.call_deferred("add_child", bullet_up)
		curr_bullet.queue_free()
