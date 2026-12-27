extends RefCounted

const GRAVE_ROW := "grave_row"
const PRICE_FLOOR := "price_floor"
const LOCKED_CARD := "locked_card"
const NO_KNOCKBACK := "no_knockback"
const FRAGILE := "fragile"
const FOG := "fog"
const CRUSH_GRAVE := "crush_grave"
const SLOW_PLANTS := "slow_plants"
const LONG_COOLDOWN := "long_cooldown"
const DOWNGRADE := "downgrade"
const SILVER_LOSS := "silver_loss"
const MOWER_LOSS := "mower_loss"
const REPEATED_PLANTING := "repeated_planting"
const CONE_ZOMBIES := "cone_zombies"
const FAST_FLAG := "fast_flag"
const NIGHT_SUN := "night_sun"
const OPENING_LOSS := "opening_loss"
const EXTRA_LOSS := "extra_loss"

const ENTRIES := {
	GRAVE_ROW: ["满行墓碑", "每场战斗开局，随机一整行陆地格长满墓碑。"],
	PRICE_FLOOR: ["最低售价", "植物的种植价格最低为 25 阳光。"],
	LOCKED_CARD: ["强制首发", "每场战斗选卡时，首个出战卡槽随机锁定一张已拥有且本关可携带的植物。"],
	NO_KNOCKBACK: ["步步紧逼", "僵尸免疫击退。"],
	FRAGILE: ["危苗", "当前生命低于 500 的植物受到的伤害变为 10 倍。"],
	FOG: ["薄雾", "迷雾覆盖战场最右一列。"],
	CRUSH_GRAVE: ["就地立碑", "植物被砸死或碾死时，原地立即长出墓碑。"],
	SLOW_PLANTS: ["迟缓", "所有植物的速度降低 15%。"],
	LONG_COOLDOWN: ["漫长等待", "所有植物卡的种植冷却增加 10%。"],
	DOWNGRADE: ["退一级", "立即随机将一株已强化的植物降 1 级。"],
	SILVER_LOSS: ["漏钱袋", "立即随机失去当前银币的 30%～70%。"],
	MOWER_LOSS: ["推车损耗", "每次失去小推车时，额外扣除 2 点生命。"],
	REPEATED_PLANTING: ["连种疲劳", "本场每种下一株植物，其同名卡的种植冷却增加 2%。"],
	CONE_ZOMBIES: ["路障队", "普通僵尸进场时替换为路障僵尸。"],
	FAST_FLAG: ["最后冲锋", "最后一个旗帜波生成的僵尸移动速度提高 32%。"],
	NIGHT_SUN: ["昼夜易位", "夜晚关卡中，阳光菇的速度提高 30%，向日葵的速度降低 30%。"],
	OPENING_LOSS: ["开战代价", "每场战斗开始时扣除 2 点生命。"],
	EXTRA_LOSS: ["伤上加伤", "每次损失生命时，额外损失 1 点。"],
}


static func choices(owned: Array[String], count: int, seed_value: int, has_upgrades: bool, has_silver: bool) -> Array[String]:
	var pool := ENTRIES.keys().filter(func(id: String):
		return id not in owned and (id != DOWNGRADE or has_upgrades) and (id != SILVER_LOSS or has_silver))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var drawn: Array[String] = []
	for index in mini(count, pool.size()):
		drawn.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return drawn


static func speed_parts(owned: Array[String], plant: int, night: bool) -> Dictionary:
	var parts := {}
	if SLOW_PLANTS in owned:
		parts["迟缓诅咒"] = -0.15
	if NIGHT_SUN in owned and night:
		match plant:
			CharacterRegistry.PlantType.P010SunShroom: parts["昼夜易位诅咒"] = 0.30
			CharacterRegistry.PlantType.P002SunFlower: parts["昼夜易位诅咒"] = -0.30
	return parts
