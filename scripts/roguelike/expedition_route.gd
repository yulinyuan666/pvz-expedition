extends RefCounted

const ACT_DEPTHS := [15, 15, 8]
const ACT_STARTS := [0, 15, 30]
const ACTS := 3
const LEVEL_COUNT := 38
const COLUMNS := 7
const CENTER := 3
const ENTRIES := [0, 2, 4, 6]
const COMPLETE_PATHS := 7
const FIRST_SHOP_DEPTH := 5
const CHEST_DEPTH := 7
const LABELS := {"battle": "普通战斗", "elite": "困难战斗", "boss": "首领",
	"shop": "商店", "camp": "火堆", "mystery": "问号", "event": "事件", "chest": "宝箱"}
const BATTLE_KINDS := ["battle", "elite", "boss"]


static func act(index: int) -> int:
	if index >= ACT_STARTS[2]:
		return 2
	return int(index >= ACT_STARTS[1])


static func offset(index: int) -> int:
	return index - int(ACT_STARTS[act(index)])


static func address(index: int) -> String:
	return "%d-%d" % [act(index) + 1, offset(index) + 1]


static func terrain(index: int) -> int:
	var chapter := act(index)
	if chapter == 2:
		return 4
	return chapter * 2 + int(offset(index) > CHEST_DEPTH)


static func terrain_label(chapter: int, backgrounds: Array) -> String:
	var first := int(ACT_STARTS[chapter])
	var last := first + int(ACT_DEPTHS[chapter]) - 1
	var first_name: String = backgrounds[terrain(first)]
	return first_name if chapter == 2 else "%s / %s" % [first_name, backgrounds[terrain(last)]]


static func reveal_mystery(run_seed: int, index: int, lane: int) -> String:
	var pick := RandomNumberGenerator.new()
	pick.seed = hash([run_seed, index, lane, "mystery"])
	var roll := pick.randi_range(1, 100)
	if roll <= 20:
		return "battle"
	if roll <= 25 and (act(index) != 0 or offset(index) >= FIRST_SHOP_DEPTH):
		return "shop"
	return "event"


static func build(run_seed: int, act_index: int, box_ids: Array, sparse := false) -> Array[Array]:
	var pick := RandomNumberGenerator.new()
	pick.seed = hash([run_seed, act_index, "vertical-route-38"])
	var length: int = ACT_DEPTHS[act_index]
	for attempt in 96:
		var edges := generate_paths(pick, sparse, length)
		if edges.is_empty():
			continue
		var rows := make_rows(edges)
		if not has_route_choices(rows):
			continue
		if sparse:
			reduce_diagonal_branches(rows, pick)
		if assign_types(rows, pick, act_index, box_ids):
			return rows
	var fallback := make_rows(fallback_paths(length))
	assign_types(fallback, pick, act_index, box_ids)
	return fallback


static func reduce_diagonal_branches(rows: Array[Array], rng: RandomNumberGenerator) -> void:
	var candidates := []
	var incoming: Array[Dictionary] = []
	for depth in rows.size() - 1:
		var arrivals := {}
		incoming.append(arrivals)
		for node: Dictionary in rows[depth]:
			for lane: int in node.next:
				arrivals[lane] = int(arrivals.get(lane, 0)) + 1
				if lane != node.lane:
					candidates.append([depth, node, lane])
	var to_remove := roundi(candidates.size() * 0.20)
	shuffle_with(candidates, rng)
	for candidate: Array in candidates:
		if to_remove == 0:
			return
		var depth: int = candidate[0]
		var node: Dictionary = candidate[1]
		var lane: int = candidate[2]
		if node.next.size() <= 1 or incoming[depth][lane] <= 1:
			continue
		node.next.erase(lane)
		incoming[depth][lane] -= 1
		to_remove -= 1


static func fallback_paths(length: int) -> Array[Dictionary]:
	var edges: Array[Dictionary] = []
	for depth in length - 1:
		edges.append({})
	for entry: int in ENTRIES:
		var source := entry
		for depth in length - 1:
			var target := clampi(entry, CENTER - (length - 2 - depth), CENTER + (length - 2 - depth))
			edges[depth][Vector2i(source, target)] = true
			source = target
	return edges


static func generate_paths(pick: RandomNumberGenerator, sparse: bool, length: int) -> Array[Dictionary]:
	var edges: Array[Dictionary] = []
	for depth in length - 1:
		edges.append({})
	var starts: Array = ENTRIES.duplicate()
	for extra in COMPLETE_PATHS - ENTRIES.size():
		starts.append(ENTRIES[pick.randi_range(0, ENTRIES.size() - 1)])
	shuffle_with(starts, pick)
	for column: int in starts:
		var path: Array[int] = [column]
		if not extend_path(path, edges, pick, sparse, length):
			return []
		for depth in length - 1:
			edges[depth][Vector2i(path[depth], path[depth + 1])] = true
	return edges


static func extend_path(path: Array[int], edges: Array[Dictionary], pick: RandomNumberGenerator, sparse: bool, length: int) -> bool:
	if path.size() == length:
		return path[-1] == CENTER
	var depth := path.size() - 1
	var source := path[-1]
	var options: Array[int] = []
	for target in range(maxi(0, source - 1), mini(COLUMNS, source + 2)):
		if absi(target - CENTER) > length - path.size() - 1:
			continue
		if not crosses(source, target, edges[depth]):
			options.append(target)
	shuffle_with(options, pick)
	if sparse and source in options and pick.randf() < 0.16:
		options.erase(source)
		options.push_front(source)
	for target in options:
		path.append(target)
		if extend_path(path, edges, pick, sparse, length):
			return true
		path.pop_back()
	return false


static func crosses(source: int, target: int, edges: Dictionary) -> bool:
	for edge: Vector2i in edges:
		if (source - edge.x) * (target - edge.y) < 0:
			return true
	return false


static func shuffle_with(items: Array, pick: RandomNumberGenerator) -> void:
	for index in range(items.size() - 1, 0, -1):
		var other := pick.randi_range(0, index)
		var item: Variant = items[index]
		items[index] = items[other]
		items[other] = item


static func make_rows(edges: Array[Dictionary]) -> Array[Array]:
	var rows: Array[Array] = []
	for depth in edges.size():
		var row: Array[Dictionary] = []
		for column in COLUMNS:
			var next: Array[int] = []
			for edge: Vector2i in edges[depth]:
				if edge.x == column:
					next.append(edge.y)
			if not next.is_empty():
				next.sort()
				row.append({"lane": column, "next": next, "kind": "battle", "box": ""})
		rows.append(row)
	rows.append([{"lane": CENTER, "next": [], "kind": "boss", "box": ""}])
	return rows


static func has_route_choices(rows: Array[Array]) -> bool:
	var forks := 0
	for depth in rows.size() - 1:
		if rows[depth].size() < 3:
			return false
		for node: Dictionary in rows[depth]:
			forks += int(node.next.size() > 1)
	return forks >= (4 if rows.size() > 8 else 2)


static func assign_types(rows: Array[Array], rng: RandomNumberGenerator, chapter: int, box_ids: Array) -> bool:
	var available: Array[Dictionary] = []
	for depth in range(1, rows.size() - 2):
		if chapter < 2 and depth == CHEST_DEPTH:
			continue
		for node: Dictionary in rows[depth]:
			available.append({"depth": depth, "node": node})
	var elite_count := rng.randi_range(6, 8) if chapter < 2 else rng.randi_range(3, 4)
	var mystery_count := rng.randi_range(11, 13) if chapter < 2 else rng.randi_range(3, 4)
	var camps := (6 if chapter < 2 else 0) + rows[-2].size() + 1
	var shops := 2 if chapter < 2 else 1
	if available.size() < elite_count + mystery_count + camps + shops:
		return false

	shuffle_with(available, rng)
	var elite_candidates := available.duplicate()
	var elites: Array[Dictionary] = []
	if chapter == 2:
		var safe_lane: int = rows[0][0].lane
		var safe_nodes := []
		for depth in range(1, rows.size() - 2):
			safe_lane = node_at(rows, depth - 1, safe_lane).next[0]
			safe_nodes.append(node_at(rows, depth, safe_lane))
		elite_candidates = available.filter(func(item: Dictionary): return item.node not in safe_nodes)
		if elite_candidates.size() < elite_count:
			return false
		for first: Dictionary in elite_candidates:
			var second := elite_candidates.filter(func(item: Dictionary):
				return item.depth == first.depth + 1 and item.node.lane in first.node.next)
			if not second.is_empty():
				elites.assign([first, second[0]])
				break
		if elites.is_empty():
			return false
	for item: Dictionary in elite_candidates:
		if elites.size() == elite_count:
			break
		if item not in elites:
			elites.append(item)
	for elite: Dictionary in elites:
		available.erase(elite)

	var shop_candidates := available.filter(func(item: Dictionary): return chapter != 0 or item.depth >= FIRST_SHOP_DEPTH)
	if shop_candidates.size() < shops:
		return false
	for item: Dictionary in shop_candidates.slice(0, shops):
		item.node.kind = "shop"
		available.erase(item)
	for elite: Dictionary in elites:
		elite.node.kind = "elite"
		if not box_ids.is_empty():
			elite.node.box = box_ids[rng.randi_range(0, box_ids.size() - 1)]
	for i in camps:
		available.pop_back().node.kind = "camp"
	for i in mystery_count:
		available.pop_back().node.kind = "mystery"
	if chapter < 2:
		for node: Dictionary in rows[CHEST_DEPTH]:
			node.kind = "chest"
	for node: Dictionary in rows[-2]:
		node.kind = "shop"
	return true


static func node_at(rows: Array[Array], depth: int, lane: int) -> Dictionary:
	if depth < 0 or depth >= rows.size():
		return {}
	for node: Dictionary in rows[depth]:
		if node.lane == lane:
			return node
	return {}


static func is_reachable(rows: Array[Array], depth: int, previous: int, column: int) -> bool:
	if node_at(rows, depth, column).is_empty():
		return false
	if depth == 0 or previous < 0:
		return true
	return column in node_at(rows, depth - 1, previous).get("next", [])
