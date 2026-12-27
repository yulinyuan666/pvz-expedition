extends RefCounted

const Route := preload("res://scripts/roguelike/expedition_route.gd")
const ENTRIES := {
	"mower": "若全场保住所有小推车",
	"backline": "若最右两列全程禁种并赢下战斗",
	"shovel": "若全场未使用铲子移除植物",
	"slot": "若本场卡槽上限减少 1 格并赢下战斗",
	"variety": "若用普通卡成功种植至少 3 种不同植物",
	"eaten": "若全场被僵尸吃掉的植物不超过 2 株",
	"reserve": "若战斗结束时至少剩余 %d 阳光",
	"coverage": "若战斗结束时场上至少有 20 株存活植物",
}


static func assign_nodes(rows: Array[Array], seed_value: int, layer_index: int) -> void:
	var nodes: Array[Dictionary] = []
	for row in rows:
		for node: Dictionary in row:
			if node.kind == "battle":
				nodes.append(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, layer_index, "bounties"])
	Route.shuffle_with(nodes, rng)
	var picks := ENTRIES.keys()
	Route.shuffle_with(picks, rng)
	for i in mini(3 if layer_index < 2 else 1, nodes.size()):
		nodes[i].bounty = picks[i]


static func reserved_sun(index: int) -> int:
	return 750 * (Route.act(index) + 1)


static func offers_graft(run_seed: int, index: int, lane: int) -> bool:
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([run_seed, index, lane, "bounty-reward"])
	return draw.randf() < 0.5


static func describe(id: String, index: int, graft_reward := false) -> String:
	var condition: String = ENTRIES[id]
	if id == "reserve":
		condition = condition % reserved_sun(index)
	return condition + ("：额外获得一株随机嫁接苗。" if graft_reward else "：额外获得一株随机植物。")


static func progress(id: String, run: Node, game: MainGameManager) -> Dictionary:
	match id:
		"mower":
			return {"text": "推车损失 %d／0" % run.bounty_mowers_lost, "failed": run.bounty_mowers_lost > 0}
		"backline": return {"text": "最右两列禁种已生效"}
		"slot": return {"text": "卡槽上限 −1 已生效"}
		"shovel":
			return {"text": "铲除 %d／0" % run.bounty_shovel_removals, "failed": run.bounty_shovel_removals > 0}
		"variety":
			var count: int = run.battle_plantings.size()
			return {"text": "种植种类 %d／3" % count, "met": count >= 3}
		"eaten":
			var count: int = run.level_plants_eaten
			return {"text": "被吃掉 %d／2" % count, "failed": count > 2}
		"reserve":
			var sun: int = game.card_manager.card_slot_battle.sun_value
			var target := reserved_sun(run.run_data.level_index)
			return {"text": "剩余阳光 %d／%d" % [sun, target], "met": sun >= target}
		"coverage":
			var plants := {}
			run.SunPlantModifiers.visit_plants(game, func(plant: Plant000Base):
				plants[plant.get_instance_id()] = true)
			return {"text": "存活植物 %d／20" % plants.size(), "met": plants.size() >= 20}
	return {}


static func fulfilled(id: String, run: Node, game: MainGameManager) -> bool:
	var state := progress(id, run, game)
	return not state.is_empty() and not state.get("failed", false) and state.get("met", true)
