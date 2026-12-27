extends BulletLinear000Base
class_name Bullet006PeaFire

const BLUE_FLAME = preload("res://scripts/roguelike/blue_flame.tres")
const NeonFireAura = preload("res://scripts/roguelike/neon_fire_aura.gd")
var is_blue_flame := false

@onready var anim_lib: AnimationPlayer = $Body/AnimLib
@onready var spatter_component: SpatterComponent = $SpatterComponent

func _ready() -> void:
	super()
	anim_lib.play(&"ALL_ANIMS")
	if is_blue_flame:
		NeonFireAura.attach(body, Vector2(106.0, 64.0), Vector2(-20.0, 0.0), true)
		for sprite in body.find_children("*", "Sprite2D", true, false):
			sprite.material = BLUE_FLAME
		for sprite in bullet_effect.find_children("*", "Sprite2D", true, false):
			sprite.material = BLUE_FLAME


func enable_blue_flame(source_damage: int) -> void:
	is_blue_flame = true
	attack_value = source_damage * 3

## 攻击一次
func attack_once(enemy:Character000Base):
	super(enemy)
	if bullet_camp == CharacterRegistry.CharacterType.Zombie:
		return
	if is_instance_valid(enemy):
		enemy.cancel_ice()
	spatter_component.spatter_all_area_zombie(enemy)
