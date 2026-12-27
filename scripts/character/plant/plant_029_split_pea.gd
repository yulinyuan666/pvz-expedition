extends Plant000Base
class_name Plant029SplitPea

@onready var attack_component: AttackComponentBulletBase = $AttackComponent


## 初始化正常出战角色信号连接
func ready_norm_signal_connect():
	super()
	signal_update_speed.connect(attack_component.owner_update_speed)


func ready_norm() -> void:
	super()
	refresh_split_speed()


func refresh_split_speed() -> void:
	if RoguelikeRun.has_battle_modifier("rainbow_split_pea"):
		update_speed_factor(1.5, E_Influence_Speed_Factor.RainbowSplitPea)
		attack_component.detect_component.all_ray_area[0].set_deferred("monitoring", false)
