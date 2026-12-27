extends Plant000Base
class_name Plant030StarFruit

const ATTACKS_PER_STARBURST := 4
const ATTACK_STARBURST_COUNT := 30

var attacks_since_starburst := 0

@onready var attack_component: AttackComponentBulletBase = $AttackComponent


## 初始化正常出战角色信号连接
func ready_norm_signal_connect():
	super()
	signal_update_speed.connect(attack_component.owner_update_speed)
	attack_component.signal_shoot_bullet.connect(count_starburst_attack)


func ready_norm() -> void:
	super()
	if RoguelikeRun.has_battle_modifier("shooter_star"):
		RoguelikeRun.SunPlantModifiers.start_plant_timer(self, "StarFruitGrowth", 60, grow_star, false)


func count_starburst_attack() -> void:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.has_battle_modifier("shooter_star_cycle"):
		return
	attacks_since_starburst += 1
	if attacks_since_starburst == ATTACKS_PER_STARBURST:
		attacks_since_starburst = 0
		attack_component.launch_starburst_round(0.0, ATTACK_STARBURST_COUNT)


func grow_star() -> void:
	if is_death or not RoguelikeRun.battle_actions_running():
		return
	body.set_resting_scale(body.resting_scale() * 1.15)
	attack_component.extra_star_volleys += 1
	SoundManager.play_plant_growth_sfx()
