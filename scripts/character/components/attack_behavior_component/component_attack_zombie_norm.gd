extends AttackComponentBase
class_name AttackComponentZombieNorm
## 普通僵尸攻击组件

@export_group("每秒伤害值")
@export var init_attack_value_per_min :int = 100
## Base chew frequency relative to a normal zombie.
@export var base_bite_speed_multiplier := 1.0

## 每分钟攻击值
var curr_attack_value_per_min :int = 100
enum E_AttackValueFactor{
	Death,			## 死亡，攻击力置为0
	Speed,			## 攻击速度，
	PaperDrop,		## 报纸掉落，攻击力翻倍
	JacksonEnter,	## 舞王入场时,攻击值为0
}

var attack_value_factor:Dictionary[E_AttackValueFactor, float] = {}
## 间隔帧数
const BITE_TICK_FRAMES := 8
var frame_counter := 0.0
var expedition_bite_multiplier := 1.0
var expedition_bite_speed_multiplier := 1.0


func _ready() -> void:
	super()
	curr_attack_value_per_min = init_attack_value_per_min

## 修改攻击速度,通过修改攻击值实现
func owner_update_speed(speed_product:float):
	#print("攻击组件修改攻击速度")
	update_attack_value(speed_product, E_AttackValueFactor.Speed)

## 修改攻击值
func update_attack_value(value:float, influence_factor:E_AttackValueFactor):
	attack_value_factor[influence_factor] = value
	var res_product = GlobalUtils.get_dic_product(attack_value_factor)
	curr_attack_value_per_min = int(init_attack_value_per_min * res_product)

func attack_start() -> void:
	owner.set_expedition_bite_speed(current_bite_speed())
	super()


func attack_end() -> void:
	owner.set_expedition_bite_speed(1.0)
	super()


func current_bite_speed() -> float:
	var speed := base_bite_speed_multiplier
	if detect_component.enemy_can_be_attacked is Plant000Base:
		speed *= RoguelikeRun.CombatModifiers.crowded_bite_factor(owner)
		if not owner.is_hypno:
			speed *= expedition_bite_speed_multiplier
			if owner.get_meta(&"expedition_garlic_bite", false):
				speed *= 0.60
	return speed


func _physics_process(delta: float) -> void:
	var attacking := is_enabling and is_attack_res
	var bite_speed := current_bite_speed() if attacking else 1.0
	owner.set_expedition_bite_speed(bite_speed)
	if not attacking:
		return
	frame_counter += owner.hypno_attack_speed * bite_speed
	while frame_counter >= BITE_TICK_FRAMES:
		frame_counter -= BITE_TICK_FRAMES
		var enemy := detect_component.enemy_can_be_attacked
		if not is_attack_res or not is_instance_valid(enemy) or enemy.is_death:
			break
		bite_enemy(delta)


func bite_enemy(delta: float) -> void:
	var bite_power := curr_attack_value_per_min * delta * BITE_TICK_FRAMES * expedition_bite_multiplier
	if bite_power >= 1.0:
		detect_component.enemy_can_be_attacked.be_zombie_eat(int(bite_power), owner)


## 攻击一次发亮，动画调用
func attack_once():
	if is_instance_valid(detect_component.enemy_can_be_attacked) and not owner.is_death:
		detect_component.enemy_can_be_attacked.be_zombie_eat_once(owner)
		RoguelikeRun.CombatModifiers.first_bite(owner)
		SoundManager.play_character_SFX("Chomp")
	elif is_instance_valid(detect_component.brain):
		#detect_component = detect_component as DetectComponentZombie
		detect_component.brain.be_attack_once(25)
		SoundManager.play_character_SFX("Chomp")



