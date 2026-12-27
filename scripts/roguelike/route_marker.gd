
extends Button

const FONT := preload("uid://dqb8lum530s2f")
const INK := Color("#4f3b29")
const BORDER := Color("#a68f68")
const POSITION_RING := Color("#a32f29")
const PALETTES := {
	"battle": Color("#e8e8ce"), "elite": Color("#ead3b9"), "shop": Color("#dce8d5"),
	"camp": Color("#f2dfb9"), "event": Color("#f2e2c7"), "mystery": Color("#f2e2c7"),
	"boss": Color("#e7cda9"), "chest": Color("#f3dfb3"),
}

var kind := "battle"
var caption := ""
var available := false
var visited := false
var showing_name := false
var comparison_highlight := false
const HOVER_SCALE := 1.18 * 1.20

var magnification_target := 1.0
var art_scale := 0.54
var decorative := false
var magnification := 1.0:
	set(value):
		magnification = value
		queue_redraw()
var hover_tween: Tween


func _ready() -> void:
	flat = true
	if decorative:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
	else:
		focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available else Control.CURSOR_ARROW
	for state in [&"normal", &"pressed", &"hover", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(show_name.bind(true))
	mouse_exited.connect(show_name.bind(false))
	focus_entered.connect(show_name.bind(true))
	focus_exited.connect(show_name.bind(false))


func show_name(value: bool) -> void:
	showing_name = value
	# Draw the active node label above neighbouring art, keeping the hit area fixed.
	z_index = 1 if value else 0
	queue_redraw()
	update_magnification()


func set_comparison_highlight(value: bool) -> void:
	comparison_highlight = value
	queue_redraw()
	update_magnification()


func update_magnification() -> void:
	var target := HOVER_SCALE if showing_name or comparison_highlight else 1.0
	if is_equal_approx(magnification_target, target):
		return
	magnification_target = target
	if hover_tween != null:
		hover_tween.kill()
	hover_tween = create_tween().set_ignore_time_scale(true)
	hover_tween.tween_property(self, "magnification", target, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var at := size * 0.5
	var base_radius := 32.0 if kind == "boss" else 24.0
	var factor := magnification * art_scale
	var radius := base_radius * factor
	var rim := Color("#406350") if available else (Color("#805745") if visited else BORDER)
	var fill: Color = PALETTES[kind]
	if showing_name or comparison_highlight or available:
		fill = fill.lightened(0.18)
	draw_circle(at + Vector2(0, 1.6), radius + 0.8, Color("#845635"), true, -1, true)
	draw_circle(at, radius, fill.lerp(Color("#e0b478"), 0.50), true, -1, true)
	draw_arc(at, radius - 1.7, 0.20, 2.95, 20, Color("#b28a56"), 0.75, true)
	draw_arc(at, radius, 0, TAU, 36, rim, 1.15, true)
	draw_icon(at, factor * (0.82 if kind == "elite" else 0.9))
	if showing_name:
		var font_size := 15
		var text_size := FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var banner := Rect2(at + Vector2(-text_size.x * 0.5 - 8, radius + 3), text_size + Vector2(16, 4))
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#f3dfb6")
		style.border_color = rim
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		draw_style_box(style, banner)
		draw_string(FONT, banner.position + Vector2(8, 2 + FONT.get_ascent(font_size)), caption,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)


func draw_icon(at: Vector2, factor: float) -> void:
	match kind:
		"battle":
			draw_zombie(at, factor, false)
		"elite":
			draw_zombie(at, factor, true)
		"camp":
			draw_fire(at, factor)
		"shop":
			draw_van(at, factor)
		"chest":
			draw_chest(at, factor)
		"event", "mystery":
			var font_size := roundi(33.0 * factor)
			var width := FONT.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			draw_string(FONT, at + Vector2(-width * 0.5, 10.0 * factor), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INK)
		"boss":
			draw_boss(at, factor)


func draw_chest(at: Vector2, factor: float) -> void:
	paint(at, factor, [[-17,-4],[-16,-10],[-11,-15],[11,-15],[16,-10],[17,-4]], Color("#a76e3e"))
	paint(at, factor, [[-17,-4],[17,-4],[15,13],[-15,13]], Color("#cf9b55"))
	paint(at, factor, [[-4,-6],[4,-6],[4,4],[-4,4]], Color("#f2d389"))


func draw_zombie(at: Vector2, factor: float, giant: bool) -> void:
	var skin := Color("#8d956b")
	var ivory := Color("#f6dfb6")
	if giant:
		var eye := Color("#ee6956")
		paint(at, factor, [[-24,-13],[-16,-21],[2,-24],[17,-18],[25,-10],[23,16],[12,24],[-15,24],[-23,18],[-23,6],[-15,4],[-24,0]], skin)
		paint(at, factor, [[15,-17],[23,-12],[27,-6],[23,-2],[13,-12]], Color("#bba37c"))
		paint(at, factor, [[-23,-11],[-12,-17],[4,-19],[17,-14],[11,-8],[2,-9],[-9,-3],[-21,-5]], Color("#666d4d"))
		paint(at, factor, [[-17,6],[2,6],[10,11],[12,17],[-17,17]], Color("#704434"))
		paint(at, factor, [[0,-7],[10,-10],[16,-5],[16,1],[11,6],[3,5],[-1,1]], eye)
		paint(at, factor, [[-20,-5],[-13,-5],[-9,-2],[-12,4],[-17,4],[-21,0]], eye)
	else:
		paint(at, factor, [[-20,-11],[-13,-19],[4,-22],[15,-19],[22,-9],[20,13],[11,19],[-7,21],[-16,19],[-18,12],[-11,11],[-13,4],[-20,0]], skin)
		paint(at, factor, [[-13,6],[-3,6],[3,10],[5,16],[-13,16]], Color("#704434"))
		paint(at, factor, [[1,-7],[9,-9],[14,-4],[14,2],[10,6],[4,5],[0,1]], ivory)
		paint(at, factor, [[-19,-6],[-14,-7],[-10,-3],[-12,2],[-17,3],[-20,0]], ivory)
	for offset in [Vector2(-16,-1), Vector2(7,-1)]:
		draw_rect(Rect2(at + offset * factor, Vector2(2.8, 3.0) * factor), INK)
	draw_rect(Rect2(at + Vector2(-12, 8) * factor, Vector2(4.4, 4.2) * factor), ivory)
	if giant:
		draw_rect(Rect2(at + Vector2(-4, 8) * factor, Vector2(4.4, 4.2) * factor), ivory)
	else:
		draw_rect(Rect2(at + Vector2(-14, 13) * factor, Vector2(4.5, 3.5) * factor), ivory)


func draw_fire(at: Vector2, factor: float) -> void:
	paint(at, factor, [[-12,-9],[-14,-17],[-8,-23],[-7,-18],[-1,-27],[6,-21],[7,-15],[12,-20],[16,-12],[12,-7]], Color("#bd7950"))
	paint(at, factor, [[-8,-9],[-7,-15],[-3,-12],[2,-19],[8,-14],[9,-8]], Color("#e5b872"))
	paint(at, factor, [[-15,-8],[-14,7],[-22,17],[-15,18],[-10,16],[-11,21],[-1,19],[6,18],[12,21],[11,15],[21,16],[14,6],[14,-8],[5,-11],[-8,-11]], Color("#946642"))
	paint(at, factor, [[-15,-8],[-8,-11],[5,-11],[14,-8],[7,-3],[-6,-3]], Color("#d1a66c"))
	paint(at, factor, [[-11,0],[-3,4],[-7,7],[-10,5]], Color("#e5b872"))
	paint(at, factor, [[11,0],[3,4],[7,7],[10,5]], Color("#e5b872"))


func draw_van(at: Vector2, factor: float) -> void:
	paint(at, factor, [[-23, 9], [-23, -1], [-17, -5], [-11, -16], [14, -16],
		[23, -7], [24, 10], [20, 14], [-19, 14]], Color("#7b9982"))
	paint(at, factor, [[-17, -3], [-11, -13], [-5, -13], [-5, -3]], Color("#c9d1b3"))
	paint(at, factor, [[0, -10], [18, -10], [19, 4], [0, 4]], Color("#606e5d"))
	paint(at, factor, [[-1, -14], [18, -14], [23, -7], [18, -5], [13, -7],
		[8, -5], [4, -7], [-2, -5]], Color("#cf936f"))
	draw_line(at + Vector2(-20, 8) * factor, at + Vector2(23, 8) * factor, Color("#586b55"), 1.2, true)
	for wheel in [Vector2(-13, 13), Vector2(15, 13)]:
		draw_circle(at + wheel * factor, 6.5 * factor, INK, true, -1, true)
		draw_circle(at + wheel * factor, 2.8 * factor, Color("#b3a18a"), true, -1, true)


func draw_boss(at: Vector2, factor: float) -> void:
	paint(at, factor, [[-19, -12], [-22, -23], [-10, -16], [0, -26],
		[9, -17], [22, -23], [18, -12]], Color("#d8ad6a"))
	paint(at, factor, [[-21, -9], [-13, -14], [14, -14], [22, -6], [24, 6],
		[18, 13], [13, 13], [12, 20], [5, 20], [4, 14], [-4, 14], [-5, 20],
		[-12, 20], [-13, 13], [-18, 11], [-24, 4]], Color("#e9d1a2"))
	paint(at, factor, [[-17, -3], [-4, 2], [-9, 7], [-15, 5]], INK)
	paint(at, factor, [[17, -3], [4, 2], [9, 7], [15, 5]], INK)
	paint(at, factor, [[-3, 10], [0, 6], [3, 10]], INK)


func paint(at: Vector2, factor: float, coordinates: Array, color: Color) -> void:
	var shape := PackedVector2Array()
	for pair: Array in coordinates:
		shape.append(at + Vector2(pair[0], pair[1]) * factor)
	draw_colored_polygon(shape, color)
	shape.append(shape[0])
	draw_polyline(shape, INK, maxf(1.0, 1.5 * factor), true)
