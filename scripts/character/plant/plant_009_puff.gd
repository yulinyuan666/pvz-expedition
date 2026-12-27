extends Plant000Base
class_name Plant009Puff

@onready var attack_component: AttackComponentBulletBase = $AttackComponent


func ready_norm() -> void:
	super()
	if not is_from_fleeting_card and RoguelikeRun.has_battle_modifier("fleeting_puff_entry") \
			and RoguelikeRun.rng.randf() < 0.50:
		RoguelikeRun.drop_random_fleeting_card(plant_cell)


## 初始化正常出战角色信号连接
func ready_norm_signal_connect():
	super()
	signal_update_speed.connect(attack_component.owner_update_speed)
