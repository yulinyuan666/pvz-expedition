extends "res://scripts/roguelike/run_panel.gd"

const GraftVisual = preload("res://scripts/roguelike/expedition_graft_visual.gd")
const UpgradeComparison := preload("res://scripts/roguelike/plant_upgrade_comparison.gd")
const UpgradeAnimation := preload("res://scripts/roguelike/plant_upgrade_animation.gd")
const PICKUP_GLOW := preload("res://assets/image/ui/ui_trophy/AwardPickupGlow.png")
const SEED_SCALE := 1.57
const SEED_SIZE := Vector2(50, 70) * SEED_SCALE
const STAGGER := 0.075
const MAX_COLUMNS := {"plant": 7, "modifier": 3, "graft": 4}


func reveal(grants: Array[Dictionary]) -> void:
	var plants := grants.filter(func(grant): return grant.kind == "plant")
	var modifiers := grants.filter(func(grant): return grant.kind == "modifier")
	var grafts := grants.filter(func(grant): return grant.kind == "graft")
	var title := "获得额外奖励"
	var has_upgrades := plants.any(is_upgrade)
	var all_upgrades := not plants.is_empty() and plants.size() == grants.size() and plants.all(func(grant: Dictionary):
		return int(grant.get("previous_level", grant.level)) < int(grant.level))
	if all_upgrades:
		title = "植物升级"
	elif grafts.size() == grants.size():
		title = "获得 %d 株嫁接苗" % grafts.size()
	elif modifiers.is_empty() and grafts.is_empty():
		title = "获得 %d 张植物卡" % plants.size()
	elif plants.is_empty() and grafts.is_empty():
		title = "获得 %d 条词条" % modifiers.size()
	heading(title)
	var body: Control = box
	if grants.size() > 14 or (has_upgrades and grants.size() > 7):
		var scroll := scroll_region(box, 378)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation", 9)
		scroll.add_child(rows)
		body = rows

	var tiles: Array[Control] = []
	var upgrades: Array[Dictionary] = []
	for group in [plants, modifiers, grafts]:
		var shelf: HBoxContainer
		for i in group.size():
			var grant: Dictionary = group[i]
			var columns := 4 if has_upgrades and grant.kind == "plant" else maxi(1, int(MAX_COLUMNS[grant.kind]))
			if i % columns == 0:
				shelf = HBoxContainer.new()
				body.add_child(shelf)
				shelf.alignment = BoxContainer.ALIGNMENT_CENTER
				shelf.add_theme_constant_override("separation", 8)
			var tile: Control
			match grant.kind:
				"plant": tile = add_plant_reward(shelf, grant)
				"graft": tile = add_graft_reward(shelf, grant.id)
				_: tile = add_modifier_reward(shelf, grant)
			tile.modulate.a = 0.0
			tiles.append(tile)
			if grant.kind == "plant" and int(grant.get("previous_level", grant.level)) < int(grant.level):
				upgrades.append({"tile": tile, "before": grant.previous_level, "after": grant.level})

	var footer := row()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	var confirm := button(footer, "确认", func(): submitted.emit(null), 38, &"tap")
	confirm.name = "BonusRewardConfirm"
	confirm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	confirm.custom_minimum_size.x = 228
	confirm.disabled = true

	await get_tree().process_frame
	var animation := create_tween().set_parallel().set_ignore_time_scale(true)
	for i in tiles.size():
		var tile := tiles[i]
		tile.pivot_offset = tile.size * 0.5
		tile.scale = Vector2.ONE * 0.72
		animation.tween_property(tile, "modulate:a", 1.0, 0.20).set_delay(i * STAGGER)
		animation.tween_property(tile, "scale", Vector2.ONE, 0.34).set_delay(i * STAGGER).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await animation.finished
	if not upgrades.is_empty():
		var last: Tween
		for i in upgrades.size():
			var entry := upgrades[i]
			last = UpgradeAnimation.play(entry.tile, entry.before, entry.after, i == 0)
		await last.finished
	confirm.disabled = false
	confirm.grab_focus()


func is_upgrade(grant: Dictionary) -> bool:
	return int(grant.get("previous_level", grant.level)) < int(grant.level)


func add_plant_reward(parent: HBoxContainer, grant: Dictionary) -> Control:
	if is_upgrade(grant):
		var comparison := UpgradeComparison.attach(parent, grant.id, grant.previous_level, grant.level)
		comparison.tooltip_text = grant.status
		return comparison
	var content := relic_frame(parent, 103)
	var tile := content.get_parent() as PanelContainer
	tile.name = "PlantGrant%d" % (parent.get_child_count() - 1)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var holder := Control.new()
	holder.custom_minimum_size = SEED_SIZE
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(holder)

	var glow := TextureRect.new()
	glow.texture = PICKUP_GLOW
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glow.size = SEED_SIZE + Vector2(23, 19)
	glow.position = Vector2(-11.5, -9.5)
	glow.modulate = Color("#caff986e")
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(glow)

	var seed: Card = AllCards.all_plant_card_prefabs[grant.id].duplicate()
	holder.add_child(seed)
	seed.scale = Vector2.ONE * SEED_SCALE
	seed.sun_cost = Rules.plant_level_price(seed.sun_cost, grant.level)
	seed.button.hide()
	seed.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var level := int(grant.level)
	var caption := line(content, Rules.PLANTS[grant.id], 14, Rules.plant_level_color(level, false, Color("#fff0c6")))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.tooltip_text = caption.text
	var status := line(content, grant.status, 13, Rules.plant_level_color(level, false, Color("#b8e8b3")))
	if level > 1:
		caption.add_theme_color_override("font_outline_color", Rules.plant_level_outline_color(level))
		status.add_theme_color_override("font_outline_color", Rules.plant_level_outline_color(level))
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if grant.has("support_note"):
		var support := line(content, grant.support_note, 13, Color("#b8e8b3"))
		support.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return tile


func add_modifier_reward(parent: HBoxContainer, grant: Dictionary) -> Control:
	var modifier: Dictionary = Rules.RELICS[grant.id]
	var tile := modifier_display(parent, modifier.rarity, modifier.description, 229, 16)
	tile.name = "ModifierGrant%d" % (parent.get_child_count() - 1)
	tile.custom_minimum_size.y = 118
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return tile

func add_graft_reward(parent: Control, donor: int) -> Control:
	var content := relic_frame(parent, 170)
	var tile := content.get_parent() as PanelContainer
	var icon := TextureRect.new()
	icon.texture = GraftVisual.texture_for(donor)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(88, 90)
	content.add_child(icon)
	var caption := line(content, RoguelikeRun.Grafts.title(donor), 20)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var detail := line(content, RoguelikeRun.Grafts.description(donor), 14)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return tile
