extends RefCounted

const DONOR_TEXTURES: Array[Texture2D] = [
	preload("res://assets/image/ui/expedition/grafts/peashooter.png"),
	preload("res://assets/image/ui/expedition/grafts/sunflower.png"),
	preload("res://assets/image/ui/expedition/grafts/cherry_bomb.png"),
	preload("res://assets/image/ui/expedition/grafts/wall_nut.png"),
	preload("res://assets/image/ui/expedition/grafts/potato_mine.png"),
]
static var lab_textures: Dictionary[int, Texture2D] = {}

const GROUP_NAME := &"ExpeditionGraftCharms"

const HOST_MOUNTS := {
	1: ["Anim_face", Vector2(0.15, 0.72)],
	2: ["Anim_idle", Vector2(0.16, 0.78)],
	3: ["CherryBomb_left1", Vector2(0.31, 0.68)],
	4: ["Anim_face", Vector2(0.25, 0.70)],
	5: ["Anim_face", Vector2(0.25, 0.66)],
	17: ["", Vector2(0.37, 0.64)],
	23: ["", Vector2(0.35, 0.72)],
	24: ["", Vector2(0.28, 0.74)],
	26: ["", Vector2(0.32, 0.67)],
	31: ["", Vector2(0.28, 0.73)],
	34: ["", Vector2(0.33, 0.64)],
	36: ["Coffeebean_head", Vector2(0.33, 0.33)],
	42: ["", Vector2(0.34, 0.72)],
	46: ["", Vector2(0.33, 0.68)],
	47: ["", Vector2(0.34, 0.65)],
	48: ["CobCannon_log1", Vector2(0.38, 0.60)],
}


class Mount extends RefCounted:
	const SPREAD: Array[Vector2] = [
		Vector2.ZERO, Vector2(-0.12, -0.10), Vector2(0.12, 0.01),
		Vector2(0.24, -0.08), Vector2(0.33, 0.01),
	]
	const PROBE_STEP := 3.0

	var sprites: Array[Sprite2D] = []
	var preferred: Sprite2D
	var anchor: Sprite2D
	var fraction: Vector2
	var points := PackedVector2Array()
	var sample_key: Array = []


	func _init(body: Node2D, preferred_name: String, mount_fraction: Vector2) -> void:
		fraction = mount_fraction
		if not preferred_name.is_empty():
			preferred = body.find_child(preferred_name, true, false) as Sprite2D
		for sprite: Sprite2D in body.find_children("*", "Sprite2D", true, false):
			var part := str(sprite.name).to_lower()
			if sprite.texture != null and not part.contains("shadow") and not part.begins_with("cover"):
				sprites.append(sprite)


	func update() -> bool:
		var candidate := preferred if is_visible_part(preferred) else anchor
		if not is_visible_part(candidate):
			candidate = largest_visible_part()
		if not is_instance_valid(candidate):
			anchor = null
			sample_key.clear()
			return false
		var key := [candidate, candidate.texture, candidate.get_rect(), candidate.frame, candidate.region_rect,
			candidate.flip_h, candidate.flip_v]
		if key != sample_key:
			anchor = candidate
			sample_key = key
			points.clear()
			for offset in SPREAD:
				points.append(sample_pin(candidate, offset))
		return true


	func is_visible_part(sprite: Sprite2D) -> bool:
		return is_instance_valid(sprite) and sprite.is_visible_in_tree() and sprite.texture != null \
			and sprite.self_modulate.a > 0.05 and sprite.modulate.a > 0.05


	func largest_visible_part() -> Sprite2D:
		var largest: Sprite2D
		var best := 0.0
		for sprite: Sprite2D in sprites:
			if not is_visible_part(sprite):
				continue
			var score := sprite.get_rect().get_area() * absf(sprite.global_transform.determinant())
			if score > best:
				best = score
				largest = sprite
		return largest


	func sample_pin(sprite: Sprite2D, offset: Vector2) -> Vector2:
		var rect := sprite.get_rect()
		var ratio := (fraction + offset).clamp(Vector2(0.08, 0.12), Vector2(0.89, 0.85))
		if sprite.flip_h:
			ratio.x = 1.0 - ratio.x
		if sprite.flip_v:
			ratio.y = 1.0 - ratio.y
		var center := Vector2(0.5, 0.5)
		var desired := (rect.position + rect.size * ratio).floor() + center
		if sprite.is_pixel_opaque(desired):
			return desired
		for radius in range(1, 9):
			for direction in 8:
				var offset_in_pixels := Vector2.RIGHT.rotated(TAU * direction / 8.0) * radius * PROBE_STEP
				var point := desired + offset_in_pixels.round()
				if sprite.is_pixel_opaque(point):
					return point
		# Some animations pack a small visible frame into a much taller source texture.
		var nearest := Vector2.INF
		var distance := INF
		var start := rect.position.ceil() + center
		for y in range(0, int(rect.size.y), 3):
			for x in range(0, int(rect.size.x), 3):
				var point := start + Vector2(x, y)
				var current := point.distance_squared_to(desired)
				if current < distance and sprite.is_pixel_opaque(point):
					nearest = point
					distance = current
		return nearest


class Pendant extends Node2D:
	const STEM_TIPS: Array[Vector2] = [Vector2(-4, 8), Vector2(-9, 12), Vector2(4, 11), Vector2(10, 8), Vector2(15, 12)]
	const CHARM_SIZE := 11.0
	const STEM_SHADOW := Color("#26491d")
	const STEM_LIGHT := Color("#629744")

	@export_storage var texture: Texture2D
	@export_storage var slot: int
	var mount: Mount
	var elapsed := 0.0


	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		# A duplicated crush or bungee body keeps the last drawn pose.
		if mount == null:
			set_process(false)
			return
		_update_pose()


	func _process(delta: float) -> void:
		elapsed += delta
		_update_pose()


	func _update_pose() -> void:
		visible = mount.update() and mount.points[slot].is_finite()
		if not visible:
			return
		var anchor := mount.anchor
		var origin: Vector2 = get_parent().to_local(anchor.to_global(mount.points[slot]))
		var mirror := -1.0 if anchor.flip_h else 1.0
		var sway := sin(elapsed * 3.1 + float(slot) * 1.9) * 0.095
		transform = Transform2D(sway, Vector2(mirror, 1.0), 0.0, origin)


	func _draw() -> void:
		if texture == null:
			return

		var tip := STEM_TIPS[slot]
		var path := PackedVector2Array()
		var bend := Vector2(tip.x * 0.95, tip.y * 0.35)
		for index in range(9):
			var progress := float(index) / 8.0
			path.append(Vector2.ZERO.bezier_interpolate(bend, Vector2(tip.x, tip.y * 0.57), tip, progress))
		draw_polyline(path, STEM_SHADOW, 1.2, true)
		draw_polyline(path, STEM_LIGHT, 0.55, true)
		var image_size := texture.get_size()
		image_size *= CHARM_SIZE / maxf(image_size.x, image_size.y)
		draw_texture_rect(texture, Rect2(tip - Vector2(image_size.x * 0.5, 0.75), image_size), false)


static func texture_for(donor: int) -> Texture2D:
	if donor >= 1 and donor <= DONOR_TEXTURES.size():
		return DONOR_TEXTURES[donor - 1]
	if donor > 5 and donor in RoguelikeRun.Grafts.LAB_DONORS:
		if not lab_textures.has(donor):
			lab_textures[donor] = load("res://assets/image/ui/expedition/grafts/donor_%02d.png" % donor) as Texture2D
		return lab_textures[donor]
	return null


static func host_texture(plant: int) -> Texture2D:
	var texture := texture_for(plant)
	return texture if texture != null else card_texture(plant)


static func card_texture(plant: int) -> Texture2D:
	var card: Card = AllCards.all_plant_card_prefabs.get(plant)
	if card != null:
		var body := card.find_child("Body", true, false) as Node2D
		if body != null:
			var sprite := _find_mount(body, "")
			if sprite != null:
				return sprite.texture
	return null


static func attach(plant: Node2D, donors: Array[int]) -> void:
	var body := plant.get_node_or_null(^"Body") as Node2D
	if body == null:
		return

	var previous := body.get_node_or_null(NodePath(GROUP_NAME))
	if previous:
		body.remove_child(previous)
		previous.queue_free()
	if donors.is_empty():
		return

	var group := Node2D.new()
	group.name = GROUP_NAME
	body.add_child(group)
	var placement: Array = HOST_MOUNTS.get(int(plant.get("plant_type")), ["", Vector2(0.30, 0.71)])
	var mount := Mount.new(body, placement[0], placement[1])
	for donor in donors:
		var texture := texture_for(donor)
		if texture == null:
			continue
		var slot := group.get_child_count()
		if slot >= Pendant.STEM_TIPS.size():
			break
		var pendant := Pendant.new()
		pendant.texture = texture
		pendant.mount = mount
		pendant.slot = slot
		group.add_child(pendant)


static func _find_mount(body: Node2D, preferred: String) -> Sprite2D:
	if not preferred.is_empty():
		var node := body.find_child(preferred, true, false) as Sprite2D
		if node and node.texture:
			return node

	var fallback: Sprite2D
	var best_score := 0.0
	for sprite: Sprite2D in body.find_children("*", "Sprite2D", true, false):
		if sprite.texture == null or not sprite.visible:
			continue
		var name_lower := str(sprite.name).to_lower()
		if name_lower.contains("face") or name_lower.contains("head"):
			return sprite
		var score := sprite.get_rect().get_area() * absf(sprite.global_transform.determinant())
		if score > best_score:
			fallback = sprite
			best_score = score
	return fallback
