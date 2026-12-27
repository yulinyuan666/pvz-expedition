extends Zombie000Base

const GEAR_SHADER := preload("res://scripts/character/zombie/black_football_gear.gdshader")


func _ready() -> void:
	super()
	var gear := ShaderMaterial.new()
	gear.shader = GEAR_SHADER
	for sprite: Sprite2D in body.find_children("*", "Sprite2D", true, false):
		if sprite.material == null:
			sprite.material = gear

