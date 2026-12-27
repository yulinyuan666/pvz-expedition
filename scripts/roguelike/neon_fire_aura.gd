extends RefCounted

const SHADER := preload("res://scripts/roguelike/neon_fire_aura.gdshader")


static func attach(parent: Node2D, size: Vector2, center: Vector2, projectile := false) -> void:
	var aura := ColorRect.new()
	aura.name = "RainbowNeonAura"
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aura.size = size
	aura.position = center - size * 0.5
	aura.z_index = -1
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("projectile", projectile)
	aura.material = material
	parent.add_child(aura)
