extends "res://scripts/roguelike/expedition_paper.gd"

const SEED_SLOT := preload("res://assets/image/ui/ui_card/SeedPacketSilhouette.png")
const SLOT_UPGRADE := preload("res://assets/image/store/Store_PacketUpgrade.png")
const BOX_ICON := preload("res://assets/image/garden/Present.png")
const SHELF_HEIGHT := 374.0
const TILE_WIDTH := 124.0
const DESCRIPTION_HEIGHT := 100.0
const PREVIEW_SCALE := 1.24
const PREVIEW_SIZE := Vector2(50, 70) * PREVIEW_SCALE

func _ready() -> void:
	build_route_sheet()


func display_stock(stock: Array, get_balance: Callable, purchase: Callable,
		refresh_stock: Callable, unlimited_silver := false, refresh_locked := false) -> void:
	box.add_theme_constant_override("separation", 7)
	var caption := "实验商店" if unlimited_silver else "商店"
	var header := route_title(box, caption)
	var balance := route_resources(header)
	reserve_back_space(header)
	var shelf := GridContainer.new()
	shelf.columns = 7
	shelf.add_theme_constant_override("h_separation", 6)
	shelf.add_theme_constant_override("v_separation", 7)
	shelf.custom_minimum_size.y = SHELF_HEIGHT
	box.add_child(shelf)
	var footer := row()
	var refresh_button := Button.new()
	refresh_button.name = "RefreshExpeditionShop"
	style_button(refresh_button, "", 40, use_original_style)
	refresh_button.size_flags_horizontal = Control.SIZE_FILL
	refresh_button.custom_minimum_size.x = 160
	style_paper_button(refresh_button)
	footer.add_child(refresh_button)
	var exit_label := "返回战场" if unlimited_silver else "离开"
	var exit := button(footer, exit_label, func(): submitted.emit(true))
	style_paper_button(exit)
	exit.name = "CloseExpeditionShop"
	var buttons: Array[Button] = []
	var update_status := func():
		var silver: int = get_balance.call()
		if unlimited_silver:
			balance.text = "无限"
		else:
			update_resources(balance)
			balance.text = str(silver)
		refresh_button.text = "刷新（免费）" if unlimited_silver else "刷新（%d 银币）" % RoguelikeRun.shop_refresh_price()
		if refresh_locked:
			refresh_button.text = "本店无法刷新"
		refresh_button.disabled = refresh_locked or (not unlimited_silver and silver < RoguelikeRun.shop_refresh_price())
		for i in stock.size():
			var offer: Dictionary = stock[i]
			var buy := buttons[i]
			var belt_full: bool = offer.kind == "potion" and RoguelikeRun.run_data.potions.size() >= RoguelikeRun.PotionBelt.CAPACITY
			buy.disabled = offer.kind == "empty" or offer.sold or belt_full or (not unlimited_silver and silver < offer.price)
			buy.text = "缺货" if offer.kind == "empty" else ("已购入" if offer.sold else "%d 银币" % offer.price)
			if belt_full and not offer.sold:
				buy.text = "药水槽已满"
			if offer.kind in ["potion", "graft"]:
				buy.tooltip_text = offer.description
			if offer.kind == "box" and offer.id == "dream":
				var hint := buy.get_parent().get_node("DreamBias") as Label
				hint.text = RoguelikeRun.dream_box_hint()
	refresh_button.pressed.connect(func():
		if refresh_stock.call():
			SoundManager.play_ui_sfx(&"tap")
			populate_shelf(shelf, stock, purchase, buttons, update_status)
			update_status.call()
		else:
			SoundManager.play_ui_sfx(&"buzzer")
	)
	populate_shelf(shelf, stock, purchase, buttons, update_status)
	RoguelikeRun.silver_changed.connect(update_status)
	tree_exiting.connect(func(): RoguelikeRun.silver_changed.disconnect(update_status), CONNECT_ONE_SHOT)
	update_status.call()

func populate_shelf(shelf: GridContainer, stock: Array, purchase: Callable,
		buttons: Array[Button], update_status: Callable) -> void:
	for tile in shelf.get_children():
		shelf.remove_child(tile)
		tile.queue_free()
	buttons.clear()
	for index in stock.size():
		var offer: Dictionary = stock[index]
		var tile := VBoxContainer.new()
		tile.custom_minimum_size.x = TILE_WIDTH
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_constant_override("separation", 2)
		shelf.add_child(tile)
		var heading := HBoxContainer.new()
		heading.alignment = BoxContainer.ALIGNMENT_CENTER
		tile.add_child(heading)
		line(heading, "%02d %s" % [index + 1, offer.category], 13, INK)
		if offer.get("promotion", false) and not offer.sold and offer.price > 0:
			var badge := PanelContainer.new()
			var badge_style := paper_style(Color("#9e4433"), Color("#723325"), 4)
			badge_style.content_margin_left = 5
			badge_style.content_margin_right = 5
			badge.add_theme_stylebox_override("panel", badge_style)
			heading.add_child(badge)
			line(badge, "促销 五折", 12, Color("#fff1cc"))
		if offer.kind in ["relic", "empty"]:
			var modifier_panel: PanelContainer
			if offer.kind == "empty":
				var placeholder := relic_frame(tile, 122)
				line(placeholder, offer.title, 16).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				modifier_panel = placeholder.get_parent() as PanelContainer
			else:
				var card := relic_frame(tile, TILE_WIDTH)
				modifier_rarity_label(card, offer.rarity, 16)
				add_modifier_description(card, offer.description, shop_description_font_size(offer.description))
				modifier_panel = card.get_parent() as PanelContainer
			modifier_panel.add_theme_stylebox_override("panel", paper_style(Color("#785337"), INK, 8))
			modifier_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		else:
			if offer.kind == "plant":
				add_seed_preview(tile, offer.id)
				if offer.has("preview_level") and int(offer.preview_level) > RoguelikeRun.plant_level(offer.id):
					var level := int(offer.preview_level)
					shop_caption(tile, "%s · %d级" % [offer.title, level], offer.rarity, level)
			elif offer.kind == "box":
				var gift := add_shop_icon(tile, BOX_ICON)
				var tint := Color(offer.tint)
				gift.modulate = tint.lerp(Color.WHITE, 0.55)
				var caption := line(tile, offer.title, 15, tint.darkened(0.52))
				caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				if offer.id == "rainbow":
					style_rainbow(caption)
				elif offer.id == "dream":
					style_dream_box(caption, gift)
					var hint := line(tile, "", 12, INK)
					hint.name = "DreamBias"
					hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			elif offer.kind == "potion":
				add_shop_icon(tile, RoguelikeRun.PotionBelt.icon_for(offer.id))
			elif offer.kind == "graft":
				add_shop_icon(tile, Plant000Base.GraftVisual.texture_for(offer.id))
			else:
				add_shop_icon(tile, SLOT_UPGRADE)
			if offer.kind in ["potion", "graft"]:
				tile.tooltip_text = offer.description
				tile.mouse_filter = Control.MOUSE_FILTER_PASS
			var preview_level := int(offer.get("preview_level", 1))
			if offer.kind != "box" and not offer.has("preview_level"):
				shop_caption(tile, offer.title, offer.rarity, preview_level)
			var spacer := Control.new()
			spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tile.add_child(spacer)
		var buy := button(tile, "", func():
			if purchase.call(offer):
				SoundManager.play_pickup_sfx()
				update_status.call()
			else:
				SoundManager.play_ui_sfx(&"buzzer")
		, 28, &"")
		style_paper_button(buy)
		buttons.append(buy)

func shop_description_font_size(description: String) -> int:
	var wrap := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	# Measure at the narrowest card width, after the card's 10 px margins.
	for font_size in range(13, 8, -1):
		if EXPEDITION_FONT.get_multiline_string_size(description, HORIZONTAL_ALIGNMENT_LEFT,
				TILE_WIDTH - 20.0, font_size, -1, wrap).y <= DESCRIPTION_HEIGHT:
			return font_size
	return 9


func add_seed_preview(parent: Control, plant_id: int) -> void:
	var requirement := RoguelikeRun.purple_plant_hint(plant_id)
	if not requirement.is_empty():
		parent.tooltip_text = requirement
		var hint := line(parent, requirement, 11, FIELD_INK)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var center := CenterContainer.new()
	parent.add_child(center)
	var holder := TextureRect.new()
	holder.texture = SEED_SLOT
	holder.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	holder.custom_minimum_size = PREVIEW_SIZE
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(holder)
	var card: Card = AllCards.all_plant_card_prefabs[plant_id].duplicate()
	holder.add_child(card)
	card.position = Vector2.ZERO
	card.scale = Vector2.ONE * PREVIEW_SCALE
	card.button.hide()

func add_shop_icon(parent: Control, texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size.y = PREVIEW_SIZE.y
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func shop_caption(parent: Control, title: String, rarity: int, level: int) -> void:
	var caption := line(parent, title, 16, Rules.plant_level_color(level, true, INK))
	if level > 1:
		caption.add_theme_color_override("font_outline_color", Rules.plant_level_outline_color(level))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
