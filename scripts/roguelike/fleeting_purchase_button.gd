extends Button

enum Kind {FLEETING, GRAFT, CABBAGE}

const NAMES := ["BuyFleetingCard", "BuyGraft", "BuyCabbageUpgrade"]
const SUN := preload("res://assets/reanim/Sun1.png")

var shop: RefCounted
var battle: CardSlotBattle
var kind := Kind.FLEETING
var price := 0


func _ready() -> void:
	RoguelikeRun.RunPanel.style_button(self, "", 38, true)
	update_price()
	add_theme_font_size_override("font_size", 15)
	icon = SUN
	icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_constant_override("icon_max_width", 17)
	add_theme_constant_override("h_separation", 6)
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -174
	offset_right = -9
	pressed.connect(buy)
	_process(0.0)


func _process(_delta: float) -> void:
	var button_row := 0
	if kind > Kind.FLEETING and RoguelikeRun.has_battle_modifier("fleeting_purchase"):
		button_row += 1
	if kind == Kind.CABBAGE and RoguelikeRun.has_battle_modifier("graft_purchase"):
		button_row += 1
	offset_top = (70 if is_instance_valid(RoguelikeRun.potion_belt) else 6) + 40 * button_row
	offset_bottom = offset_top + 38
	var active := RoguelikeRun.battle_actions_running()
	visible = active
	disabled = not active or not is_instance_valid(battle) or battle.sun_value < price


func update_price() -> void:
	match kind:
		Kind.FLEETING:
			price = int(shop.PURCHASE_PRICE)
			text = "抽转瞬卡  %d" % price
			tooltip_text = "花费 %d 阳光，掉落一张随机转瞬植物卡。" % price
		Kind.GRAFT:
			price = 1000
			text = "购买嫁接苗  %d" % price
			tooltip_text = "花费 %d 阳光，获得一株随机嫁接苗。" % price
		Kind.CABBAGE:
			price = RoguelikeRun.cabbage_upgrade_price
			text = "强化卷心菜  %d" % price
			tooltip_text = "本场已强化 %d 次。再花 %d 阳光，每次多投一颗卷心菜。" % [RoguelikeRun.cabbage_bonus_throws, price]


func buy() -> void:
	var purchased := false
	match kind:
		Kind.FLEETING: purchased = shop.buy_card(battle)
		Kind.GRAFT: purchased = shop.buy_graft(battle, price)
		Kind.CABBAGE:
			purchased = RoguelikeRun.PultModifiers.buy_cabbage_upgrade(battle)
			if purchased:
				update_price()
	if purchased:
		SoundManager.play_ui_sfx(&"ceramic")
		_process(0.0)


func flash_purchase(donor: int) -> void:
	tooltip_text = "已获得%s嫁接苗，战后可在苗库查看。" % RoguelikeRun.Rules.PLANTS[donor]
	text = "已获得%s苗" % RoguelikeRun.Rules.PLANTS[donor]
	await get_tree().create_timer(1.5, false).timeout
	text = "购买嫁接苗  %d" % price
