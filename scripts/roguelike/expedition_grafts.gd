extends RefCounted

const DONORS: Array[int] = [1, 2, 3, 4, 5]
const COMMON_DONORS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40]
const RARE_DONORS: Array[int] = [41, 42, 43, 44, 45, 46, 47, 48]
const LAB_DONORS: Array[int] = COMMON_DONORS + RARE_DONORS
const RARE_CHANCE := 0.10
const MAX_PER_HOST := 3
const MARIGOLD_SECONDS := Vector2(15.0, 20.0)
const ADD_ON_CHANCE := 0.35
const MINI_COB_CHANCE := 0.25
const GATLING_CHANCE := 0.15
const SUN_SHOT_DAMAGE := 10
const SUN_SHOT_VALUE := 5
const GLOOM_POWER := 0.40
const ARMOR_BONUS := 0.65
const MINI_COB_POWER := 0.12
const SNAPSHOT := &"expedition_grafts"
const HEALTH_BONUS := &"expedition_graft_hp"


static func description(donor: int) -> String:
	match donor:
		1: return "每次攻击有 35% 概率额外发射一颗豌豆。"
		2: return "每 30 秒生产 25 阳光。"
		3: return "种下后在原地触发一次樱桃爆炸，造成原伤害的 50%。"
		4: return "最大生命值增加 4000。"
		5: return "受到实际伤害时触发土豆雷爆炸，基础冷却 30 秒。"
		6: return "每次攻击有 35% 概率额外发射一颗寒冰豌豆。"
		7: return "下一发子弹秒杀当前生命与护甲合计低于 1200 的僵尸。冷却 30 秒。"
		8: return "下一发子弹连续发射两颗。冷却 3 秒。"
		9: return "宿主价格降低 50 阳光。"
		10: return "45 秒后成长，体积和速度提高 30%，最大生命值提高 50%。"
		11: return "每 3 秒发射一次大喷菇孢子。"
		12: return "宿主可以种在墓碑上，种下时移除墓碑。"
		13: return "受到伤害时魅惑攻击者。冷却 30 秒。"
		14: return "每发子弹有 50% 概率额外发射一颗小喷菇孢子。"
		15: return "每 %d 秒触发一次寒冰菇效果。" % PERIODS[15]
		16: return "宿主伤害增加 30%。"
		17: return "种在水面时自动补一片荷叶。"
		18: return "受到致命伤害时触发窝瓜攻击。"
		19: return "每 6 秒准备一次，下一发向本行及相邻行各发一颗。"
		20: return "子弹命中水面上的僵尸时，有 10% 概率发动缠绕水草的效果。"
		21: return "入场时发动火爆辣椒，造成一半伤害。"
		22: return "每 1 秒对半径 1.25 格内的僵尸造成 20 伤害。"
		23: return "穿过宿主的豌豆变成火球。"
		24: return "增加 4000 最大生命，免疫撑杆跳和梯子。"
		25: return "种在水面上时速度提高 40%。"
		26: return "驱散周围的雾。"
		27: return "子弹额外穿透一名僵尸。"
		28: return "子弹击退僵尸 0.1 格。冷却 0.5 秒。"
		29: return "后方有僵尸时，每 1.5 秒向后射两颗豌豆。"
		30: return "每 3 秒向五个方向射出星星。"
		31: return "受到的伤害降低 40%，同名叠加最高 90%。"
		32: return "每 30 秒触发一次磁力菇效果。"
		33: return "每次攻击有 35% 概率在 0.3 秒后额外投掷一颗卷心菜。"
		34: return "种在屋顶时自动补一个花盆。"
		35: return "子弹有 25% 概率替换成黄油。"
		36: return "［支援］带入出战卡槽后，［菇］在白天保持清醒。"
		37: return "受到啃食时使僵尸换行。"
		38: return "免疫投石车的投石伤害，且飞贼无法选中。"
		39: return "每 %d–%d 秒产出 3 银币，每株宿主每场最多生产 100 银币。" % [MARIGOLD_SECONDS.x, MARIGOLD_SECONDS.y]
		40: return "每次攻击有 35% 概率额外投掷一颗西瓜。"
		41: return "每次攻击有 15% 概率使第一发变为四连发。"
		42: return "每次攻击附带一颗小阳光，命中造成 %d 伤害并掉落 %d 阳光。" % [SUN_SHOT_DAMAGE, SUN_SHOT_VALUE]
		43: return "造成伤害时，在命中位置触发一圈忧郁菇孢子，造成忧郁菇单次伤害的 40%。"
		44: return "攻击可以锁定全场僵尸，发射的子弹会追踪目标，宿主造成的伤害降低 20%。"
		45: return "每次攻击有 35% 概率额外投掷一颗冰西瓜。"
		46: return "对僵尸护甲的伤害提高 65%。"
		47: return "免疫接下来的 3 次砸击或碾压。"
		48: return "子弹有 %d%% 概率附带一颗迷你玉米炸弹，爆炸造成原版玉米加农炮的 12%% 伤害。" % roundi(MINI_COB_CHANCE * 100)
	return ""


static func donor_name(donor: int) -> String:
	match donor:
		6: return "寒冰豌豆"
		45: return "寒冰投手"
		46: return "吸金磁"
		47: return "钢刺王"
	return RoguelikeRun.Rules.PLANTS[donor]


static func title(donor: int) -> String:
	var name := donor_name(donor)
	return "珍奇 · %s苗" % name if donor in RARE_DONORS else "%s苗" % name


static func draw_donor(draw: RandomNumberGenerator, common: Array[int], excluded: Array[int] = []) -> int:
	var pool := common
	if draw.randf() < RARE_CHANCE:
		pool = RARE_DONORS
	var candidates := pool.filter(func(id: int): return id not in excluded)
	if candidates.is_empty():
		candidates = LAB_DONORS.filter(func(id: int): return id not in excluded)
	return candidates[draw.randi_range(0, candidates.size() - 1)]


static func tracking_damage_factor(copies: int) -> float:
	return pow(0.80, copies)


static func speed_interval(donor: int, speed: float) -> float:
	return float(PERIODS.get(donor, 0.0)) / maxf(0.01, speed)


static func mine_cooldown(cooldown_factor: float) -> float:
	return maxf(0.0, 30.0 * cooldown_factor)

const PERIODS := {2: 30.0, 10: 45.0, 11: 3.0, 15: 80.0, 22: 1.0, 29: 1.5, 30: 3.0, 32: 30.0, 39: (MARIGOLD_SECONDS.x + MARIGOLD_SECONDS.y) / 2.0}
const COOLDOWNS := {5: 30.0, 7: 30.0, 8: 3.0, 13: 30.0, 19: 6.0, 28: 0.5}
