extends Label

var game: MainGameManager
var bounty: String
var sample_in := 0.0


func _ready() -> void:
	name = "BattleBountyProgress"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_override("font", RoguelikeRun.RunPanel.EXPEDITION_FONT)
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_outline_color", Color("#292119"))
	add_theme_constant_override("outline_size", 5)
	set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	offset_left = -345
	offset_right = -17
	offset_top = -44
	offset_bottom = -14
	hide()


func _process(delta: float) -> void:
	visible = RoguelikeRun.battle_actions_running()
	if not visible:
		return
	sample_in -= delta
	if sample_in > 0.0:
		return
	sample_in = 0.08
	var state := RoguelikeRun.Bounties.progress(bounty, RoguelikeRun, game)
	if state.get("failed", false):
		text = "悬赏失败 · " + state.text
		add_theme_color_override("font_color", Color("#ffaaaa"))
	else:
		text = ("悬赏达标 · " if state.get("met", false) else "悬赏 · ") + state.text
		add_theme_color_override("font_color", Color("#ffedbd"))
