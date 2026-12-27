extends Plant000Base
class_name Plant039MariGold

const SILVER_DROP_DELAY := 12.5
const SILVER_LIMIT := 100
var silver_interval := SILVER_DROP_DELAY
var silver_produced := 0

@onready var silver_coin_timer: Timer = $SilverCoinTimer
@onready var coin_spawn: Marker2D = $Body/Marker2DCreateCoin


func ready_norm_signal_connect() -> void:
	super()
	signal_update_speed.connect(update_silver_speed)


func ready_norm() -> void:
	super()
	start_silver_interval()


func start_silver_interval() -> void:
	silver_interval = randf_range(10.0, 15.0)
	silver_coin_timer.start(maxf(0.1, silver_interval / behavior_speed()) if RoguelikeRun.in_battle() else silver_interval)


func update_silver_speed(_speed: float) -> void:
	if RoguelikeRun.in_battle() and silver_produced < SILVER_LIMIT:
		update_behavior_timer(silver_coin_timer, silver_interval, behavior_speed())


func _on_silver_coin_timer_timeout() -> void:
	if is_death or (RoguelikeRun.in_battle() and (RoguelikeRun.reward_waiting or RoguelikeRun.ending)):
		return
	var amount := mini(3, SILVER_LIMIT - silver_produced)
	if amount <= 0:
		return
	silver_produced += amount
	RoguelikeRun.drop_silver(coin_spawn.global_position, amount)
	if silver_produced < SILVER_LIMIT:
		start_silver_interval()


func gat_save_game_data_plant() -> Dictionary:
	var data := super()
	data["silver_drop_time_left"] = silver_coin_timer.time_left
	data["silver_base_interval"] = silver_interval
	data["silver_produced"] = silver_produced
	return data


func load_game_data_plant(data: Dictionary) -> void:
	super(data)
	silver_produced = clampi(int(data.get("silver_produced", 0)), 0, SILVER_LIMIT)
	if silver_produced >= SILVER_LIMIT:
		silver_coin_timer.stop()
		return
	var remaining := float(data.get("silver_drop_time_left", SILVER_DROP_DELAY))
	silver_interval = float(data.get("silver_base_interval", SILVER_DROP_DELAY))
	var interval := maxf(0.1, silver_interval / behavior_speed()) if RoguelikeRun.in_battle() else silver_interval
	silver_coin_timer.start(maxf(0.001, remaining))
	silver_coin_timer.wait_time = interval
