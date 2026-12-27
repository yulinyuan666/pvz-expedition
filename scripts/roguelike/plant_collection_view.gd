extends "res://scripts/roguelike/expedition_paper.gd"

const CARD_SCALE := 1.24

var scroll: ScrollContainer
var grid: GridContainer
var collection_title: Label
var detail: VBoxContainer
var owned_title := ""
var scroll_before_detail := 0


func _ready() -> void:
	name = "ExpeditionPlantCollection"
	build_route_sheet()
	layer = 96


func display(owned: Array[int]) -> void:
	owned_title = "本局植物　%d 种" % owned.size()
	var header := route_title(box, owned_title)
	collection_title = header.get_child(0)
	collection_title.name = "CollectionTitle"
	route_back(header, close)

	scroll = ScrollContainer.new()
	scroll.name = "CollectionScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	style_scrollbar(scroll.get_v_scroll_bar())

	grid = GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	var ordered := owned.duplicate()
	ordered.sort()
	for id: int in ordered:
		if AllCards.all_plant_card_prefabs.has(id):
			add_card(grid, id)


func add_card(cards: GridContainer, id: int) -> void:
	var tile := Button.new()
	tile.name = "OwnedPlant_%d" % id
	tile.accessibility_name = Rules.PLANTS[id]
	tile.custom_minimum_size = Vector2(104, 166)
	tile.pressed.connect(show_plant_details.bind(id))
	style_paper_button(tile)
	cards.add_child(tile)
	var level := RoguelikeRun.plant_level(id)
	var card: Card = AllCards.all_plant_card_prefabs[id].duplicate()
	tile.add_child(card)
	card.position = Vector2(21, 7)
	card.scale = Vector2.ONE * CARD_SCALE
	card.sun_cost = Rules.plant_level_price(card.sun_cost, level)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Control in card.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.button.hide()
	card.update_expedition_support()
	var donors := RoguelikeRun.grafts_for(id)
	var title := String(Rules.PLANTS.get(id, card.name))
	var inline_icons := donors.size() <= 2 and title.length() <= 4
	var caption := ink_label(tile, title, 13)
	var grade := ink_label(tile, "%d 级" % level, 13)
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grade.position = Vector2(0, 121)
	grade.size.x = 104
	grade.add_theme_color_override("font_color", Rules.plant_level_color(level, true, INK))
	caption.add_theme_color_override("font_color", Rules.plant_level_color(level, true, INK))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -65
	caption.offset_bottom = -46
	if inline_icons:
		caption.offset_right = -20 * donors.size()
	for index in donors.size():
		var icon := TextureRect.new()
		icon.texture = preload("res://scripts/roguelike/expedition_graft_visual.gd").texture_for(donors[index])
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(21, 21)
		if inline_icons:
			icon.position = Vector2(99 - (donors.size() - index) * 20, 99)
		else:
			icon.position = Vector2(52 - donors.size() * 12 + index * 24, 140)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(icon)


func show_plant_details(id: int) -> void:
	scroll_before_detail = scroll.scroll_vertical
	grid.hide()
	collection_title.text = Rules.PLANTS[id]
	detail = VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 12)
	scroll.add_child(detail)
	scroll.set_deferred("scroll_vertical", 0)
	var registry: CharacterRegistry = Global.character_registry
	var level := RoguelikeRun.plant_level(id)
	if not RoguelikeRun.can_host_grafts(id):
		ink_label(detail, "紫卡不可嫁接", 17)
	var donors := RoguelikeRun.grafts_for(id)
	var stats := preload("res://scripts/roguelike/plant_upgrade_comparison.gd").stats(id, level)
	var plant_scene: PackedScene = registry.get_plant_info(id, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var model := plant_scene.instantiate()
	var hp := model.get_node_or_null("%HpComponent") as HpComponent
	var base_health: int = hp.max_hp if hp != null else 0
	model.free()
	ink_label(detail, "%d 级　阳光 %d　速度 %.2f　种植冷却 %.2f 秒" % [
		level, stats.cost, RoguelikeRun.almanac_plant_speed(id, level), stats.cooldown], 19)
	if base_health > 0:
		var graft_health := 4000 * (donors.count(4) + donors.count(24))
		ink_label(detail, "基础生命 %d%s" % [base_health, "　嫁接生命 +%d" % graft_health if graft_health > 0 else ""], 17)
	var tags := RoguelikeRun.plant_tags(id)
	if not tags.is_empty():
		ink_label(detail, "分类　" + "　".join(tags), 17)
	Global.global_read_data.ensure_almanac_loaded()
	var key: String = registry.get_plant_info(id, CharacterRegistry.PlantInfoAttribute.PlantName)
	var entry: Dictionary = Global.global_read_data.data_almanac.get("Plant", {}).get(key, {})
	var description := ink_label(detail, str(entry.get("描述", "")), 17)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label in entry.get("参数", {}):
		ink_label(detail, "%s　%s" % [label, entry["参数"][label]], 17)
	if not donors.is_empty():
		ink_label(detail, "已嫁接", 20)
		for donor: int in donors:
			var graft := ink_label(detail, RoguelikeRun.Grafts.title(donor) + "　" + RoguelikeRun.Grafts.description(donor), 17)
			graft.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func close() -> void:
	if is_instance_valid(detail):
		detail.hide()
		detail.queue_free()
		detail = null
		grid.show()
		collection_title.text = owned_title
		scroll.set_deferred("scroll_vertical", scroll_before_detail)
		return
	submitted.emit(null)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
