extends RefCounted

const WARRIOR := "warrior"
const HUNTER := "hunter"
const ROBOT := "robot"
const WATCHER := "watcher"
const FROG := "frog"
const GARDENER := "gardener"
const WATCHER_COST := 200
const LAUGH_COOLDOWN := 60.0
const LAUGH_CHARM_DELAY := 0.5
const LAUGH_CHARM_CHANCE := 0.50
const HEALTH_PER_MOWER := 5
const WARRIOR_RECOVERY := 6
const HUNTER_SLOTS := 2
const DEFAULT_DIFFICULTY := 1
const MAX_DIFFICULTY := 20
const LATE_DIFFICULTY_RULES := [
	"补充小推车的时间翻倍",
	"首领战所有僵尸的血量与护甲 +20%",
	"宝箱获得的嫁接苗数量 -1",
	"墓碑有可能出现更强力的僵尸",
	"失去小推车扣除的生命值翻倍",
]
const CHARACTERS := {
	WARRIOR: {
		"name": "战士戴夫", "health": 100, "color": Color("#a54e39"),
		"story": "他把旧锅当头盔，带着一把铲子守住草坪。每次战斗结束，他总能腾出手包扎伤口。",
		"trait": "每场战斗胜利后恢复 %d 点生命。" % WARRIOR_RECOVERY,
	},
	HUNTER: {
		"name": "猎人戴夫", "health": 70, "color": Color("#586a39"),
		"story": "他先用望远镜数一遍僵尸，再绕着背包找还能塞种子的口袋。",
		"trait": "初始出战卡槽 +%d，领取全部三张开局植物奖励。" % HUNTER_SLOTS,
	},
	ROBOT: {
		"name": "机器人戴夫", "health": 80, "color": Color("#366b64"),
		"story": "他会在战斗前检查螺丝和坚果。每走过一层，备用坚果就多装一张。",
		"trait": "每场战斗开始时掉落 2 张［转瞬］高坚果。每通关一层，下层多掉落 1 张。",
	},
	WATCHER: {
		"name": "观者戴夫", "health": 50, "color": Color("#694775"),
		"story": "他闭着眼巡逻。草坪安静时，他听得见阳光落地。",
		"trait": "观者戴夫拥有两种状态：1.平静：植物速度-30%，僵尸死亡额外掉落15阳光。2.愤怒：植物造成的伤害+50%，受到的伤害翻倍；每次切换状态需要消耗200阳光，每次战斗开始时状态为平静",
	},
	GARDENER: {
		"name": "园艺戴夫", "health": 80, "color": Color("#56734e"),
		"story": "他把两株苗分开放，说一株用来嫁接，另一株留着下回试。",
		"trait": "每株植物的嫁接槽 +1。开局抽到的嫁接苗额外复制 1 株并放入苗库。",
	},
	FROG: {
		"name": "奶蛙", "health": 90, "color": Color("#656523"),
		"story": "他笑起来的时候，连僵尸都会停下来听。",
		"trait": "大笑，冷却 %d 秒。笑声开始 %.1f 秒后，场上每名敌方僵尸各有 %d%% 概率被魅惑。" % [LAUGH_COOLDOWN, LAUGH_CHARM_DELAY, roundi(LAUGH_CHARM_CHANCE * 100)],
	},
}


static func initial_graves(difficulty: int) -> int:
	if difficulty >= 2:
		return 4
	return 2 if difficulty == 1 else 0


static func grave_interval(difficulty: int) -> float:
	if difficulty >= 6:
		return 24.0
	return 27.0 if difficulty >= 3 else 30.0


static func grave_buster_level(difficulty: int) -> int:
	return 1 if difficulty >= 4 else 0


static func flag_grave_spawns(difficulty: int) -> bool:
	return difficulty >= 5


static func zombie_bite_speed(difficulty: int) -> float:
	return 1.3 if difficulty >= 7 else 1.0


static func starting_sun_penalty(difficulty: int) -> int:
	return 50 if difficulty >= 8 else 0


static func camp_healing(difficulty: int) -> int:
	if difficulty >= 10:
		return 20
	return 30 if difficulty >= 9 else 50


static func boss_curse_choices(difficulty: int) -> int:
	if difficulty >= 12:
		return 2
	return 3 if difficulty >= 11 else 0


static func starting_health(maximum: int, difficulty: int) -> int:
	return roundi(maximum * 0.70) if difficulty >= 15 else maximum


static func shop_price_factor(difficulty: int) -> float:
	return 1.15 if difficulty >= 10 else 1.0


static func mower_replacement_factor(difficulty: int) -> float:
	return 2.0 if difficulty >= 16 else 1.0


static func boss_health_factor(difficulty: int) -> float:
	return 1.2 if difficulty >= 17 else 1.0


static func chest_graft_count(difficulty: int) -> int:
	return 1 if difficulty >= 18 else 2


static func grave_zombie_type(difficulty: int, act_index: int, roll: float) -> CharacterRegistry.ZombieType:
	if difficulty >= 19 and (act_index > 0 or roll < 0.5):
		return CharacterRegistry.ZombieType.Z003Cone
	return CharacterRegistry.ZombieType.Z001Norm


static func mower_loss_factor(difficulty: int) -> int:
	return 2 if difficulty >= 20 else 1


static func difficulty_description(difficulty: int) -> String:
	if difficulty == 0:
		return "无特殊调整。"
	var rules := PackedStringArray(["开局长出 %d 座墓碑，每 %d 秒再长出 1 座。" % [
		initial_graves(difficulty), int(grave_interval(difficulty))]])
	rules.append("墓碑可在全场符合条件的格子生成。" if difficulty >= 6 else "墓碑只在右半场生成。")
	var graves := PackedStringArray()
	var level := grave_buster_level(difficulty)
	if level > 0:
		graves.append("赠送 1 张 %d 级墓碑吞噬者" % level)
	if flag_grave_spawns(difficulty):
		graves.append("旗帜波时每座墓碑冒出 1 名普通僵尸")
	if not graves.is_empty():
		rules.append("，".join(graves) + "。")
	var battle := PackedStringArray()
	if difficulty >= 7:
		battle.append("僵尸啃食速度 +30%")
	if difficulty >= 8:
		battle.append("每场战斗开局阳光 -50")
	if not battle.is_empty():
		rules.append("，".join(battle) + "。")
	if difficulty >= 9:
		rules.append("火堆最多恢复 %d 点生命%s。" % [camp_healing(difficulty), "，商店商品价格 +15%" if difficulty >= 10 else ""])
	if difficulty >= 11:
		rules.append("首领战胜利后，诅咒 %d 选 1。" % boss_curse_choices(difficulty))
	if difficulty >= 13:
		rules.append("游戏开始时，诅咒 3 选 1。")
	if difficulty >= 14:
		rules.append("墓碑吞噬者的阳光价格 +25。")
	if difficulty >= 15:
		rules.append("以 70% 生命值开始游戏。")
	for tier in range(16, difficulty + 1):
		rules.append(LATE_DIFFICULTY_RULES[tier - 16] + "。")
	return "\n".join(rules)
