extends "res://scripts/roguelike/run_panel.gd"

const GraftVisual := preload("res://scripts/roguelike/expedition_graft_visual.gd")
const TEXT := Color("#fff4d6")
const MUTED := Color("#ccd4b0")
const GOLD := Color("#f6d799")

var managing := false
var laboratory := false
var host := 0
var host_picker: Button
var host_popup: PanelContainer
var hosts: Array[int] = []
var donor_grid: GridContainer
var donor_detail: PanelContainer
var donor_detail_title: Label
var donor_detail_effect: Label
var empty_note: Label
var preview_frame: Button
var preview: SubViewport
var preview_plant: Plant000Base
var preview_note: Label
var host_effects_scroll: ScrollContainer
var host_effects: Label
var attached_row: HBoxContainer
var status: Label
var selected_donor := 0


func _ready() -> void:
	use_original_style = true
	minimum_width = 845.0
	super()
	layer = 95


func offer(options: Array[int]) -> void:
	heading("获得嫁接苗", "选择一株放入苗库。")
	var choices := row()
	for donor: int in options:
		var card := relic_frame(choices, 174 if options.size() > 2 else 318)
		var title := line(card, "%s嫁接苗" % Rules.PLANTS[donor], 22, GOLD)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var photo := TextureRect.new()
		photo.custom_minimum_size = Vector2(110, 101)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo.texture = GraftVisual.texture_for(donor)
		card.add_child(photo)
		var tags := line(card, tag_text(RoguelikeRun.natural_plant_tags(donor)), 15, MUTED)
		tags.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var effect := line(card, RoguelikeRun.Grafts.description(donor), 17, TEXT)
		effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect.custom_minimum_size.y = 54
		button(card, "领取", _choose.bind(donor), 38).name = "GraftChoice%d" % donor


func manage(is_laboratory: bool) -> void:
	managing = true
	laboratory = is_laboratory
	heading("嫁接")
	var content := row()
	content.add_theme_constant_override("separation", 16)
	var portrait := VBoxContainer.new()
	portrait.custom_minimum_size.x = 212
	content.add_child(portrait)
	setup_preview(portrait)
	preview_note = line(portrait, "", 15, MUTED)
	preview_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation", 7)
	content.add_child(controls)
	add_host_picker(controls)
	var library := PanelContainer.new()
	library.name = "GraftLibrary"
	library.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	library.add_theme_stylebox_override("panel", modifier_frame_style(12))
	controls.add_child(library)
	bind_library_drop(library)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 8)
	library.add_child(contents)
	bind_library_drop(contents)
	var header := HBoxContainer.new()
	contents.add_child(header)
	line(header, "苗库", 18, GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if laboratory:
		add_lab_claim(header)
	var inventory := HBoxContainer.new()
	inventory.add_theme_constant_override("separation", 8)
	contents.add_child(inventory)
	bind_library_drop(inventory)
	var scroll := scroll_region(inventory, 218)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bind_library_drop(scroll)
	var shelf := VBoxContainer.new()
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(shelf)
	bind_library_drop(shelf)
	empty_note = line(shelf, "苗库里还没有嫁接苗。", 16, MUTED)
	empty_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	donor_grid = GridContainer.new()
	donor_grid.columns = 3
	donor_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	donor_grid.add_theme_constant_override("h_separation", 8)
	donor_grid.add_theme_constant_override("v_separation", 8)
	shelf.add_child(donor_grid)
	bind_library_drop(donor_grid)
	var description := relic_frame(inventory, 168)
	donor_detail = description.get_parent() as PanelContainer
	donor_detail.size_flags_horizontal = Control.SIZE_FILL
	bind_library_drop(donor_detail)
	bind_library_drop(description)
	donor_detail_title = line(description, "", 16, GOLD)
	donor_detail_effect = line(description, "", 15, TEXT)
	for label in [donor_detail_title, donor_detail_effect]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	donor_detail.hide()
	line(contents, "拖到宿主上嫁接，拖回苗库卸下。", 14, MUTED).mouse_filter = Control.MOUSE_FILTER_IGNORE

	attached_row = HBoxContainer.new()
	attached_row.alignment = BoxContainer.ALIGNMENT_CENTER
	portrait.add_child(attached_row)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait.add_child(gap)
	host_effects_scroll = scroll_region(portrait, 94)
	host_effects_scroll.name = "GraftHostEffectsScroll"
	host_effects = line(host_effects_scroll, "", 14, TEXT)
	host_effects.name = "GraftHostEffects"
	host_effects.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status = line(controls, "", 14, GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 21
	button(row(), "返回", close_management, 38).name = "CloseGrafting"
	if not hosts.is_empty():
		select_host(0)
	else:
		host_picker.disabled = true
		status.text = "暂无可嫁接的植物。紫卡不可作为宿主。"
		refresh_grafts()


func _unhandled_key_input(event: InputEvent) -> void:
	if managing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(host_popup) and host_popup.visible:
			host_popup.hide()
		else:
			close_management()


func _choose(donor: int) -> void:
	submitted.emit(donor)


func add_host_picker(parent: Control) -> void:
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	parent.add_child(layout)
	line(layout, "宿主", 17, GOLD)
	host_picker = button(layout, "选择宿主", open_host_picker, 36)
	host_picker.name = "GraftHost"
	host_picker.alignment = HORIZONTAL_ALIGNMENT_LEFT
	host_popup = PanelContainer.new()
	host_popup.name = "GraftHostChoices"
	host_popup.add_theme_stylebox_override("panel", modifier_frame_style(9))
	add_child(host_popup)
	host_popup.hide()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host_popup.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for plant: int in RoguelikeRun.run_data.collection:
		if not Rules.PLANTS.has(plant) or plant in RoguelikeRun.run_data.hibernating_plants:
			continue
		var can_host := RoguelikeRun.can_host_grafts(plant)
		var index := hosts.size()
		if can_host:
			hosts.append(plant)
		var option := button(list, "", pick_host.bind(index), 38)
		option.name = "GraftHostOption%d" % plant
		option.disabled = not can_host
		var caption: String = Rules.PLANTS[plant] if can_host else Rules.PLANTS[plant] + "（紫卡不可嫁接）"
		option.accessibility_name = caption
		var content := HBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		option.add_child(content)
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_left = 12
		content.offset_right = -12
		var title := line(content, caption, 17, TEXT if can_host else MUTED)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var photo := TextureRect.new()
		photo.name = "PlantIcon"
		photo.texture = GraftVisual.host_texture(plant)
		photo.custom_minimum_size = Vector2(34, 34)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(photo)


func open_host_picker() -> void:
	if host_popup.visible:
		host_popup.hide()
		return
	var rect := host_picker.get_global_rect()
	var height := mini(340, host_popup.get_child(0).get_child(0).get_child_count() * 43 + 12)
	var y := rect.end.y
	if y + height > get_viewport().get_visible_rect().end.y:
		y = rect.position.y - height
	host_popup.position = Vector2(rect.position.x, y)
	host_popup.size = Vector2(rect.size.x, height)
	host_popup.show()


func pick_host(index: int) -> void:
	host_popup.hide()
	select_host(index)


func add_lab_claim(parent: Control) -> void:
	var popup := PopupMenu.new()
	popup.theme = ORIGINAL_THEME
	popup.add_theme_font_override("font", EXPEDITION_FONT)
	popup.add_theme_font_size_override("font_size", 16)
	popup.max_size.y = 340
	parent.add_child(popup)
	for donor: int in RoguelikeRun.Grafts.LAB_DONORS:
		popup.add_icon_item(GraftVisual.texture_for(donor), RoguelikeRun.Grafts.title(donor), donor)
	popup.add_theme_constant_override("icon_max_width", 26)
	popup.id_pressed.connect(claim_lab_donor)
	var claim := button(parent, "领取实验苗", func(): popup.popup_centered(Vector2i(220, 330)), 30)
	claim.size_flags_horizontal = Control.SIZE_SHRINK_END
	claim.add_theme_font_size_override("font_size", 14)


func select_host(index: int) -> void:
	host = hosts[index]
	host_picker.text = Rules.PLANTS[host] + "   ▾"
	selected_donor = 0
	status.text = ""
	refresh_grafts()


func refresh_grafts() -> void:
	var attached := RoguelikeRun.grafts_for(host)
	show_preview(attached)
	update_host_effects(attached)
	preview_note.text = "%d / %d" % [attached.size(), RoguelikeRun.graft_capacity()]
	var types := tag_text(RoguelikeRun.tags_with_grafts(host, attached))
	if not types.is_empty():
		preview_note.text += "\n" + types
	for old in attached_row.get_children():
		attached_row.remove_child(old)
		old.queue_free()
	for index in attached.size():
		var donor := attached[index]
		var chip := Button.new()
		chip.icon = GraftVisual.texture_for(donor)
		chip.expand_icon = true
		chip.custom_minimum_size = Vector2(42, 40)
		chip.accessibility_name = RoguelikeRun.Grafts.title(donor)
		chip.tooltip_text = chip.accessibility_name + "\n拖回苗库或按 Delete 卸下。"
		attached_row.add_child(chip)
		chip.set_drag_forwarding(attached_chip_drag.bind(index), Callable(), Callable())
		chip.gui_input.connect(on_attached_key.bind(index))

	for old in donor_grid.get_children():
		donor_grid.remove_child(old)
		old.queue_free()
	var counts: Dictionary[int, int] = {}
	for donor in RoguelikeRun.graft_stock():
		counts[donor] = counts.get(donor, 0) + 1
	empty_note.visible = counts.is_empty()
	for donor: int in counts:
		add_donor_tile(donor, counts[donor])
	update_donor_details()


func update_host_effects(attached: Array[int]) -> void:
	var lines := PackedStringArray()
	var shown: Array[int] = []
	for donor in attached:
		if donor in shown:
			continue
		shown.append(donor)
		var name_text := RoguelikeRun.Grafts.title(donor)
		var copies := attached.count(donor)
		if copies > 1:
			name_text += " ×%d" % copies
		lines.append(name_text + "　" + RoguelikeRun.Grafts.description(donor))
	host_effects.text = "\n".join(lines) if not lines.is_empty() else "未装配嫁接苗"
	host_effects_scroll.set_deferred("scroll_vertical", 0)


func add_donor_tile(donor: int, total: int) -> void:
	var available := RoguelikeRun.available_graft_copies(donor)
	var tile := button(donor_grid, "", select_donor.bind(donor), 69, &"")
	tile.name = "GraftDonor%d" % donor
	tile.custom_minimum_size.x = 136
	tile.accessibility_name = "%s，可用 %d 株" % [RoguelikeRun.Grafts.title(donor), available]
	tile.tooltip_text = RoguelikeRun.Grafts.description(donor)
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 8
	content.offset_right = -8
	var photo := TextureRect.new()
	photo.texture = GraftVisual.texture_for(donor)
	photo.custom_minimum_size = Vector2(36, 36)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(photo)
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(labels)
	var rare := donor in RoguelikeRun.Grafts.RARE_DONORS
	var name := RoguelikeRun.Grafts.donor_name(donor)
	var caption := "珍奇 · " + name if rare else name
	line(labels, caption, 15, Color("#e9bbff") if rare else TEXT).mouse_filter = Control.MOUSE_FILTER_IGNORE
	line(labels, "可用 %d / %d" % [available, total], 13, MUTED).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if available <= 0:
		content.modulate.a = 0.60
	bind_library_drop(tile, library_drag.bind(tile, donor))


func select_donor(donor: int) -> void:
	selected_donor = 0 if selected_donor == donor else donor
	update_donor_details()


func update_donor_details() -> void:
	donor_grid.columns = 2 if selected_donor != 0 else 3
	donor_detail.visible = selected_donor != 0
	if selected_donor == 0:
		return
	donor_detail_title.text = RoguelikeRun.Grafts.title(selected_donor)
	donor_detail_effect.text = RoguelikeRun.Grafts.description(selected_donor)
	var tags := tag_text(RoguelikeRun.natural_plant_tags(selected_donor))
	if not tags.is_empty():
		donor_detail_effect.text += "\n\n附带分类\n" + tags


func claim_lab_donor(donor: int) -> void:
	if RoguelikeRun.obtain_graft(donor):
		status.text = "已领取%s嫁接苗。" % Rules.PLANTS[donor]
		refresh_grafts()


func bind_library_drop(control: Control, source: Callable = Callable()) -> void:
	control.set_drag_forwarding(source, can_drop_in_library, drop_in_library)


func library_drag(_at: Vector2, tile: Button, donor: int) -> Variant:
	if host == 0 or RoguelikeRun.available_graft_copies(donor) <= 0:
		return null
	return drag_payload(tile, donor, -1)


func attached_chip_drag(_at: Vector2, slot: int) -> Variant:
	return attached_drag(slot, attached_row.get_child(slot))


func preview_drag(at: Vector2) -> Variant:
	return attached_drag(pendant_at(at), preview_frame)


func attached_drag(slot: int, source: Control) -> Variant:
	var attached := RoguelikeRun.grafts_for(host)
	if slot < 0 or slot >= attached.size():
		return null
	return drag_payload(source, attached[slot], slot)


func drag_payload(source: Control, donor: int, slot: int) -> Dictionary:
	var thumbnail := TextureRect.new()
	thumbnail.texture = GraftVisual.texture_for(donor)
	thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumbnail.size = Vector2(62, 62)
	thumbnail.position = -thumbnail.size * 0.5
	thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var preview_icon := Control.new()
	preview_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_icon.add_child(thumbnail)
	source.set_drag_preview(preview_icon)
	return {"panel": get_instance_id(), "host": host, "donor": donor, "slot": slot}


func is_graft_drag(data: Variant) -> bool:
	return data is Dictionary and data.get("panel") == get_instance_id() and data.get("host") == host and host != 0


func can_drop_on_host(_at: Vector2, data: Variant) -> bool:
	return is_graft_drag(data) and data.slot == -1


func drop_on_host(at: Vector2, data: Variant) -> void:
	if can_drop_on_host(at, data):
		graft_on_host(data.donor, at)


func can_drop_in_library(_at: Vector2, data: Variant) -> bool:
	if not is_graft_drag(data) or data.slot < 0:
		return false
	var attached := RoguelikeRun.grafts_for(host)
	return data.slot < attached.size() and attached[data.slot] == data.donor


func drop_in_library(at: Vector2, data: Variant) -> void:
	if can_drop_in_library(at, data):
		ungraft(data.slot)


func click_host() -> void:
	if selected_donor != 0 and RoguelikeRun.available_graft_copies(selected_donor) > 0:
		graft_on_host(selected_donor, preview_frame.get_local_mouse_position())


func graft_on_host(donor: int, at: Vector2) -> void:
	var occupied := RoguelikeRun.grafts_for(host).size()
	var slot := occupied
	if occupied >= RoguelikeRun.graft_capacity():
		slot = pendant_at(at)
		if slot < 0:
			status.text = "嫁接已满。拖到已有嫁接苗上可替换，或先卸下一株。"
			return
	if not RoguelikeRun.set_graft_slot(host, slot, donor):
		status.text = "无法嫁接。请检查苗库余量。"
		return
	selected_donor = 0
	status.text = "%s已嫁接到%s。" % [Rules.PLANTS[donor], Rules.PLANTS[host]]
	if laboratory:
		status.text += "下次种植时生效。"
	SoundManager.play_ui_sfx(&"ceramic")
	refresh_grafts()


func ungraft(slot: int) -> void:
	var attached := RoguelikeRun.grafts_for(host)
	if slot >= attached.size() or not RoguelikeRun.set_graft_slot(host, slot, 0):
		return
	selected_donor = 0
	status.text = "%s嫁接苗已放回苗库。" % Rules.PLANTS[attached[slot]]
	SoundManager.play_ui_sfx(&"ceramic")
	refresh_grafts()


func on_attached_key(event: InputEvent, slot: int) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_DELETE:
		get_viewport().set_input_as_handled()
		ungraft(slot)


func pendant_at(at: Vector2) -> int:
	if not is_instance_valid(preview_plant):
		return -1
	var charms := preview_plant.body.get_node_or_null(NodePath(GraftVisual.GROUP_NAME))
	if not is_instance_valid(charms):
		return -1
	var frame := preview.get_parent() as SubViewportContainer
	var point := frame.get_global_transform_with_canvas().affine_inverse() * (preview_frame.get_global_transform_with_canvas() * at)
	var closest := -1
	var distance := 17.0 * 17.0
	for charm: GraftVisual.Pendant in charms.get_children():
		if not charm.visible:
			continue
		var squared := point.distance_squared_to(charm.to_global(charm.STEM_TIPS[charm.slot] + Vector2(0, 4)))
		if squared < distance:
			closest = charm.slot
			distance = squared
	return closest


func setup_preview(parent: Control) -> void:
	preview_frame = Button.new()
	preview_frame.name = "GraftHostPortrait"
	preview_frame.accessibility_name = "宿主预览"
	preview_frame.pressed.connect(click_host)
	preview_frame.set_drag_forwarding(preview_drag, can_drop_on_host, drop_on_host)
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#e8d5ab")
	surface.border_color = Color("#9a7045")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(6)
	for button_style in [&"normal", &"pressed", &"hover", &"disabled"]:
		preview_frame.add_theme_stylebox_override(button_style, surface)
	parent.add_child(preview_frame)
	var viewport_frame := SubViewportContainer.new()
	viewport_frame.custom_minimum_size = Vector2(212, 186)
	preview_frame.custom_minimum_size = viewport_frame.custom_minimum_size
	viewport_frame.stretch = true
	viewport_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_frame.add_child(viewport_frame)
	viewport_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview = SubViewport.new()
	preview.transparent_bg = true
	preview.disable_3d = true
	preview.gui_disable_input = true
	preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_frame.add_child(preview)


func show_preview(donors: Array[int]) -> void:
	if is_instance_valid(preview_plant):
		preview.remove_child(preview_plant)
		preview_plant.queue_free()
		preview_plant = null
	if host == 0:
		return
	var scene: PackedScene = Global.character_registry.get_plant_info(host, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	if scene == null:
		return
	var wide := host == CharacterRegistry.PlantType.P048CobCannon
	preview_plant = scene.instantiate() as Plant000Base
	preview_plant.init_plant({Plant000Base.E_PInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsShow})
	preview_plant.position = Vector2(78 if wide else 106, 150)
	var tall := host == CharacterRegistry.PlantType.P024TallNut
	preview_plant.scale = Vector2.ONE * (1.0 if wide else (1.22 if tall else 1.48))
	preview.add_child(preview_plant)
	GraftVisual.attach(preview_plant, donors)


func close_management() -> void:
	submitted.emit(null)


func tag_text(tags: Array) -> String:
	var names := PackedStringArray()
	for tag in tags:
		names.append("［%s］" % tag)
	return " ".join(names)

