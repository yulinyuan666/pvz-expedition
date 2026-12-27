extends Plant000Base
class_name Plant020Tanglekelp

const SPLASH_DELAY := 0.3
const DIVE_TIME := 0.5

@onready var grap_component: GrapComponent = $GrapComponent
@onready var detect_component: DetectComponent = $DetectComponent


func ready_norm_signal_connect():
	super()
	detect_component.signal_can_attack.connect(start_grap_zombie)

## 开始攻击
func start_grap_zombie():
	grap_in_pool(detect_component.enemy_can_be_attacked)
	blink_component.disable_component(ComponentNormBase.E_IsEnableFactor.Attack)

## 拖入水中
func grap_in_pool(target_zombie:Zombie000Base):
	if not is_instance_valid(target_zombie) or grap_component.get_parent() != self:
		return
	RoguelikeRun.on_plant_ability(self)
	grap_component.activate_it_to_grap_zombie(target_zombie)
	await get_tree().create_timer(scaled_behavior_interval(SPLASH_DELAY), false).timeout
	# 水花
	var splash:Splash = SceneRegistry.SPLASH.instantiate()
	plant_cell.add_child(splash)
	splash.global_position = global_position + Vector2(0, 10)

	var tween:Tween = create_tween()
	tween.tween_property(self, "position", position + Vector2(0, 10), scaled_behavior_interval(DIVE_TIME))
	await tween.finished

	character_death()

