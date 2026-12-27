
extends "res://scripts/roguelike/run_panel.gd"

const Settings = preload("res://scripts/roguelike/expedition_spawns.gd")
const Route = preload("res://scripts/roguelike/expedition_route.gd")

var configs := Settings.load_all()
var index := 0
var wave_index := 0
var preview_area := 0
var page := 0
var tabs: VBoxContainer
var status: Label
var draft: Dictionary
var node_selector: OptionButton
var restore_button: Button


func _ready() -> void:
	use_original_style = true
	minimum_width = 905
	super()
	name = "SpawnConsole"
	box.add_theme_constant_override("separation", 7)
	heading("远征出怪控制台")
	var selectors := row()
	selectors.add_child(make_selector("层", Route.ACTS, 0, select_act))
	node_selector = OptionButton.new()
	style_selector(node_selector)
	node_selector.item_selected.connect(select_depth)
	selectors.add_child(node_selector)
	update_node_selector()
	button(selectors, "基础与僵尸池", func(): switch_page(0), 33)
	button(selectors, "逐波与旗帜", func(): switch_page(1), 33)
	tabs = VBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	status = line(box, "", 15, Color("#ead9a5"))
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions := row()
	restore_button = button(actions, "恢复本节点默认", restore_node, 33)
	button(actions, "保存设置", save, 33)
	button(actions, "关闭", close, 33)
	show_page()


func switch_page(target: int) -> void:
	page = target
	show_page()


func select_act(value: int) -> void:
	var depth := mini(Route.offset(index), int(Route.ACT_DEPTHS[value]) - 1)
	index = int(Route.ACT_STARTS[value]) + depth
	update_node_selector()
	select_depth(depth)


func select_depth(value: int) -> void:
	index = int(Route.ACT_STARTS[Route.act(index)]) + value
	preview_area = Route.terrain(index)
	wave_index = 0
	show_page()


func update_node_selector() -> void:
	node_selector.clear()
	for depth in Route.ACT_DEPTHS[Route.act(index)]:
		node_selector.add_item("第 %d 节点" % (depth + 1))
	node_selector.select(Route.offset(index))


func style_selector(control: OptionButton) -> void:
	control.custom_minimum_size = Vector2(100, 32)
	control.add_theme_font_override("font", EXPEDITION_FONT)
	control.add_theme_font_size_override("font_size", 16)


func make_selector(title: String, count: int, selected: int, action: Callable) -> OptionButton:
	var control := OptionButton.new()
	style_selector(control)
	for step in count:
		control.add_item("第 %d %s" % [step + 1, title])
	control.select(selected)
	control.item_selected.connect(action)
	return control


func show_page() -> void:
	for child in tabs.get_children():
		tabs.remove_child(child)
		child.queue_free()
	var address := Route.address(index)
	var depth := Route.offset(index)
	var chapter := Route.act(index)
	var is_chest := chapter < 2 and depth == Route.CHEST_DEPTH
	restore_button.disabled = is_chest or depth == int(Route.ACT_DEPTHS[chapter]) - 2
	if restore_button.disabled:
		draft = {}
		status.text = "节点 %s" % address
		line(tabs, "该节点为宝箱。" if is_chest else "该节点为火堆。", 16)
		return
	draft = Settings.data_at(configs, index)
	configs[address] = draft
	status.text = "正在编辑 %s　同一层同一深度的战斗共用设置" % address
	if page == 0:
		show_base()
	else:
		show_wave()


func field_row(parent: Control) -> HBoxContainer:
	var fields := HBoxContainer.new()
	fields.add_theme_constant_override("separation", 12)
	parent.add_child(fields)
	return fields


func spin(parent: Control, caption: String, value: float, low: float, high: float, step: float,
		change: Callable, zombie_id := 0) -> SpinBox:
	var cell := HBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(cell)
	var label := line(cell, caption, 14, Color("#f6e7bf"))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if zombie_id > 0:
		var icon := TextureRect.new()
		icon.name = "SpawnPortrait%d" % zombie_id
		icon.texture = load("res://assets/image/ui/expedition/spawn_portraits/zombie_%02d.png" % zombie_id)
		if zombie_id == CharacterRegistry.ZombieType.Z030FireGargantuar:
			icon.material = ZombieElementalGargantuar.fire_cutout()
		icon.custom_minimum_size = Vector2(47, 42)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(spacer)
	else:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var input := SpinBox.new()
	input.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	input.custom_minimum_size = Vector2(68, 27)
	input.min_value = low
	input.max_value = high
	input.step = step
	input.value = value
	var value_edit := input.get_line_edit()
	value_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_edit.add_theme_font_override("font", EXPEDITION_FONT)
	value_edit.add_theme_font_size_override("font_size", 15)
	value_edit.add_theme_color_override("font_color", Color("#fff0c8"))
	value_edit.add_theme_color_override("font_selected_color", Color("#fff7df"))
	value_edit.add_theme_color_override("caret_color", Color("#ffdf95"))
	value_edit.add_theme_color_override("selection_color", Color("#566285"))
	var field := StyleBoxFlat.new()
	field.bg_color = Color("#10151f")
	field.border_color = Color("#68718e")
	field.set_border_width_all(1)
	field.set_corner_radius_all(4)
	field.content_margin_left = 5
	field.content_margin_right = 5
	value_edit.add_theme_stylebox_override("normal", field)
	var focused := field.duplicate() as StyleBoxFlat
	focused.bg_color = Color.TRANSPARENT
	focused.border_color = Color("#e0be76")
	value_edit.add_theme_stylebox_override("focus", focused)
	for color in ["up_icon_modulate", "down_icon_modulate", "up_icon_hover_modulate", "down_icon_hover_modulate"]:
		input.add_theme_color_override(color, Color("#e4d7b5"))
	cell.add_child(input)
	input.value_changed.connect(change)
	return input


func toggle(parent: Control, caption: String, value: bool, change: Callable) -> void:
	var check := CheckButton.new()
	check.text = caption
	check.button_pressed = value
	check.add_theme_font_override("font", EXPEDITION_FONT)
	check.add_theme_font_size_override("font_size", 15)
	check.toggled.connect(change)
	parent.add_child(check)


func show_base() -> void:
	var general := field_row(tabs)
	spin(general, "出怪预算 ×", Settings.amount(draft, index, "battle"), 0.1, 12.0, 0.05, set_value.bind("amount"))
	spin(general, "僵尸生命 ×", Settings.health(draft, "battle"), 0.1, 5.0, 0.05, set_value.bind("health"))
	spin(general, "总波数", Settings.wave_count(draft), 2, 30, 1, set_value.bind("wave_count"))
	spin(general, "第一波等待秒数", Settings.number(draft, "opening", 10.0, 0.5, 120), 0.5, 120, 0.5, set_value.bind("opening"))
	var rules := field_row(tabs)
	toggle(rules, "允许提前刷波", bool(draft.get("early", true)), set_value.bind("early"))
	toggle(rules, "旗帜波自动带旗帜僵尸", bool(draft.get("flag_zombie", true)), set_value.bind("flag_zombie"))
	toggle(rules, "允许水下伏兵", bool(draft.get("coral", true)), set_value.bind("coral"))
	spin(rules, "默认波次间隔 ×", Settings.interval(draft, "battle"), 0.25, 4.0, 0.05, set_value.bind("interval"))
	var extras := field_row(tabs)
	toggle(extras, "允许墓碑出怪", bool(draft.get("graves", true)), set_value.bind("graves"))
	spin(extras, "提前刷波最短秒数", Settings.number(draft, "minimum", 5, 0.5, 90), 0.5, 90, 0.5, set_value.bind("minimum"))
	spin(extras, "每旗最多蹦极僵尸（−1 默认）", Settings.number(draft, "bungee", -1, -1, 20), -1, 20, 1, set_value.bind("bungee"))
	var pool_line := field_row(tabs)
	var area := OptionButton.new()
	for i in Rules.BACKGROUNDS.size():
		area.add_item(Rules.BACKGROUNDS[i])
		area.set_item_disabled(i, (i != 0) if Route.act(index) == 0 else (i == 0))
	area.select(preview_area)
	area.item_selected.connect(func(value: int):
		preview_area = value
		show_page())
	pool_line.add_child(area)
	line(pool_line, "参考地形　权重填 0 移出随机池，水路僵尸只在泳池出场。", 14, Color("#ddd9c7"))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pool_line.add_child(spacer)
	var sun := spin(pool_line, "开局基础阳光（−1 默认）",
		Settings.number(draft, "start_sun", -1, -1, Settings.MAX_STARTING_SUN),
		-1, Settings.MAX_STARTING_SUN, 1, set_value.bind("start_sun"))
	(sun.get_parent() as Control).size_flags_horizontal = Control.SIZE_SHRINK_END
	sun.name = "StartingSun"
	sun.tooltip_text = "−1 随地形，0 可以零阳光开局。出战支援和其他词条的开局阳光另算。"
	var fields := Settings.section(draft, "types") if draft.has("types") else Settings.default_weights(index, preview_area)
	var grid := make_grid(145.0)
	for id: int in Settings.ZOMBIES:
		if id == 2:
			continue
		spin(grid, Settings.ZOMBIES[id], fields.get(str(id), 0.0), 0, 20, 0.25,
			func(value: float): set_weight(id, value), id)


func show_wave() -> void:
	var count := Settings.wave_count(draft)
	wave_index = mini(wave_index, count - 1)
	var config := Settings.wave(draft, wave_index)
	var options := field_row(tabs)
	options.add_child(make_selector("波", count, wave_index, func(value: int):
		wave_index = value
		show_page()))
	toggle(options, "旗帜波", Settings.is_flag(draft, wave_index), set_wave_value.bind("flag"))
	toggle(options, "只刷下方指定僵尸", bool(config.get("only", false)), set_wave_value.bind("only"))
	var time := field_row(tabs)
	spin(time, "到下一波秒数（0 自动）", Settings.number(config, "delay", 0, 0, 180), 0, 180, 0.5, set_wave_value.bind("delay"))
	spin(time, "本波出怪预算 ×", Settings.number(config, "amount", 1, 0.1, 8), 0.1, 8, 0.05, set_wave_value.bind("amount"))
	toggle(time, "本波固定计时", not bool(config.get("early", Settings.number(config, "delay", 0, 0, 180) <= 0.0)),
		func(value: bool): set_wave_value(not value, "early"))
	line(tabs, "填数量指定出怪，合计最多 50 只。勾选「只刷」会关闭本波的随机与旗帜增援。末波无需设置到下一波时间。", 14, Color("#ddd9c7"))
	var fields := Settings.section(config, "fixed")
	var grid := make_grid(177.0)
	for id: int in Settings.ZOMBIES:
		spin(grid, Settings.ZOMBIES[id], fields.get(str(id), 0), 0, 50, 1, func(value: float):
			var current := Settings.section(Settings.wave(draft, wave_index), "fixed")
			current[str(id)] = int(value)
			set_wave_value(current, "fixed"), id)


func make_grid(height: float) -> GridContainer:
	var scroll := scroll_region(tabs, height)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	return grid


func set_value(value: Variant, key: String) -> void:
	draft[key] = value


func set_weight(id: int, value: float) -> void:
	var pool := Settings.section(draft, "types") if draft.has("types") else Settings.default_weights(index, preview_area)
	pool[str(id)] = value
	draft["types"] = pool


func set_wave_value(value: Variant, key: String) -> void:
	var waves := Settings.section(draft, "waves")
	var config := Settings.wave(draft, wave_index)
	config[key] = value
	waves[str(wave_index + 1)] = config
	draft["waves"] = waves


func restore_node() -> void:
	configs.erase(Route.address(index))
	show_page()
	status.text = "已恢复 %s 的默认值，点击保存设置生效" % Route.address(index)


func save() -> void:
	var saved := Settings.save_all(configs)
	status.text = "已保存，下一次进入战斗时生效" if saved else "保存失败，设置仍保留在窗口中"


func close() -> void:
	hide()
	queue_free()
