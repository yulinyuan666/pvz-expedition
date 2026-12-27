extends Plant000Base
class_name Plant028Blover

## 三叶草吹的时间
@export var blover_time:float = 2.0

var is_blow_away_once:=false

func ready_norm():
	super()
	var lifetime := Timer.new()
	lifetime.one_shot = true
	add_child(lifetime)
	lifetime.timeout.connect(func(): hp_component.Hp_loss_death())
	lifetime.start(scaled_behavior_interval(blover_time))
	if RoguelikeRun.in_battle():
		signal_update_speed.connect(func(_speed: float):
			if not lifetime.is_stopped():
				update_behavior_timer(lifetime, blover_time, behavior_speed())
		)

## 吹散迷雾
func blow_away_fog():
	if is_blow_away_once:
		return
	is_blow_away_once = true
	RoguelikeRun.on_plant_ability(self)
	if is_instance_valid(Global.main_game.background_manager.fog):
		Global.main_game.background_manager.fog.be_flow_away()

	EventBus.push_event("blover_blow_away_in_sky_zombie")

