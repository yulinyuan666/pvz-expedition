extends Plant000Base
class_name Plant011FumeShroom

@onready var attack_component: AttackComponentBulletBase = $AttackComponent
@onready var bullet_fx: Node2D = %Bullet_FX
var all_bullet_fx :Array[GPUParticles2D]

func ready_norm():
	if RoguelikeRun.has_battle_modifier("mushroom_fume_day"):
		is_sleep_in_day = false
	super()
	for p in bullet_fx.get_children():
		all_bullet_fx.append(p)

## 初始化正常出战角色信号连接
func ready_norm_signal_connect():
	super()
	signal_update_speed.connect(attack_component.owner_update_speed)


func enable_daylight_combat() -> void:
	is_sleep_in_day = false
	if is_sleeping:
		sleep_component.end_sleep()


func _start_shoot():
	for gpu_particles_2d in all_bullet_fx:
		gpu_particles_2d.emitting = true
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.has_battle_modifier("mushroom_fume_push"):
		return
	for enemy in attack_component.detect_component.get_all_enemy_can_be_attacked():
		if enemy is Zombie000Base and not enemy.is_death and not enemy.is_hypno:
			enemy.move_component.push_back(plant_cell.size.x * 0.1)

func _end_shoot():
	#print("结束")
	for gpu_particles_2d in all_bullet_fx:
		gpu_particles_2d.emitting = false

