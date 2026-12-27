
extends Control

const COLOR := Color("#352a22")
const LINE_WIDTH := 3.15
const SAMPLE_SPACING := 2.4

var strokes: Array[PackedVector2Array] = []
var draft := PackedVector2Array()
var drawing := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 2
	resized.connect(queue_redraw)


func restore(saved: Array) -> void:
	for stroke in saved:
		if stroke is PackedVector2Array and stroke.size() >= 2:
			strokes.append(stroke)
	queue_redraw()


func start(at: Vector2) -> void:
	draft = PackedVector2Array([paper_point(at)])
	drawing = false


func sample(at: Vector2) -> void:
	var point := paper_point(at)
	if (draft[-1] - point).length_squared() >= SAMPLE_SPACING * SAMPLE_SPACING:
		draft.append(point)
		if drawing:
			queue_redraw()


func reveal() -> void:
	drawing = true
	queue_redraw()


func finish() -> bool:
	var committed := drawing and draft.size() >= 2
	if committed:
		var normalized := PackedVector2Array()
		for point: Vector2 in draft:
			normalized.append(point / size)
		strokes.append(normalized)
	draft.clear()
	drawing = false
	queue_redraw()
	return committed


func paper_point(at: Vector2) -> Vector2:
	return (get_global_transform_with_canvas().affine_inverse() * at).clamp(Vector2.ZERO, size)


func _draw() -> void:
	for stroke in strokes:
		var points := PackedVector2Array()
		for point: Vector2 in stroke:
			points.append(point * size)
		draw_stroke(points)
	if drawing:
		draw_stroke(draft)


func draw_stroke(points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	draw_polyline(points, COLOR, LINE_WIDTH, true)
	draw_circle(points[0], LINE_WIDTH * 0.5, COLOR, true, -1.0, true)
	draw_circle(points[-1], LINE_WIDTH * 0.5, COLOR, true, -1.0, true)
