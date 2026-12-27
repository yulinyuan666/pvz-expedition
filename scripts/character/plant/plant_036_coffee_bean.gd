extends Plant000Base
class_name Plant036CoffeeBean

const AWAKE_PHASE_TIME := 0.5

var target_ref: WeakRef
var granted_speed := false


func ready_norm() -> void:
	super()
	var target := plant_cell.coffee_target()
	if target != null:
		target_ref = weakref(target)
		granted_speed = RoguelikeRun.UtilityModifiers.coffee_can_upgrade(target)
		if granted_speed:
			target.update_speed_factor(RoguelikeRun.UtilityModifiers.COFFEE_SPEED, E_Influence_Speed_Factor.ExpeditionCoffee)


## 唤醒植物
func awake_up_plant():
	if target_ref == null:
		return
	var target := target_ref.get_ref() as Plant000Base
	if not is_instance_valid(target) or target.is_death:
		return
	if target.is_sleeping or granted_speed or (is_instance_valid(target.click_wake_timer) and not target.click_wake_timer.is_stopped()):
		target.coffee_bean_awake_up(scaled_behavior_interval(AWAKE_PHASE_TIME))
