extends Plant000Base
class_name Plant022Caltrop

@onready var detect_component: DetectComponent = $DetectComponent

@export var attack_value:=20
@export_group("动画状态")
@export var is_attack:=false
var is_flattened := false


## 初始化正常出战角色信号连接
func ready_norm_signal_connect():
	super()
	detect_component.signal_can_attack.connect(func():is_attack = true)
	detect_component.signal_not_can_attack.connect(func():is_attack = false)

## 攻击一次
func _attack_once():
	SoundManager.play_character_SFX("Throw")
	var all_enemy_can_be_attacked = detect_component.get_all_enemy_can_be_attacked()
	if not all_enemy_can_be_attacked.is_empty():
		graft_contact_attack(all_enemy_can_be_attacked[0] as Zombie000Base)
	for i in range(all_enemy_can_be_attacked.size() - 1, -1, -1):
		var enemy:Character000Base = all_enemy_can_be_attacked[i]
		if enemy is Zombie000Base:
			var zombie = enemy as Zombie000Base
			hit_with_plant_attack(zombie, roundi(attack_value * RoguelikeRun.CombatModifiers.plant_attack_factor(self)), BulletRegistry.AttackMode.Real)

## 被压扁
## [character:Character000Base] 发动攻击的角色
func be_flattened_from_enemy(character:Character000Base):
	if not is_flattened:
		character.be_caltrop()
		if consume_graft_crush_guard():
			return
		is_flattened = not has_meta(&"expedition_protected")
		super(character)
