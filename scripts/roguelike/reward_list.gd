extends "res://scripts/roguelike/run_panel.gd"

const ICONS := {
	"silver": preload("res://assets/reanim/coin_silver_dollar.png"),
	"modifier": preload("res://assets/image/garden/Present.png"),
	"upgrade": preload("res://assets/image/ui/expedition/reward_peashooter.png"),
	"plant": preload("res://assets/image/ui/expedition/grafts/sunflower.png"),
	"graft": preload("res://assets/image/ui/expedition/grafts/peashooter.png"),
	"slot": preload("res://assets/image/store/Store_PacketUpgrade.png"),
}
const CLAIM_CUES := {
	"silver": &"coin",
	"modifier": &"ceramic",
	"upgrade": &"tap2",
	"plant": &"seedlift",
	"graft": &"prize",
	"slot": &"points",
}
const TITLES := {"battle": "普通战斗", "elite": "困难战斗", "boss": "首领战", "chest": "宝箱"}
const CONTINUE := -1

var rewards: Array[Button] = []
var stamps: Array[Label] = []
var continue_button: Button
var remaining := 0
var busy := false


func _ready() -> void:
	use_original_style = true
	minimum_width = 472.0
	super()
	box.custom_minimum_size.y = 417
	name = "ExpeditionRewardList"
	layer = 93


func display(kind: String, entries: Array[Dictionary], bounty := false) -> void:
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", surface(Color("#1e2132"), Color("#424765"), 8))
	box.add_child(banner)
	var title := line(banner, "奖励", 29, Color("#f6e2aa"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var context: String = TITLES[kind] + ("  ·  悬赏完成" if bounty else "")
	var subtitle := line(box, context, 15, Color("#c7bed1"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	remaining = entries.size()
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	if entries.size() > 5:
		scroll_region(box, 244).add_child(list)
	else:
		box.add_child(list)
	for index in entries.size():
		add_reward(list, index, entries[index])
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 43
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	continue_button = button(row(), "继续", choose.bind(CONTINUE), 34, &"")
	continue_button.name = "ContinueRewards"
	continue_button.disabled = remaining > 0


func add_reward(list: Control, index: int, entry: Dictionary) -> void:
	var reward := button(list, "", choose.bind(index, CLAIM_CUES[entry.icon]), 43, &"")
	reward.name = "RewardItem%d" % index
	reward.accessibility_name = entry.title
	reward.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var contents := HBoxContainer.new()
	contents.add_theme_constant_override("separation", 10)
	contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward.add_child(contents)
	contents.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contents.offset_left = 11
	contents.offset_right = -12
	var art := TextureRect.new()
	art.texture = ICONS[entry.icon]
	art.custom_minimum_size = Vector2(33, 33)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contents.add_child(art)
	var caption := line(contents, entry.title, 17, Color("#f6e2aa"))
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stamp := line(contents, entry.detail, 14, Color("#a5a4bd"))
	stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rewards.append(reward)
	stamps.append(stamp)


func choose(index: int, cue: StringName = &"") -> void:
	if busy:
		return
	if index == CONTINUE:
		if remaining == 0:
			busy = true
			submitted.emit(index)
		return
	if rewards[index].disabled:
		return
	busy = true
	SoundManager.play_ui_sfx(cue)
	submitted.emit(index)


func complete(index: int) -> void:
	rewards[index].disabled = true
	stamps[index].text = "已处理"
	remaining -= 1
	continue_button.disabled = remaining > 0
	busy = false
	if remaining == 0:
		continue_button.grab_focus()


func surface(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style
