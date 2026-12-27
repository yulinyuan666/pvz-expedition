extends RefCounted

const Rules := preload("res://scripts/roguelike/roguelike_rules.gd")
const FONT := preload("uid://dqb8lum530s2f")
const DENSITY := 0.90
const TILE_SIZE := Vector2(184, 150) * DENSITY
const INK := Color("#492b1b")
const ACCENT := Color("#80552f")


static func attach(parent: Control, plant: int, before: int, after: int) -> Control:
	var tile := PanelContainer.new()
	tile.name = "PlantUpgradeComparison"
	tile.custom_minimum_size = TILE_SIZE
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#efd4a3")
	style.border_color = Color("#9a7045")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, roundi(8 * DENSITY))
	tile.add_theme_stylebox_override("panel", style)
	parent.add_child(tile)

	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 3)
	tile.add_child(stack)
	add_label(stack, Rules.PLANTS[plant], 18, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(row)
	var previous := stats(plant, before)
	var next := stats(plant, after)
	add_seed(row, plant, before, previous.cost)
	add_label(row, "→", 17, ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	add_seed(row, plant, after, next.cost)
	var values := VBoxContainer.new()
	values.mouse_filter = Control.MOUSE_FILTER_IGNORE
	values.add_theme_constant_override("separation", 2)
	stack.add_child(values)
	add_stat(values, "阳光", str(previous.cost), str(next.cost))
	add_rule(values)
	add_stat(values, "速度", speed_text(previous.speed), speed_text(next.speed))
	add_rule(values)
	add_stat(values, "冷却", number(previous.cooldown) + "秒", number(next.cooldown) + "秒")
	add_graft_stats(values, plant, before, after)
	return tile


static func add_graft_stats(values: VBoxContainer, plant: int, before: int, after: int) -> void:
	var donors := RoguelikeRun.grafts_for(plant)
	if donors.is_empty():
		return
	add_rule(values)
	add_label(values, "嫁接效果", 13, ACCENT)
	var previous := RoguelikeRun.graft_preview_stats(plant, before)
	var next := RoguelikeRun.graft_preview_stats(plant, after)
	for donor: int in donors:
		var name: String = RoguelikeRun.Rules.PLANTS[donor]
		var timing := ""
		if donor == 39:
			var interval := RoguelikeRun.Grafts.MARIGOLD_SECONDS
			timing = "%s–%s → %s–%s秒" % [number(interval.x / previous.speed), number(interval.y / previous.speed),
				number(interval.x / next.speed), number(interval.y / next.speed)]
		elif RoguelikeRun.Grafts.PERIODS.has(donor):
			var base: float = RoguelikeRun.Grafts.PERIODS[donor]
			timing = "%s → %s秒" % [number(base / previous.speed), number(base / next.speed)]
		elif RoguelikeRun.Grafts.COOLDOWNS.has(donor):
			var ratio: float = RoguelikeRun.Grafts.COOLDOWNS[donor] / 30.0
			timing = "%s → %s秒" % [number(previous.mine * ratio), number(next.mine * ratio)]
		var caption := "%s苗　%s" % [name, timing if not timing.is_empty() else "固定效果"]
		add_label(values, caption, 12)


static func stats(plant: int, level: int) -> Dictionary:
	var registry = Global.character_registry
	var cost: int = registry.get_plant_info(plant, CharacterRegistry.PlantInfoAttribute.SunCost)
	var cooldown: float = registry.get_plant_info(plant, CharacterRegistry.PlantInfoAttribute.CoolTime)
	return {
		"cost": RoguelikeRun.plant_price(cost, cost, -1, plant, [], true, level),
		"speed": RoguelikeRun.permanent_plant_speed(plant, level),
		"cooldown": RoguelikeRun.plant_cooldown(plant, cooldown, level, -1, false, true),
	}


static func add_seed(parent: Control, plant: int, level: int, cost: int) -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 1)
	parent.add_child(column)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(38, 54) * DENSITY
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(holder)
	var seed: Card = AllCards.all_plant_card_prefabs[plant].duplicate()
	holder.add_child(seed)
	seed.scale = Vector2.ONE * 0.76 * DENSITY
	seed.sun_cost = cost
	seed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Control in seed.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seed.button.hide()
	add_label(column, "%d级" % level, 12, ACCENT, HORIZONTAL_ALIGNMENT_CENTER)


static func add_label(parent: Control, words: String, font_size: int, color := INK,
		alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", roundi(font_size * DENSITY))
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	label.add_theme_constant_override("outline_size", 0)
	parent.add_child(label)
	return label


static func add_rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = Color("#9a704564")
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


static func number(value: float) -> String:
	return String.num(value, 2)

static func speed_text(value: float) -> String:
	var text := number(value)
	return text if "." in text else text + ".0"


static func add_stat(parent: Control, title: String, before: String, after: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)
	add_label(row, title, 14).custom_minimum_size.x = 29
	add_label(row, before, 14, INK, HORIZONTAL_ALIGNMENT_RIGHT).custom_minimum_size.x = 50
	add_label(row, "→", 14, ACCENT)
	add_label(row, after, 14, INK).custom_minimum_size.x = 50
