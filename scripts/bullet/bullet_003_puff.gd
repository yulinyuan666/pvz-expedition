extends BulletLinear000Base

const CHILL_DURATION := 3.0

var chills_on_hit := false
var pierces_enemies := false
var hit_targets: Dictionary[int, bool] = {}


func init_bullet(bullet_paras: Dictionary) -> void:
	super(bullet_paras)
	if bullet_paras.get(E_InitParasAttr.SourcePlant) != CharacterRegistry.PlantType.P009PuffShroom:
		return
	chills_on_hit = RoguelikeRun.has_battle_modifier("mushroom_puff_slow")
	pierces_enemies = RoguelikeRun.has_battle_modifier("mushroom_puff_pierce")
	if pierces_enemies:
		max_distance = 2000.0
		max_attack_num = -1
		bullet_mode = BulletRegistry.AttackMode.Penetration


func attack_once(enemy: Character000Base) -> void:
	if pierces_enemies:
		if enemy == null:
			queue_free()
			return
		if enemy.is_death or hit_targets.has(enemy.get_instance_id()):
			return
		hit_targets[enemy.get_instance_id()] = true
		var template := bullet_effect
		bullet_effect = template.duplicate() as BulletEffect000Base
		add_child(bullet_effect)
		bullet_effect.owner = self
		super(enemy)
		bullet_effect = template
	else:
		super(enemy)
	if chills_on_hit and enemy is Zombie000Base and not enemy.is_death and not enemy.is_hypno:
		enemy.be_ice_decelerate(CHILL_DURATION)
