extends BulletLinear000Base
class_name BulletLinear007Cactus

var visual_launch_offset := Vector2.ZERO
var pierces_enemies := false
var hit_targets: Dictionary[int, bool] = {}


func init_bullet(bullet_paras: Dictionary) -> void:
	super(bullet_paras)
	visual_launch_offset = bullet_paras.get(E_InitParasAttr.VisualLaunchOffset, Vector2.ZERO)
	pierces_enemies = expedition_source_plant == CharacterRegistry.PlantType.P027Cactus \
		and RoguelikeRun.has_battle_modifier("shooter_cactus_pierce")
	if pierces_enemies:
		max_attack_num = -1
		bullet_mode = BulletRegistry.AttackMode.Penetration


func attack_once(enemy: Character000Base) -> void:
	if pierces_enemies:
		if enemy == null:
			queue_free()
			return
		var target_id := enemy.get_instance_id()
		if enemy.is_death or hit_targets.has(target_id):
			return
		hit_targets[target_id] = true
	super(enemy)


func _ready() -> void:
	super()
	if not visual_launch_offset.is_zero_approx():
		var rest := body.position
		body.position += visual_launch_offset
		create_tween().tween_property(body, "position", rest, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	## 如果是空中子弹
	if can_attack_zombie_status & 8:
		bullet_shadow.position.y = 100

