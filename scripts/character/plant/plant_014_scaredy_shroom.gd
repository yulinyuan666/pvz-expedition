extends Plant000Base
class_name Plant014ScaredyShroom

@onready var scaredy_component: ScaredyComponent = $ScaredyComponent

@export_group("动画状态")
@export var is_scared := false

@onready var attack_component: AttackComponentBulletBase = $AttackComponent



func ready_norm_signal_connect():
	super()
	scaredy_component.signal_scaredy_start.connect(change_is_scared.bind(true))
	scaredy_component.signal_scaredy_end.connect(change_is_scared.bind(false))

	signal_update_speed.connect(attack_component.owner_update_speed)

## 害怕组件信号发射改变植物害怕状态
func change_is_scared(curr_is_scared:bool):
	if is_scared == curr_is_scared:
		return
	is_scared = curr_is_scared
	for component: ComponentNormBase in scaredy_component.scaredy_influence_components:
		component.change_is_enabling(not is_scared, ComponentNormBase.E_IsEnableFactor.Scaredy)
	if RoguelikeRun.in_battle():
		if is_scared:
			add_to_group("expedition_scaredy")
		else:
			remove_from_group("expedition_scaredy")
		if RoguelikeRun.has_battle_modifier("mushroom_scaredy_aura"):
			RoguelikeRun.CombatModifiers.refresh_plants.call_deferred()
