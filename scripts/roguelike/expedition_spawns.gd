
extends RefCounted

const Rules = preload("res://scripts/roguelike/roguelike_rules.gd")
const Route = preload("res://scripts/roguelike/expedition_route.gd")
const PATH := "user://expedition_spawns.json"
const BUNDLED_PATH := "res://data/expedition_spawns.json"
const TUTORIAL_SETTINGS := "user://expedition_tutorial.cfg"


static func tutorial_enabled() -> bool:
	var settings := ConfigFile.new()
	settings.load(TUTORIAL_SETTINGS)
	return bool(settings.get_value("expedition", "tutorial", true))


static func set_tutorial_enabled(enabled: bool) -> bool:
	var settings := ConfigFile.new()
	settings.set_value("expedition", "tutorial", enabled)
	return settings.save(TUTORIAL_SETTINGS) == OK


const MAX_STARTING_SUN := 99999
const ELITE_AMOUNT := 1.28
const BOSS_AMOUNT := 1.65
const ELITE_INTERVAL := 0.88
const BOSS_INTERVAL := 0.72

enum EliteBuff { NONE, MOVE, BITE, GRAVES, GRAVE_ROW }

const ELITE_BUFF_LABELS := {
	EliteBuff.MOVE: "僵尸移动速度 +15%",
	EliteBuff.BITE: "僵尸啃食伤害 +35%",
	EliteBuff.GRAVES: "墓碑生长频率 +50%",
	EliteBuff.GRAVE_ROW: "开局随机一条可长墓碑的行，所有可用空格立即长出墓碑。",
}

static func elite_buff(run_seed: int, index: int, lane: int, grows_graves := true) -> EliteBuff:
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([run_seed, index, lane, "elite-trait"])
	var choices := [EliteBuff.MOVE, EliteBuff.BITE, EliteBuff.GRAVE_ROW]
	if grows_graves:
		choices.insert(2, EliteBuff.GRAVES)
	return choices[roll.randi_range(0, choices.size() - 1)] as EliteBuff


const ZOMBIES := {
	1:"普通僵尸", 2:"旗帜僵尸", 3:"路障僵尸", 4:"撑杆僵尸", 5:"铁桶僵尸", 6:"读报僵尸",
	7:"铁门僵尸", 8:"橄榄球僵尸", 9:"舞王僵尸", 10:"伴舞僵尸", 11:"鸭子救生圈僵尸",
	12:"潜水僵尸", 13:"冰车僵尸", 14:"雪橇小队", 15:"海豚骑士僵尸", 16:"小丑僵尸",
	17:"气球僵尸", 18:"矿工僵尸", 19:"跳跳僵尸", 20:"雪人僵尸", 22:"扶梯僵尸",
	23:"投篮僵尸", 24:"伽刚特尔", 25:"小鬼僵尸", 26:"红眼巨人", 27:"黑橄榄僵尸", 28:"房车", 29:"冰球巨人", 30:"火球巨人",
}


static func load_all() -> Dictionary:
	var path := PATH if FileAccess.file_exists(PATH) else BUNDLED_PATH
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {}
	for index in Route.LEVEL_COUNT:
		var address := Route.address(index)
		var legacy := address.replace("-", ",")
		if parsed.has(legacy):
			if not parsed.has(address):
				parsed[address] = parsed[legacy]
			parsed.erase(legacy)
	return parsed


static func save_all(data: Dictionary) -> bool:
	var file := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var success := file.get_error() == OK
	file.close()
	return success and DirAccess.rename_absolute(PATH + ".tmp", PATH) == OK


static func number(source: Dictionary, key: String, fallback: float, minimum: float, maximum: float) -> float:
	var value: Variant = source.get(key, fallback)
	return clampf(float(value), minimum, maximum) if value is float or value is int else fallback


static func section(source: Dictionary, key: String) -> Dictionary:
	var result: Variant = source.get(key, {})
	return result if result is Dictionary else {}


static func data_at(all: Dictionary, index: int) -> Dictionary:
	return section(all, Route.address(index))


static func starting_sun(config: Dictionary, area: int) -> int:
	var override := int(number(config, "start_sun", -1, -1, MAX_STARTING_SUN))
	return int(Rules.SUN[area]) if override < 0 else override


static func default_legacy(index: int, area: int) -> int:
	var depth := Route.offset(index)
	if area in [1, 3]:
		depth -= Route.CHEST_DEPTH + 1
	return area * 4 + clampi(floori(float(depth) * 0.55), 0, 3)


static func default_weights(index: int, area: int) -> Dictionary:
	var result := {}
	for id: int in Rules.ZOMBIES[default_legacy(index, area)]:
		result[str(id)] = 1.0
	if area in [0, 1] and Route.offset(index) > Route.CHEST_DEPTH:
		result["28"] = 0.35
	if area == 4 and Route.offset(index) >= 4:
		result["29"] = 0.25
		result["30"] = 0.25
	return result


static func supported(id: int, area: int) -> bool:
	if id == CharacterRegistry.ZombieType.Z028Motorhome:
		return area in [0, 1]
	return id in ZOMBIES and (id not in [11, 12, 15] or area in [2, 3])


static func weights(config: Dictionary, index: int, area: int) -> Dictionary:
	var result := {}
	var base := default_weights(index, area)
	if config.has("types"):
		base = section(config, "types")
	for key in base:
		var id := str(key).to_int()
		if id != 2 and supported(id, area):
			var weight := number(base, str(key), 1.0, 0.0, 20.0)
			if weight > 0:
				result[id] = weight
	if result.is_empty():
		result[1] = 1.0
	return result


static func wave(config: Dictionary, index: int) -> Dictionary:
	return section(section(config, "waves"), str(index + 1))


static func wave_count(config: Dictionary) -> int:
	return int(number(config, "wave_count", 10, 2, 30))


static func is_flag(config: Dictionary, index: int) -> bool:
	return bool(wave(config, index).get("flag", index % 10 == 9 or index == wave_count(config) - 1))


static func kind_amount(kind: String) -> float:
	return ELITE_AMOUNT if kind == "elite" else (BOSS_AMOUNT if kind == "boss" else 1.0)


static func kind_interval(kind: String) -> float:
	return ELITE_INTERVAL if kind == "elite" else (BOSS_INTERVAL if kind == "boss" else 1.0)


static func interval(config: Dictionary, kind: String) -> float:
	return number(config, "interval", 1.0, 0.25, 4.0) * kind_interval(kind)


static func amount(config: Dictionary, index: int, kind: String) -> float:
	var default_amount := lerpf(0.8, 2.2, float(index) / float(Route.LEVEL_COUNT - 1))
	return number(config, "amount", default_amount, 0.1, 12.0) * kind_amount(kind)


static func health(config: Dictionary, kind: String) -> float:
	return number(config, "health", 1.0, 0.1, 5.0) * (1.18 if kind == "boss" else 1.0)


static func fixed(config: Dictionary, index: int, area: int) -> Dictionary:
	var result := {}
	var fields := section(wave(config, index), "fixed")
	for key in fields:
		var id := str(key).to_int()
		if supported(id, area):
			var count := int(number(fields, str(key), 0.0, 0.0, 50.0))
			if count > 0:
				result[id] = count
	return result


static func preview(index: int, kind: String, config: Dictionary) -> String:
	return "出怪预算 ×%.2f　默认波次间隔 ×%.2f　僵尸生命 ×%.2f" % [
		amount(config, index, kind), interval(config, kind), health(config, kind)]
