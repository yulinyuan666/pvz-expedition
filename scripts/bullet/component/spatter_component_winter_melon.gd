extends SpatterComponent
class_name SpatterComponentWinterMelon

var time_be_decelerated :float = 3.0


func attack_enemy(enemy:Character000Base, damage_per_enemy:int):
	if enemy is Zombie000Base and owner is Bullet000NormBase and not owner.graft_hit.is_empty():
		owner.hit_zombie(enemy, damage_per_enemy, BulletRegistry.AttackMode.Penetration, false)
	else:
		enemy.be_attacked_bullet(damage_per_enemy, BulletRegistry.AttackMode.Penetration, true, false)
	enemy.be_ice_decelerate(time_be_decelerated)
