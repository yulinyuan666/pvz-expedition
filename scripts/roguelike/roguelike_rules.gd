extends RefCounted

const RAINBOW_RARITY := 4
const STARTER := [1, 2, 4, 34, 17, 36]
const MAX_PLANT_LEVEL := 5
const FIXED_LEVEL_PLANTS := [17, 34]
const SHOP_POTION_MIN_PRICE := 5
const SHOP_POTION_MAX_PRICE := 19
const SHOP_GRAFT_PRICE := 36
# The same four level accents have darker inks for the light parchment panels.
const PLANT_LEVEL_COLORS := [Color("#8ee9ff"), Color("#dbc8ff"), Color("#ffcf65"), Color("#ffb9b1")]
const PLANT_LEVEL_PAPER_COLORS := [Color("#165674"), Color("#62437a"), Color("#754810"), Color("#863b42")]
const PLANT_LEVEL_OUTLINES := [Color("#132637"), Color("#251935"), Color("#2b180a"), Color("#381e24")]
const MIN_BEHAVIOR_INTERVAL := 0.1
const BACKGROUNDS := ["前院白天", "前院黑夜", "泳池白天", "黑夜泳池", "屋顶"]
const SUN := [75, 125, 100, 150, 125]
const MULTIPLIER := [0.8, 0.9, 1.0, 1.1, 1.0, 1.1, 1.2, 1.3, 1.1, 1.2, 1.35, 1.5, 1.3, 1.45, 1.6, 1.8, 1.5, 1.7, 1.9, 2.2]
const ZOMBIES := [
	[1,3], [1,3,4], [1,3,4,5], [1,3,4,5,6],
	[1,3,5,6], [1,3,5,6,7], [1,3,5,6,7,8], [1,3,5,6,7,8,9],
	[1,3,5,11,12], [1,3,5,11,12,15], [1,3,5,11,12,15,13], [1,3,5,11,12,15,13,14],
	[1,3,5,11,12,17,18], [1,3,5,11,12,17,18,19], [1,3,5,11,12,17,18,19,23], [1,3,5,11,12,14,15,17,18,19,23],
	[1,3,5,6,22], [1,3,5,6,22,24], [1,3,5,6,22,23,24,25], [1,3,4,5,6,7,8,13,16,17,19,22,23,24,25]
]
const PLANTS := {
	1:"豌豆射手",2:"向日葵",3:"樱桃炸弹",4:"坚果墙",5:"土豆雷",6:"寒冰射手",7:"大嘴花",8:"双发射手",
	9:"小喷菇",10:"阳光菇",11:"大喷菇",12:"墓碑吞噬者",13:"魅惑菇",14:"胆小菇",15:"寒冰菇",
	16:"毁灭菇",17:"睡莲",18:"窝瓜",19:"三线射手",20:"缠绕水草",21:"火爆辣椒",22:"地刺",23:"火炬树桩",24:"高坚果",25:"海喷菇",
	26:"路灯花",27:"仙人掌",28:"三叶草",29:"裂荚射手",30:"杨桃",31:"南瓜保护罩",32:"磁力菇",33:"卷心菜投手",34:"花盆",
	35:"玉米投手",36:"咖啡豆",37:"大蒜",38:"叶子保护伞",39:"金盏花",40:"西瓜投手",41:"机枪射手",42:"双子向日葵",43:"忧郁菇",
	44:"香蒲",45:"冰瓜投手",46:"吸金菇",47:"地刺王",48:"玉米加农炮",49:"反向双发射手"
}
const PLANT_REWARD_EXCLUSIONS := [
	CharacterRegistry.PlantType.P049PeaShooterDoubleReverse,
	CharacterRegistry.PlantType.P1001WallNutBowling,
	CharacterRegistry.PlantType.P1002WallNutBowlingBomb,
	CharacterRegistry.PlantType.P1003WallNutBowlingBig,
]
const PLANT_RARITIES := [
	[9,10,5,18,11,15,12,35,33,22,28,26,25,29,38,39],
	[3,21,6,8,7,19,24,37,20,30,31,27,23,32,40,13,14,16],
	[41,42,43,44,45,46,47,48]
]
const SILVER_INTEREST_STEP := 15
const SILVER_SPENDING_STEP := 200
const SILVER_INSTANT_REWARD := 50
const SILVER_GARG_REWARD := 30
const SILVER_GRAVE_REWARD := 6
const SILVER_SHOP_INSTANT_REWARD := 25
const SILVER_SHOP_VISIT_REWARD := 45
const SILVER_POWER_STEP := 100
const SILVER_POWER_PERCENT := 5
const SILVER_REWARDS_NOT_SOLD := ["silver_fifteen", "silver_double"]

const RELICS := {
	"pult_melon_pair": {"description": "获得西瓜投手和冰瓜投手各一张。种下冰瓜投手时，在所在格掉落五张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"shooter_as_pult": {"description": "随机获得一张［射手］植物卡和一张［投手］植物卡。所有［射手］同时视为［投手］。", "rarity": 0, "max_stack": 1},
	"fleeting_grave_drop": {"description": "墓碑吞噬者吞噬墓碑后，掉落一张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_crush_drop": {"description": "植物因砸击或碾压而死亡时，在原地掉落三张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_potion_drop": {"description": "每次成功使用药水，掉落十张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_opening_walls": {"description": "每场战斗开始时，掉落三张［转瞬］坚果墙。", "rarity": 0, "max_stack": 1},
	"graft_two_distinct": {"description": "获得随机两株不同的嫁接苗。", "rarity": 0, "max_stack": 1},
	"graft_choose_five": {"description": "从五株随机嫁接苗中选择一株。", "rarity": 0, "max_stack": 1},
	"graft_purchase": {"description": "战斗中可以花费 1000 阳光购买一株随机嫁接苗。", "rarity": 0, "max_stack": 1},
	"graft_two_same": {"description": "获得随机两株相同的嫁接苗。", "rarity": 0, "max_stack": 1},
	"graft_speed": {"description": "有嫁接苗的植物速度提高 15%。", "rarity": 0, "max_stack": 1},
	"graft_health_loss": {"description": "每损失 10 点生命，获得一株随机嫁接苗。", "rarity": 0, "max_stack": 1},
	"graft_zombie_drop": {"description": "僵尸死亡时有 0.35% 概率掉落一株嫁接苗。", "rarity": 1, "max_stack": 1},
	"graft_capacity": {"description": "每株植物的嫁接上限增加 1。", "rarity": 1, "max_stack": 1},
	"graft_three_speed": {"description": "嫁接了至少三株苗的植物速度提高 25%。", "rarity": 0, "max_stack": 1},
	"graft_three_level": {"description": "嫁接了至少三株苗的植物临时提升 1 级。", "rarity": 1, "max_stack": 1},
	"graft_convert": {"description": "选择一张已有植物卡，将其转换成与等级等量的同名嫁接苗。", "rarity": 3, "max_stack": 1},
	"startup_capital": {"description": "每关开局额外获得 200 阳光。", "rarity": 0, "max_stack": 1},
	"cashback": {"description": "每花费1000 阳光就返还 150 阳光。", "rarity": 0, "max_stack": 1},
	"shovel_refund": {"description": "手动铲除植物时，返还该株实付阳光的100%。", "rarity": 1, "max_stack": 1},
	"sky_sun_bonus": {"description": "每颗自然掉落的阳光价值增加 15。", "rarity": 0, "max_stack": 1},
	"sun": {"description": "下一关的起始阳光 +150。可重复领取，领取数次则累加。", "rarity": 0, "max_stack": 0},
	"slot": {"description": "永久增加 1 个出战卡槽，最多 12 个。可重复领取，受 12 个出战卡槽上限限制。", "rarity": 0, "max_stack": 0},
	"low_cost_operations": {"description": "原价不高于 75 的植物的阳光花费减少 25，最低为 0。", "rarity": 1, "max_stack": 1},
	"balance_interest": {"description": "战斗中每隔 45 秒，获得当前阳光的 20%。", "rarity": 1, "max_stack": 1},
	"sky_cooldown": {"description": "点击自然掉落的阳光时，所有冷却中的植物卡减少 1 秒剩余冷却。", "rarity": 0, "max_stack": 1},
	"fast_sky": {"description": "自然阳光的掉落频率增加 30%。", "rarity": 1, "max_stack": 1},
	"investment_target": {"description": "出战卡槽第一位的植物花费减少 25 阳光。", "rarity": 1, "max_stack": 1},
	"priority_investment": {"description": "出战卡槽第一位的植物售价固定为 0。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"dangerous_contract": {"description": "每五次种植后的下一次种植返还 200% 实付阳光，并立即结束该卡的冷却。", "rarity": 3, "max_stack": 1},
	"full_repayment": {"description": "每关开局额外获得 600 阳光，战斗中每 30 秒扣除 50，直至还清 600。", "rarity": 0, "max_stack": 1},
	"rapid_start": {"description": "每关前 30 秒，从各途径获得的阳光翻倍。", "rarity": 1, "max_stack": 1},
	"first_two_free": {"description": "每关前两次种植免费。", "rarity": 0, "max_stack": 1},
	"right_side_twins": {"description": "种下向日葵时，有 25% 概率立即成长为双子向日葵。", "rarity": 3, "max_stack": 1},
	"third_plant_sun": {"description": "每种下三株植物，获得 50 阳光。", "rarity": 0, "max_stack": 1},
	"sun_heals_nuts": {"description": "每累计获得 25 阳光，为场上所有［坚果］恢复其最大生命值的 1%。", "rarity": 0, "max_stack": 1},
	"sun_health": {"description": "［阳光］提高 3000点生命值", "rarity": 3, "max_stack": 1},
	"sun_bite_drop": {"description": "每株［阳光］每被啃食三次，就产出 25 阳光。", "rarity": 0, "max_stack": 1},
	"sun_action_speed": {"description": "［阳光］的速度增加 20%。", "rarity": 0, "max_stack": 1},
	"sun_peacetime_heal": {"description": "场上没有敌方僵尸时，［阳光］的速度提高 100%。", "rarity": 0, "max_stack": 1},
	"sun_plant_cooldown": {"description": "［阳光］的种植冷却时间减少 30%。", "rarity": 0, "max_stack": 1},
	"sun_health_growth": {"description": "［阳光］每存活 15 秒，速度提高 5%。", "rarity": 0, "max_stack": 1},
	"sunflower_pair": {"description": "获得一张双子向日葵。双子向日葵的种植冷却时间减少 20%。", "rarity": 1, "max_stack": 1},
	"magnet_pair": {"description": "获得磁力菇和吸金菇各一张。吸金菇的消化时间减少 15%。", "rarity": 1, "max_stack": 1},
	"rainbow_blue_torch": {"description": "获得一张火炬树桩，种植花费减少 75 阳光。普通豌豆和寒冰豌豆穿过蓝焰树桩后变成蓝色火球，造成转化前 3 倍的直击伤害。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_seven_cards": {"description": "随机获得 7 张植物卡。包含紫卡，可以抽到重复的卡。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_five_grafts": {"description": "立即获得 5 株随机嫁接苗。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_free_shop": {"description": "立即失去所有银币。下一次进入商店时，所有商品价格变为 0，且无法刷新商品。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_three_modifiers": {"description": "随机获得 3 条不同的可领取的非彩虹词条。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"fleeting_first_mower": {"description": "本局首次因推车出动失去生命时，在推车附近掉落 10 张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_single_use": {"description": "［一次性］植物的能力发动时，掉落一张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_ash": {"description": "［灰烬］植物的能力发动时，掉落一张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_spend": {"description": "本局每累计花费 400 阳光，掉落一张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_puff_entry": {"description": "小喷菇入场时，有 50% 概率掉落一张随机［转瞬］植物卡。", "rarity": 1, "max_stack": 1},
	"fleeting_timed": {"description": "每关开战后，每过 25 秒掉落一张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"fleeting_opening_silver": {"description": "每关开战时，扣除 10枚银币，掉落五张随机［转瞬］植物卡。没有银币时跳过。", "rarity": 1, "max_stack": 1},
	"fleeting_homonym_speed": {"description": "种下［转瞬］植物时，本关所有同名植物的速度提高 200%，同名效果只生效一次。", "rarity": 1, "max_stack": 1},
	"fleeting_copy": {"description": "种下［转瞬］卡时，获得一张相同的［转瞬］卡。本局最多触发 3 次。", "rarity": 0, "max_stack": 1},
	"fleeting_plant_sun": {"description": "每种下一株［转瞬］植物，获得相当于出战卡槽上限 × 15 的阳光。", "rarity": 2, "max_stack": 1},
	"fleeting_pult_hit": {"description": "随机获得一张［投手］植物卡。僵尸每次受到［投手］伤害时，有 5% 概率掉落一张随机［转瞬］植物卡。", "rarity": 1, "max_stack": 1},
	"fleeting_purchase": {"description": "战斗中可反复花费 100 阳光，掉落一张随机［转瞬］植物卡。", "rarity": 2, "max_stack": 1},
	"fleeting_zombie_death": {"description": "每名敌方僵尸死亡时，有 4% 概率掉落一张随机［转瞬］植物卡。", "rarity": 0, "max_stack": 1},
	"rainbow_sunflower_row": {"description": "每次用普通卡种下向日葵时，从种植格抛出一张同名［转瞬］卡，可拾取并免费立即种植一次。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_butter": {"description": "获得一张玉米投手。玉米投手只投掷黄油，保留定身效果，伤害为 0，种植冷却翻倍。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"cattail_sun_shot": {"description": "获得一张香蒲。香蒲发射追踪小阳光，命中僵尸时掉落一颗价值 15 的小阳光。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_pumpkin": {"description": "获得一张南瓜保护罩。南瓜保护罩的种植花费固定为 0。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_umbrella": {"description": "获得一张叶子保护伞。周围八格内的植物速度提高 30%，同一株植物最多获得一次加成。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"rainbow_grave_buster": {"description": "获得一张 5 级墓碑吞噬者。墓碑吞噬者免疫伤害。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"ash_break_graves": {"description": "获得一张毁灭菇。毁灭菇爆炸时摧毁范围内的墓碑。", "rarity": 1, "max_stack": 1},
	"fleeting_grave_five": {"description": "每手动种植 5 株正式植物，掉落一张［转瞬］墓碑吞噬者。", "rarity": 0, "max_stack": 1},
	"ash_plant_on_grave": {"description": "［灰烬］植物可以种在墓碑上。", "rarity": 1, "max_stack": 1},
	"shooter_cactus_pierce": {"description": "仙人掌的尖刺可以穿透沿途的僵尸，种植花费增加 50 阳光。", "rarity": 1, "max_stack": 1},
	"cactus_stack": {"description": "获得一张 2 级仙人掌。可在已有仙人掌上叠种，每次增加 30% 基础高度和 20% 基础速度，最多叠种 4 次。", "rarity": 3, "max_stack": 1},
	"rainbow_split_pea": {"description": "获得一张 5 级裂荚射手。裂荚射手的速度提高 50%，只向后方射击。", "rarity": RAINBOW_RARITY, "max_stack": 1},
	"z_plant_slow": {"description": "僵尸摧毁植物后，速度降低 18%，每名僵尸只触发一次。", "rarity": 1, "max_stack": 1},
	"z_damage": {"description": "僵尸受到的伤害增加 12%。", "rarity": 0, "max_stack": 1},
	"z_isolated": {"description": "周围一格没有其他僵尸时，僵尸受到的伤害增加 36%。", "rarity": 1, "max_stack": 1},
	"z_bite_pause": {"description": "僵尸第一次啃食后停顿 3 秒。", "rarity": 0, "max_stack": 1},
	"z_crowded": {"description": "同一格有至少 5 个僵尸时，该格僵尸的啃食速度降低 40%。", "rarity": 0, "max_stack": 1},
	"z_projectile": {"description": "僵尸受到的投射物伤害增加 30%。", "rarity": 0, "max_stack": 1},
	"z_slow": {"description": "所有僵尸的速度降低 10%。", "rarity": 1, "max_stack": 1},
	"z_no_imp": {"description": "（红眼）伽刚特尔无法投掷小鬼，且受到的伤害增加 25%。", "rarity": 0, "max_stack": 1},
	"z_chilled_damage": {"description": "被减速的僵尸受到的伤害增加 15%。", "rarity": 0, "max_stack": 1},
	"z_spore": {"description": "僵尸受到的孢子伤害增加 35%。", "rarity": 0, "max_stack": 1},
	"first_mower_sun": {"description": "本局第一辆出动的推车每击杀一名僵尸，掉落 150 阳光。", "rarity": 0, "max_stack": 1},
	"cheap_plants": {"description": "随机获得 4 张基础价格不高于 25 阳光的植物卡。", "rarity": 0, "max_stack": 1},
	"free_cooldowns": {"description": "每关前 5 次种植可忽略种植冷却。", "rarity": 0, "max_stack": 1},
	"shovel_cooldown": {"description": "铲除植物时，该植物卡减少 100% 当前冷却。", "rarity": 1, "max_stack": 1},
	"slot_two": {"description": "本局永久增加 2 个出战卡槽，最多 12 个。", "rarity": 3, "max_stack": 1},
	"four_boxes": {"description": "普通战斗结算时，词条匣候选由三选一改为四选一。", "rarity": 1, "max_stack": 1},
	"shop_discount": {"description": "商店商品价格打七折。出战卡槽除外。", "rarity": 1, "max_stack": 1},
	"choose_two": {"description": "立即从 5 张植物卡中选择 2 张。", "rarity": 0, "max_stack": 1},
	"choose_library": {"description": "立即从植物库选择一张植物卡。", "rarity": 0, "max_stack": 1},
	"purple_six": {"description": "立即获得所有紫卡。", "rarity": 3, "max_stack": 1},
	"plant_level_three": {"description": "立即获得一张 2 级植物卡。", "rarity": 0, "max_stack": 1},
	"plant_level_four": {"description": "立即获得一张 3 级植物卡。", "rarity": 1, "max_stack": 1},
	"first_cooldown": {"description": "第一卡槽的植物种植冷却减少 20%。", "rarity": 0, "max_stack": 1},
	"first_speed": {"description": "第一卡槽的植物速度提高 20%。", "rarity": 0, "max_stack": 1},
	"first_health": {"description": "第一卡槽的植物最大生命提高 50%。", "rarity": 0, "max_stack": 1},
	"first_attack": {"description": "第一卡槽的植物攻击力提高 25%。", "rarity": 0, "max_stack": 1},
	"silver_interest": {"description": "关末每持有 15 枚银币，获得 1 枚基础银币，不设上限。", "rarity": 0, "max_stack": 1},
	"silver_spending": {"description": "每累计花费 200 阳光，获得 1 枚银币。", "rarity": 0, "max_stack": 1},
	"silver_mower_safe": {"description": "本场战斗若未失去生命，胜利后获得你拥有银币的12%。", "rarity": 0, "max_stack": 1},
	"silver_fifteen": {"description": "立即获得 50 枚基础银币。正式远征商店不会出售此词条。", "rarity": 0, "max_stack": 1},
	"silver_garg": {"description": "伽刚特尔必定掉落 30 枚银币。", "rarity": 0, "max_stack": 1},
	"silver_no_eaten": {"description": "战斗结束时，若没有植物死亡（产出也算）：翻倍你当前的银币", "rarity": 3, "max_stack": 1},
	"silver_graves": {"description": "获得一张墓碑吞噬者。每吞噬一个墓碑，掉落 6 枚银币。", "rarity": 1, "max_stack": 1},
	"silver_remove": {"description": "从三张已拥有的植物卡中移除一张，然后获得 70~110 枚银币。", "rarity": 1, "max_stack": 1},
	"silver_double": {"description": "立即获得等于当前银币数的银币。", "rarity": 3, "max_stack": 1},
	"silver_shop": {"description": "立即获得 25枚银币，此后每次进入商店时再获得45枚银币", "rarity": 0, "max_stack": 1},
	"silver_power": {"description": "每持有 100 枚银币，所有植物伤害提高 5%，不设上限。", "rarity": 1, "max_stack": 1},
	"silver_corn_kill": {"description": "获得一张玉米投手，每有一个黄油成功命中僵尸，掉落 1 ~3枚银币", "rarity": 0, "max_stack": 1},
	"nut_tall": {"description": "坚果墙种下 30 秒后成长为高坚果，并恢复全部生命。", "rarity": 0, "max_stack": 1},
	"nut_cards": {"description": "获得两张随机［坚果］植物卡。", "rarity": 1, "max_stack": 1},
	"nut_healthy": {"description": "［坚果］的最大生命值提高 70%，种植冷却时间提高 100%。", "rarity": 0, "max_stack": 1},
	"nut_pay_heal": {"description": "［坚果］生命低于 70% 时，花费 25 阳光恢复 30% 最大生命，每株冷却 15 秒。", "rarity": 0, "max_stack": 1},
	"nut_discount": {"description": "［坚果］的种植花费减少 50 阳光。", "rarity": 3, "max_stack": 1},
	"nut_ash": {"description": "［坚果］每受到一次［灰烬］能力覆盖，最大生命值提高 15%，可无限叠加。", "rarity": 0, "max_stack": 1},
	"nut_bite_cooldown": {"description": "每株［坚果］每承受 1 次啃食，随机一张正在冷却的植物卡剩余冷却减少 0.5 秒。", "rarity": 3, "max_stack": 1},
	"nut_regen": {"description": "［坚果］每秒恢复最大生命的 1%。", "rarity": 1, "max_stack": 1},
	"nut_armor": {"description": "生命高于 40% 时，［坚果］获得 30% 伤害减免。", "rarity": 0, "max_stack": 1},
	"nut_sparse": {"description": "场上的［坚果］数量不超过 3 时，其最大生命提高 100%。", "rarity": 0, "max_stack": 1},
	"nut_fleeting": {"description": "［坚果］进场时掉落1~3张随机［转瞬］植物卡。", "rarity": 1, "max_stack": 1},
	"shooter_seed_four": {"description": "每用普通卡种下 4 株［射手］，获得一张随机［射手］［转瞬］卡。", "rarity": 1, "max_stack": 1},
	"shooter_count": {"description": "场上每有一株［射手］，所有［射手］的速度提高 1%。", "rarity": 0, "max_stack": 1},
	"shooter_speed": {"description": "［射手］的速度提高 10%。", "rarity": 0, "max_stack": 1},
	"shooter_left": {"description": "第一列的［射手］速度提高 20%。", "rarity": 1, "max_stack": 1},
	"shooter_double_grow": {"description": "双发射手每次射击都有 1% 概率进化为机枪射手。", "rarity": 1, "max_stack": 1},
	"shooter_pea_grow": {"description": "豌豆射手每次射击都有 0.8% 概率进化为机枪射手。", "rarity": 3, "max_stack": 1},
	"shooter_pea_timed": {"description": "豌豆射手种下 30 秒后成长为双发射手。", "rarity": 1, "max_stack": 1},
	"shooter_cattail": {"description": "获得一张香蒲。香蒲能种植在花盆上，香蒲每经历5场战斗，等级+1。", "rarity": 3, "max_stack": 1},
	"shooter_gatling": {"description": "获得双发射手和机枪射手各一张。机枪射手每轮发射 5 发豌豆。", "rarity": 1, "max_stack": 1},
	"shooter_ice": {"description": "获得一张三线射手，三线射手发射寒冰豌豆。", "rarity": 0, "max_stack": 1},
	"support_neighbor_discount": {"description": "选一张已有植物卡获得［支援］：左右相邻卡槽的植物花费各减少 25 阳光。", "rarity": 1, "max_stack": 1},
	"support_shooter_speed": {"description": "所有［射手］获得［支援］：每带上一张［射手］卡，所有植物的速度提高 10%。", "rarity": 0, "max_stack": 1},
	"support_sun_speed": {"description": "出战卡槽每有一张［支援］卡，［阳光］植物的速度提高 10%。", "rarity": 0, "max_stack": 1},
	"support_nut_guard": {"description": "出战卡槽每有一张［支援］卡，［坚果］的伤害减免提高 10 个百分点，最高 100%。", "rarity": 0, "max_stack": 1},
	"support_sun_pair": {"description": "随机获得两种植物，各自获得［支援］：每关开局额外获得 50 阳光。", "rarity": 0, "max_stack": 1},
	"support_sun_trade": {"description": "每关开局扣除 100 阳光。随机获得一张植物卡并赋予［支援］：每关开局额外获得 300 阳光。", "rarity": 1, "max_stack": 1},
	"support_coffee": {"description": "咖啡豆获得［支援］：带入出战卡槽时，所有［菇］的速度提高 25%。", "rarity": 0, "max_stack": 1},
	"support_all_speed": {"description": "所有植物获得［支援］：每带上一张植物卡，所有植物的速度提高 2%。", "rarity": 2, "max_stack": 1},
	"shooter_support": {"description": "获得一张三线射手。三线射手获得［支援］：带入出战卡槽时，所有［射手］速度提高 20%，无需种植。", "rarity": 0, "max_stack": 1},
	"shooter_cards": {"description": "获得三张随机［射手］植物卡。", "rarity": 0, "max_stack": 1},
	"shooter_split": {"description": "获得一张裂荚射手。种下时变为另一株适合该格的随机［射手］，比裂荚射手随机高0~3  级。", "rarity": 0, "max_stack": 1},
	"shooter_star": {"description": "获得一张杨桃。杨桃获得成长：每60s，体积+15%，每次攻击多发射一次星星。", "rarity": 0, "max_stack": 1},
	"shooter_star_cycle": {"description": "杨桃每攻击 4 次，额外向周围发射 30 颗星星。", "rarity": 1, "max_stack": 1},
	"shooter_starburst": {"description": "种下杨桃时，立刻向各个方向发射两轮共 120 发小星星。", "rarity": 0, "max_stack": 1},
	"pult_cherry": {"description": "西瓜投手的速度降低 30%，每次投掷有 10% 概率改为投掷樱桃炸弹。", "rarity": 1, "max_stack": 1},
	"pult_cards": {"description": "随机获得三张［投手］植物卡。", "rarity": 1, "max_stack": 1},
	"pult_cabbage_butter": {"description": "卷心菜投手每次攻击有 25% 概率额外投掷黄油。", "rarity": 1, "max_stack": 1},
	"pult_cabbage_purchase": {"description": "每场战斗可花费 1000 阳光强化卷心菜投手，使其本场每次额外投掷一颗卷心菜。每买一次，下次价格提高 50%。", "rarity": 1, "max_stack": 1},
	"pult_cabbage_support": {"description": "获得随机一张你未拥有的[投手]植物，且玉米投手和西瓜投手获得［支援］：每带入一种，卷心菜投手每次额外投掷一颗卷心菜。", "rarity": 0, "max_stack": 1},
	"pult_hit_sun": {"description": "每当一名僵尸受到［投手］伤害，有 10% 概率掉落一枚 15 阳光。", "rarity": 1, "max_stack": 1},
	"pult_melon_grow": {"description": "西瓜投手每次投掷有 5% 概率成长为冰瓜投手。", "rarity": 0, "max_stack": 1},
	"pult_as_shooter": {"description": "所有［投手］同时视为［射手］，[坚果]，[一次性]，[灰烬]。", "rarity": 2, "max_stack": 1},
	"pult_solo_level": {"description": "出战卡槽只有一种［投手］时，该植物本关临时提升 3 级，最高 5 级。", "rarity": 0, "max_stack": 1},
	"pult_cabbage_disarm": {"description": "获得一张卷心菜投手。卷心菜投手每次命中有18% 概率击落目标的一件防具。", "rarity": 0, "max_stack": 1},
	"ash_cooldown": {"description": "［灰烬］每击杀一名僵尸，同名卡片的剩余冷却减少 1.5%，单次能力最多减少 45%。", "rarity": 1, "max_stack": 1},
	"ash_no_crater": {"description": "毁灭菇爆炸后不再留下土坑。", "rarity": 0, "max_stack": 1},
	"ash_doom_sun": {"description": "毁灭菇每炸死一名僵尸，在其位置掉落 25 阳光。", "rarity": 1, "max_stack": 1},
	"ash_corn_shell": {"description": "玉米投手每次攻击有 1.5% 概率抛出一枚加农炮炮弹。", "rarity": 1, "max_stack": 1},
	"ash_cob_pair": {"description": "获得玉米投手和玉米加农炮各一张。玉米加农炮的速度提高 10%。", "rarity": 0, "max_stack": 1},
	"ash_chili_copy": {"description": "火爆辣椒的能力发动时，有 50% 概率掉落一张同名［转瞬］卡。", "rarity": 0, "max_stack": 1},
	"ash_cards": {"description": "获得三张随机［灰烬］植物卡。", "rarity": 1, "max_stack": 1},
	"ash_chili_cooldown": {"description": "火爆辣椒发动能力时，其他植物卡的剩余冷却减少 25%。", "rarity": 0, "max_stack": 1},
	"ash_cherry_trade": {"description": "樱桃炸弹每爆炸一次，本关种植冷却减少 10 秒，售价增加 50 阳光。冷却最低为 0 秒。", "rarity": 0, "max_stack": 1},
	"ash_cherry_speed": {"description": "樱桃炸弹爆炸时，所有植物的速度提高20%，持续 15 秒。再次触发会刷新时长。", "rarity": 0, "max_stack": 1},
	"ash_cob_sun": {"description": "加农炮炮弹爆炸时，场上所有［阳光］植物立即额外生产一次阳光。", "rarity": 0, "max_stack": 1},
	"ash_cob_support": {"description": "获得一张玉米加农炮。玉米加农炮获得［支援］：带入出战卡槽时，玉米投手投掷黄油的概率增加 25 个百分点。", "rarity": 1, "max_stack": 1},
	"ash_cherry_mine": {"description": "获得一张樱桃炸弹。樱桃炸弹爆炸后，在原地留下一个已出土的土豆雷。", "rarity": 1, "max_stack": 1},
	"ash_cherry_fleeting": {"description": "樱桃炸弹每炸死一名僵尸，掉落一张随机［转瞬］植物卡。", "rarity": 3, "max_stack": 1},
	"potato_kill_refresh": {"description": "获得一张5级土豆雷。", "rarity": 1, "max_stack": 1},
	"potato_safe_arming": {"description": "获得一张土豆雷。土豆雷布雷期间，僵尸无法啃食，会直接走过去。", "rarity": 0, "max_stack": 1},
	"hypno_enhanced": {"description": "被魅惑菇魅惑的僵尸，生命值（含现有护甲）和攻击速度均提高 100%。", "rarity": 0, "max_stack": 1},
	"hypno_cooldown_speed": {"description": "场上有被魅惑菇魅惑的僵尸时，所有出战植物卡的冷却速度提高 50%。", "rarity": 0, "max_stack": 1},
	"squash_kill_refresh": {"description": "获得一张窝瓜，窝瓜压死僵尸时，立即结束同名卡的冷却。", "rarity": 1, "max_stack": 1},
	"squash_longest_cooldown": {"description": "获得一张窝瓜。窝瓜落地时，使剩余冷却最长的一张植物卡的剩余冷却减少 80%。", "rarity": 3, "max_stack": 1},
	"single_use_cards": {"description": "获得三张随机［一次性］植物卡。", "rarity": 0, "max_stack": 1},
	"kelp_cooldown": {"description": "获得一张缠绕海草。缠绕海草的种植冷却减少50%。", "rarity": 0, "max_stack": 1},
	"ice_shroom_cooldown": {"description": "寒冰菇的种植冷却减少 15 秒。", "rarity": 0, "max_stack": 1},
	"ice_shroom_discount": {"description": "本局每发动一次寒冰菇，出战卡槽内所有植物的售价累计减少 5 阳光，最低为 0。", "rarity": 1, "max_stack": 1},
	"blover_butter": {"description": "获得一张三叶草。三叶草发动时，向每个敌方僵尸各投掷一块黄油。", "rarity": 1, "max_stack": 1},
	"utility_pot_first": {"description": "每个花盆上种下的第一株植物，速度提高 20%。", "rarity": 0, "max_stack": 1},
	"utility_lily_guard": {"description": "种在睡莲上的植物速度提高20%。", "rarity": 0, "max_stack": 1},
	"utility_chomper_sun": {"description": "获得一张大嘴花，大嘴花消化完一名僵尸时，此僵尸每有200生命值（包含护甲），掉落 1 枚 25 的阳光。", "rarity": 0, "max_stack": 1},
	"utility_chomper_reach": {"description": "获得一张大嘴花，大嘴花可同时吞食最多3个僵尸（需要僵尸在同一格）。", "rarity": 0, "max_stack": 1},
	"utility_spike_tire": {"description": "获得地刺和地刺王各一张。每株地刺王首次扎破轮胎时免受伤害。", "rarity": 1, "max_stack": 1},
	"utility_lily_health": {"description": "睡莲的最大生命值增加2000。", "rarity": 1, "max_stack": 1},
	"utility_cards": {"description": "获得三张随机［功能］植物卡。", "rarity": 0, "max_stack": 1},
	"utility_torch_health": {"description": "获得一张火炬树桩。火炬树桩的生命值提升4000。", "rarity": 1, "max_stack": 1},
	"utility_plantern_field": {"description": "获得一张路灯花。路灯花存活时照亮整个战场。", "rarity": 0, "max_stack": 1},
	"utility_coffee_speed": {"description": "咖啡豆可以对任意植物使用，使目标速度提高 20%。每株植物最多获得一次提速。", "rarity": 3, "max_stack": 1},
	"utility_garlic_health": {"description": "获得一张大蒜。大蒜的最大生命值提高 100%。", "rarity": 1, "max_stack": 1},
	"utility_garlic_slow": {"description": "僵尸啃食大蒜后，啃食速度下降40%，持续至离场。", "rarity": 0, "max_stack": 1},
	"utility_umbrella_five": {"description": "获得一张叶子保护伞，叶子保护伞每次触发其效果时，所有正在冷却的植物减少2s冷却。", "rarity": 0, "max_stack": 1},
	"utility_marigold": {"description": "获得一张2级金盏花。", "rarity": 1, "max_stack": 1},
	"mushroom_puff_slow": {"description": "获得一张2级小喷菇，小喷菇的孢子命中时，使僵尸速度降低 50%，持续 3 秒。与寒冰减速共用效果。", "rarity": 1, "max_stack": 1},
	"mushroom_sun_growth": {"description": "获得一张阳光菇，阳光菇的成长时间减少 30 秒，且能进行二次成长：体积+30%，产光+25。", "rarity": 1, "max_stack": 1},
	"mushroom_puff_pierce": {"description": "获得一张小喷菇，小喷菇的孢子能穿过僵尸和铁门，攻击距离提升至一整行", "rarity": 1, "max_stack": 1},
	"mushroom_sun_silver": {"description": "获得一张阳光菇，每株阳光菇成长时，使卡槽所有植物的阳光花费-5，速度+5%。", "rarity": 3, "max_stack": 1},
	"mushroom_fume_push": {"description": "获得一张大喷菇，大喷菇每次攻击时，将攻击范围内的敌方僵尸向后击退 0.1 格。", "rarity": 3, "max_stack": 1},
	"mushroom_fume_day": {"description": "获得一张2级大喷菇，大喷菇在白天保持清醒，可以正常攻击。", "rarity": 0, "max_stack": 1},
	"mushroom_cards": {"description": "获得三张随机［菇］植物卡。", "rarity": 0, "max_stack": 1},
	"mushroom_scaredy_aura": {"description": "获得一张胆小菇，场上每有一株正在害怕的胆小菇，场上所有植物速度提高 10%。", "rarity": 1, "max_stack": 1},
	"mushroom_sea_fast": {"description": "获得一张5级海喷菇。海喷菇的速度提高 100%。", "rarity": 0, "max_stack": 1},
	"mushroom_scaredy_free": {"description": "获得一张胆小菇，胆小菇的攻击方式改为和大喷菇相同，但攻击距离仍为一整行。", "rarity": 1, "max_stack": 1},
	"mushroom_doom_crater": {"description": "获得一张毁灭菇，毁灭菇的种植冷却减少 20%。场上每有一个爆炸留下的土坑，所有植物的速度提高20%。", "rarity": 1, "max_stack": 1},
	"mushroom_gloom_pair": {"description": "获得大喷菇和忧郁菇各一张。忧郁菇的速度提高20%。", "rarity": 1, "max_stack": 1},
	"mushroom_magnet_field": {"description": "获得一张磁力菇。磁力菇的吸铁范围扩大至全屏。", "rarity": 1, "max_stack": 1},
}
const WEIGHTS := [6.0, 3.0, 1.0, 0.45, 0.15]
const SILVER_DROP_CHANCE := 0.60
const GOLD_DROP_CHANCE := 0.03
const GOLD_PICKUP_VALUE := 100
const SHOP_REFRESH_PRICE := 30
const SLOT_PRICE := 20
const PLANT_PRICE := 36
const RELIC_PRICES := [42, 54, 88]
const SHOP_BOX_MIN_PRICE := 40
const SHOP_BOX_MAX_PRICE := 100
const EXPEDITION_SPAWN_BONUS := 0.10
const SILVER_BONUS_DIVISOR := 5

static func relic_shop_price(rarity: int) -> int:
	return RELIC_PRICES[mini(rarity, RELIC_PRICES.size() - 1)]


static func silver_attack_multiplier(balance: int) -> float:
	@warning_ignore("integer_division")
	var steps := maxi(0, balance) / SILVER_POWER_STEP
	return 1.0 + steps * SILVER_POWER_PERCENT / 100.0


static func plant_interval_multiplier(level: int) -> float:
	return 1.0 / (1.0 + 0.20 * (level - 1))

static func plant_level_cooldown(base_cooldown: float, level: int) -> float:
	return base_cooldown * (1.0 - 0.10 * (level - 1))

static func plant_level_price(price: int, level: int) -> int:
	return maxi(0, price - (level - 1) * 25)

static func plant_level_name(base_name: String, level: int) -> String:
	return "%s（等级%d）" % [base_name, level] if level > 1 else base_name

static func plant_level_color(level: int, on_paper := false, fallback := Color.WHITE) -> Color:
	if level < 2 or level > MAX_PLANT_LEVEL:
		return fallback
	return (PLANT_LEVEL_PAPER_COLORS if on_paper else PLANT_LEVEL_COLORS)[level - 2]


static func plant_level_outline_color(level: int, fallback := Color("#201a17")) -> Color:
	return PLANT_LEVEL_OUTLINES[level - 2] if level >= 2 and level <= MAX_PLANT_LEVEL else fallback


static func round_sun_gain(amount: int) -> int:
	return snappedi(amount, 5)

static func refund_sun_values(amount: int) -> Array[int]:
	var values: Array[int] = []
	var remaining := round_sun_gain(amount)
	while remaining >= 25:
		values.append(25)
		remaining -= 25
	while remaining >= 15:
		values.append(15)
		remaining -= 15
	# Two 15-point suns can replace a 25-point sun and a 5-point remainder.
	if remaining == 5 and values.has(25):
		values.erase(25)
		values.append(15)
		values.append(15)
	elif remaining > 0:
		values.append(remaining)
	return values

static func chapter(level: int) -> int:
	return floori(level / 4.0)

static func has_sky(level: int) -> bool:
	return chapter(level) not in [1, 3]

static func compatible(plant: int, level: int, terrain := -1) -> bool:
	var area := chapter(level) if terrain < 0 else terrain
	if plant in [17, 20, 25, 44]:
		return area in [2, 3]
	if plant == 34:
		return area == 4
	# Daytime sleep is handled when a mushroom is planted, not when choosing cards.
	return true

static func level_data(level: int, terrain := -1, legacy_level := -1) -> ResourceLevelData:
	var result := ResourceLevelData.new()
	var area := chapter(level) if terrain < 0 else terrain
	var tuning := clampi(level if legacy_level < 0 else legacy_level, 0, MULTIPLIER.size() - 1)
	const SCENES := MainSceneRegistry.MainScenes
	result.game_sences = [SCENES.MainGameFront, SCENES.MainGameFront,
		SCENES.MainGameBack, SCENES.MainGameBack, SCENES.MainGameRoof][area]
	result.game_BG = ConstLevelData.GameBg.values()[area]
	result.game_BGM = ConstLevelData.GameBGM.values()[area]
	result.is_day = area not in [1, 3]
	result.is_day_sun = result.is_day
	result.is_fog = area == 3
	result.is_bungi = level in [15, 19]
	result.is_have_tombston = area == 1
	result.init_tombstone_num = 2 if result.is_have_tombston else 0
	result.start_sun = SUN[area]
	result.max_wave = 10
	result.zombie_multy = MULTIPLIER[tuning]
	result.zombie_refresh_types.assign(ZOMBIES[tuning])
	if area in [2, 3]:
		result.additional_refresh_zombie_types.append(CharacterRegistry.ZombieType.Z011Duckytube)
	result.additional_refresh_zombie_types.append(CharacterRegistry.ZombieType.Z025Imp)
	result.can_choosed_card = true
	result.look_show_zombie = true
	result.save_game_name = "rl_%02d" % (level + 1)
	return result

static func draw(pool: Array, weights: PackedFloat32Array, rng: RandomNumberGenerator, count: int) -> Array:
	var result := []
	for index in range(mini(count, pool.size())):
		var choice := rng.rand_weighted(weights)
		result.append(pool.pop_at(choice))
		weights.remove_at(choice)
	return result
