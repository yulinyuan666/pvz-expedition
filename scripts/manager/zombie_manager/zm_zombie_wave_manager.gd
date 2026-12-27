extends Node
## 僵尸波次管理器
class_name ZombieWaveManager

const FINAL_FLAGS_MUSIC := preload("res://assets/audio/BGM/boss.mp3")
var final_music_started := false
var music_before_final_flags: AudioStream
var music_before_final_flags_position := 0.0

#region 波次管理器参数
## 是否有墓碑,即墓碑是否生成僵尸
var is_have_tombston := false
var tombstone_spawns_pending := false
## 一轮游戏最大波次
var max_wave_one_round :int
#endregion

## 波次刷新管理器
@onready var zombie_wave_refresh_manager: ZombieWaveRefreshManager = $ZombieWaveRefreshManager
## 波次创建管理器
@onready var zombie_wave_create_manager: ZombieWaveCreateManager = $ZombieWaveCreateManager
## 每秒进度条更新计时器
@onready var every_wave_progress_timer: Timer = $EveryWaveProgressTimer

## 关卡进度条
@onready var flag_progress_bar: FlagProgressBar = %FlagProgressBar
## 大波时文字提醒
@onready var ui_remind_word: UIRemindWord = %UIRemindWord

## 大波僵尸时墓碑生产的僵尸类型
@export var zombie_type_candidate_tombstone :Array[CharacterRegistry.ZombieType] = [CharacterRegistry.ZombieType.Z001Norm]

## 当前波次类型
enum E_WaveType{
	Norm,		## 普通波
	FlagFront,	## 旗前波
	Flag,		## 旗帜波
	Final,		## 最后一波
}
var curr_wave_type:E_WaveType
## 最大波次(多轮游戏时更新最大波次)
var max_wave :int
## 当前波次
var curr_wave := -1
var expedition := false
var planned_flags: Array[int] = []
var spawn_config: Dictionary
var spawn_kind := ""
## 每波进度条所占大小
var progress_bar_segment_every_wave:float
## 每段根据当前波次时间，每秒多长
var progress_bar_segment_mini_every_sec:float

## 波次刷新信号,给zombie_manager,删除魅惑僵尸，更新是否为最后一波
signal signal_wave_refresh(is_end_wave:bool)


func _ready() -> void:
	## 刷新波次信号
	zombie_wave_refresh_manager.signal_refresh.connect(start_next_wave)
	## 新波次自然刷新时间
	zombie_wave_refresh_manager.signal_norm_time.connect(update_progress_bar_segment_mini_every_sec)

## 初始化波次管理器
func init_zombie_wave_manager(game_para:ResourceLevelData):
	is_have_tombston = game_para.is_have_tombston
	max_wave_one_round = game_para.max_wave
	## 如果存在存档
	if game_para.save_game_data_main_game:
		curr_wave = game_para.save_game_data_main_game.curr_wave
		max_wave = game_para.save_game_data_main_game.curr_max_wave
	else:
		curr_wave = -1
		max_wave = game_para.max_wave

	expedition = not game_para.expedition_kind.is_empty()
	spawn_config = game_para.expedition_spawn
	spawn_kind = game_para.expedition_kind
	if expedition:
		for wave in max_wave:
			if RoguelikeRun.Spawns.is_flag(spawn_config, wave):
				planned_flags.append(wave)
		flag_progress_bar.init_flag_at_waves(max_wave, planned_flags)
	else:
		flag_progress_bar.init_flag_from_wave(max_wave_one_round)
	progress_bar_segment_every_wave = 100.0 / maxi(1, max_wave_one_round - 1)

	if RoguelikeRun.in_battle():
		zombie_wave_refresh_manager.norm_refresh_time_range_in_half_refresh = Vector2(13, 17)
		zombie_wave_refresh_manager.norm_refresh_time_range_in_total_refresh = Vector2(20, 26)
		zombie_wave_refresh_manager.time_min_wave = 5.0
	zombie_wave_create_manager.init_zombie_wave_create_manager(game_para)
	if RoguelikeRun.in_battle() and not RoguelikeRun.in_experiment():
		var run := RoguelikeRun.run_data
		zombie_wave_create_manager.plan_expedition_waves(max_wave, hash([run.run_seed, run.level_index, "zombies"]))

## 多轮游戏开始下一轮僵尸波次管理器更新数据
func start_next_game_zombie_wave_mananger_update():
	max_wave += max_wave_one_round
	final_music_started = false
	flag_progress_bar.start_next_game_flag_progress_bar_update()
	flag_progress_bar.visible = false
	zombie_wave_create_manager.update_zombie_refresh_types()

## 计算当前进度并更新进度条
func set_progress_bar(curr_flag:int=-1):
	var curr_progress = curr_wave % max_wave_one_round * progress_bar_segment_every_wave
	flag_progress_bar.set_progress(curr_progress, curr_flag)

## 开始第一波
func start_first_wave():
	start_next_wave()
	every_wave_progress_timer.start()
	flag_progress_bar.visible = true

## 开始刷新下一波,发射刷新下一波信号
func start_next_wave() -> void:
	curr_wave += 1
	if expedition:
		start_expedition_wave()
		return
	var curr_wave_all_zombies:Array[Zombie000Base]
	## 旗前波
	if curr_wave % 10 == 8:
		curr_wave_type = E_WaveType.FlagFront
		curr_wave_all_zombies = zombie_wave_create_manager.create_curr_wave_all_zombies(curr_wave, false)
	## 旗帜波
	elif curr_wave % 10 == 9:
		@warning_ignore("integer_division")
		maybe_start_final_music((max_wave - 1 - curr_wave) / 10)
		## 最后一波
		if curr_wave == max_wave - 1:
			curr_wave_type = E_WaveType.Final
			await ui_remind_word.zombie_approach(true)
			curr_wave_all_zombies = zombie_wave_create_manager.create_curr_wave_all_zombies(curr_wave, true)
			set_progress_bar(int(curr_wave%max_wave_one_round/10.0))
			## 额外生成大波特殊僵尸,珊瑚僵尸,蹦极僵尸
			zombie_wave_create_manager.spawn_special_zombie_in_big_wave(true)

		else:
			curr_wave_type = E_WaveType.Flag
			await ui_remind_word.zombie_approach(false)
			curr_wave_all_zombies = zombie_wave_create_manager.create_curr_wave_all_zombies(curr_wave, true)
			set_progress_bar(int(curr_wave%max_wave_one_round/10.0))
			## 额外生成大波特殊僵尸,珊瑚僵尸,蹦极僵尸
			zombie_wave_create_manager.spawn_special_zombie_in_big_wave(false)

		## 如果有墓碑
		if is_have_tombston:
			call_tombstone_create_zombie()

	## 普通波
	else:
		curr_wave_type = E_WaveType.Norm
		curr_wave_all_zombies = zombie_wave_create_manager.create_curr_wave_all_zombies(curr_wave, false)
		set_progress_bar()

	var wave_all_hp := 0
	for zombie:Zombie000Base in curr_wave_all_zombies:
		## 波次生成的僵尸额外连接掉血信号,旗前波死亡触发信号
		zombie.signal_zombie_hp_loss.connect(zombie_wave_refresh_manager.judge_half_refresh)
		wave_all_hp += zombie.hp_component.get_all_hp()

	zombie_wave_refresh_manager.update_wave_health_data(wave_all_hp, curr_wave_type, curr_wave)

	signal_wave_refresh.emit(curr_wave == max_wave - 1)

func maybe_start_final_music(remaining_flags: int) -> void:
	if remaining_flags > 1 or final_music_started:
		return
	final_music_started = true
	var bgm: AudioStreamPlayer = SoundManager.bgm_play
	music_before_final_flags = bgm.stream if bgm.playing else Global.main_game.bgm_main_game
	music_before_final_flags_position = bgm.get_playback_position() if bgm.playing else 0.0
	if bgm.stream != FINAL_FLAGS_MUSIC or not bgm.playing:
		SoundManager.play_bgm(FINAL_FLAGS_MUSIC)


func restore_stage_music() -> void:
	if not final_music_started:
		return
	final_music_started = false
	var bgm: AudioStreamPlayer = SoundManager.bgm_play
	if bgm.stream == FINAL_FLAGS_MUSIC:
		if music_before_final_flags == null:
			bgm.stop()
		elif music_before_final_flags != FINAL_FLAGS_MUSIC or not bgm.playing:
			SoundManager.play_bgm(music_before_final_flags, music_before_final_flags_position)
	music_before_final_flags = null


func start_expedition_wave() -> void:
	var final := curr_wave == max_wave - 1
	var flag_index := planned_flags.find(curr_wave)
	var flagged := flag_index >= 0
	var options := RoguelikeRun.Spawns.wave(spawn_config, curr_wave)
	if final:
		curr_wave_type = E_WaveType.Final
	elif flagged:
		curr_wave_type = E_WaveType.Flag
	elif curr_wave + 1 in planned_flags:
		curr_wave_type = E_WaveType.FlagFront
	else:
		curr_wave_type = E_WaveType.Norm
	if flagged:
		maybe_start_final_music(planned_flags.size() - flag_index - 1)
		ui_remind_word.expedition_approach(final)
	var zombies: Array[Zombie000Base] = zombie_wave_create_manager.create_curr_wave_all_zombies(curr_wave, flagged)
	set_progress_bar(flag_index)
	if flagged:
		if not bool(options.get("only", false)):
			zombie_wave_create_manager.spawn_special_zombie_in_big_wave(final)
		if is_have_tombston:
			call_tombstone_create_zombie()

	var total_hp := 0
	for zombie: Zombie000Base in zombies:
		zombie.signal_zombie_hp_loss.connect(zombie_wave_refresh_manager.judge_half_refresh)
		total_hp += zombie.hp_component.get_all_hp()
	var delay := RoguelikeRun.Spawns.number(options, "delay", 0, 0, 180)
	zombie_wave_refresh_manager.expedition_delay = delay
	zombie_wave_refresh_manager.expedition_min_seconds = RoguelikeRun.Spawns.number(spawn_config, "minimum", 5, 0.5, 90)
	zombie_wave_refresh_manager.expedition_allow_early = bool(spawn_config.get("early", true)) and bool(options.get("early", delay <= 0.0))
	zombie_wave_refresh_manager.expedition_interval = RoguelikeRun.Spawns.interval(spawn_config, spawn_kind)
	zombie_wave_refresh_manager.update_wave_health_data(total_hp, curr_wave_type, curr_wave)
	signal_wave_refresh.emit(final)


func has_special_flag_spawns() -> bool:
	return planned_flags.any(func(wave: int):
		return not bool(RoguelikeRun.Spawns.wave(spawn_config, wave).get("only", false)))


func call_tombstone_create_zombie():
	tombstone_spawns_pending = true
	if not expedition:
		EventBus.push_event("create_tombstone", [randi()%3+1])
		await get_tree().create_timer(1.0, false).timeout
	for grave: TombStone in Global.main_game.plant_cell_manager.tombstone_list.duplicate():
		if is_instance_valid(grave) and not grave.is_queued_for_deletion():
			var type: CharacterRegistry.ZombieType
			if expedition:
				var run := RoguelikeRun.run_data
				var act_index := RoguelikeRun.Route.act(run.level_index)
				type = RoguelikeRun.Characters.grave_zombie_type(run.difficulty, act_index, randf())
			else:
				type = zombie_type_candidate_tombstone.pick_random()
			grave.create_new_zombie(type, 1.0, curr_wave if expedition else -1)
	tombstone_spawns_pending = false
	if RoguelikeRun.in_battle():
		zombie_wave_create_manager.zombie_manager.check_expedition_wave_clear()

## 更新每秒旗帜进度(僵尸波次更新管理器信号触发)
func update_progress_bar_segment_mini_every_sec(time:float):
	## 如果是旗帜波，时间加6（僵尸靠近）+3（最后一波置为0）秒红字时间
	if not expedition and curr_wave % 10 == 9:
		time += 6
		if curr_wave == max_wave - 1:
			time = 0

	progress_bar_segment_mini_every_sec = progress_bar_segment_every_wave / time if time > 0.0 else 0.0

## 随时间每秒更新进度条
func _on_every_wave_progress_timer_timeout() -> void:
	# 每秒进度条增加对应的进度值
	flag_progress_bar.set_progress_add_every_sec(progress_bar_segment_mini_every_sec)
