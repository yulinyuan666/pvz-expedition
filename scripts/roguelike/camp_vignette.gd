
extends Control

const ILLUSTRATION := preload("res://assets/image/ui/expedition/campfire_illustration.png")
const INK_SHADER := preload("res://scripts/roguelike/camp_art.gdshader")
const ART_SIZE := Vector2(820, 320)
var art: Node2D
var ink: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink = ShaderMaterial.new()
	ink.shader = INK_SHADER
	art = Node2D.new()
	art.name = "CampIllustration"
	add_child(art)
	var log_fire := Sprite2D.new()
	log_fire.name = "TorchwoodCampfire"
	log_fire.texture = ILLUSTRATION
	log_fire.position = Vector2(410, 166)
	log_fire.scale = Vector2.ONE * (ART_SIZE.x / ILLUSTRATION.get_width())
	art.add_child(log_fire)
	var sketch := Control.new()
	sketch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(sketch)
	sketch.draw.connect(draw_ground_sketch.bind(sketch))
	add_plant(CharacterRegistry.PlantType.P001PeaShooterSingle, Vector2(538, 250), Vector2(-1.0, 1.0))
	add_plant(CharacterRegistry.PlantType.P002SunFlower, Vector2(643, 226), Vector2.ONE * 1.08)
	add_plant(CharacterRegistry.PlantType.P004WallNut, Vector2(696, 266), Vector2.ONE * 0.87)
	resized.connect(fit)
	fit()


func fit() -> void:
	var scale_factor := minf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	art.scale = Vector2.ONE * scale_factor
	art.position = (size - ART_SIZE * scale_factor) * 0.5


func draw_ground_sketch(sketch: Control) -> void:
	for at in [Vector2(614, 238), Vector2(668, 272), Vector2(719, 269)]:
		sketch.draw_polyline(PackedVector2Array([at, at + Vector2(9, -5), at + Vector2(12, -2),
			at + Vector2(16, -7), at + Vector2(15, 0), at + Vector2(28, -2)]), Color("#786b45"), 1.05, true)


func add_plant(type: CharacterRegistry.PlantType, center: Vector2, size_factor: Vector2) -> void:
	var scene: PackedScene = Global.character_registry.get_plant_info(type, CharacterRegistry.PlantInfoAttribute.PlantScenes)
	var plant := scene.instantiate() as Plant000Base
	plant.init_plant({Plant000Base.E_PInitAttr.CharacterInitType: Character000Base.E_CharacterInitType.IsShow})
	plant.position = center
	plant.scale = size_factor
	art.add_child(plant)
	grade(plant)


func grade(actor: Node) -> void:
	for sprite: Sprite2D in actor.find_children("*", "Sprite2D", true, false):
		if sprite.material == null:
			sprite.material = ink

func bind_actions(buttons: Array) -> void:
	for index in 3:
		var prop := Node2D.new()
		art.add_child(prop)
		prop.position = [Vector2(172, 205), Vector2(390, 297), Vector2(608, 293)][index]
		prop.draw.connect(draw_prop.bind(prop, index))
		var target: Button = buttons[index]
		target.mouse_entered.connect(func():
			if target.disabled:
				return
			prop.set_meta("lit", true)
			prop.queue_redraw()
			if index == 1:
				var swing := prop.create_tween()
				swing.tween_property(prop, "rotation", -0.14, 0.08)
				swing.tween_property(prop, "rotation", 0.10, 0.12)
				swing.tween_property(prop, "rotation", 0.0, 0.10)
		)
		target.mouse_exited.connect(func():
			prop.set_meta("lit", false)
			prop.queue_redraw()
		)


func draw_prop(prop: Node2D, index: int) -> void:
	var ink_color := Color("#57391f")
	if prop.get_meta("lit", false):
		for radius in range(48, 6, -3):
			prop.draw_circle(Vector2(0, -14), radius, Color(1, 0.68, 0.12, 0.074))
	prop.draw_line(Vector2(-20, 1), Vector2(19, 1), Color("#89623e88"), 3, true)
	match index:
		0:
			for width in [10, 6]:
				prop.draw_line(Vector2(-16,-4), Vector2(10,-27), ink_color if width == 10 else Color("#be7c3e"), width, true)
			for width in [16, 12]:
				prop.draw_line(Vector2(-2,-35), Vector2(20,-15), ink_color if width == 16 else Color("#959580"), width, true)
		1:
			prop.draw_line(Vector2(0,-12), Vector2(0,-34), ink_color, 3)
			for side in [-1,1]:
				prop.draw_set_transform(Vector2(side * 8,-32), -side * 0.58, Vector2(1,0.55))
				prop.draw_circle(Vector2.ZERO, 11, ink_color)
				prop.draw_circle(Vector2.ZERO, 9, Color("#91a34d"))
			prop.draw_set_transform(Vector2.ZERO)
			prop.draw_rect(Rect2(-11,-17,22,17), Color("#bd673b"))
			prop.draw_rect(Rect2(-11,-17,22,17), ink_color, false, 2)
			prop.draw_rect(Rect2(-14,-19,28,6), Color("#e19859"))
			prop.draw_rect(Rect2(-14,-19,28,6), ink_color, false, 2)
		2:
			prop.draw_rect(Rect2(-7,-31,14,12), Color("#a76c3a"))
			prop.draw_rect(Rect2(-7,-31,14,12), ink_color, false, 2)
			prop.draw_circle(Vector2(0,-12), 14, ink_color)
			prop.draw_circle(Vector2(0,-12), 12, Color("#b9533c"))
			prop.draw_line(Vector2(-7,-12),Vector2(7,-12),Color.CORNSILK,4)
			prop.draw_line(Vector2(0,-19),Vector2(0,-5),Color.CORNSILK,4)
