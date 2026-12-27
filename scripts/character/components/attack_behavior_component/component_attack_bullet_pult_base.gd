extends AttackComponentBulletBase
class_name AttackComponentBulletPultBase
## 投手类子弹攻击组件

## 最后一个目标敌人位置
var last_target_enemy_global_pos :Vector2
var last_target_enemy:Character000Base
## 每次攻击时,先更新最前面敌人
## 攻击间隔后触发执行攻击
func _on_bullet_attack_cd_timer_timeout() -> void:
	graft_first_shot = true
	last_target_enemy = detect_component.update_first_enemy()
	if graft_tracking and not is_instance_valid(last_target_enemy):
		last_target_enemy = ExpeditionGraftCombat.tracking_target(owner.global_position, can_attack_zombie_status)
	#print(last_target_enemy)
	if is_instance_valid(last_target_enemy):
		last_target_enemy_global_pos = last_target_enemy.global_position
		# 在这里调用实际攻击逻辑
		animation_tree.set(attack_para, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _shoot_bullet() -> void:
	match owner.plant_type if owner is Plant000Base else 0:
		CharacterRegistry.PlantType.P033CabbagePult:
			shoot_cabbage()
		CharacterRegistry.PlantType.P040MelonPult:
			if RoguelikeRun.has_battle_modifier("pult_cherry") and RoguelikeRun.rng.randf() < 0.10:
				launch_expedition_lob(true)
			else:
				super()
			RoguelikeRun.PultModifiers.on_shot(owner)
		_:
			super()


func shoot_cabbage() -> void:
	var extras := RoguelikeRun.PultModifiers.cabbage_support_count()
	if RoguelikeRun.has_battle_modifier("pult_cabbage_purchase"):
		extras += RoguelikeRun.cabbage_bonus_throws
	if extras == 0 and not RoguelikeRun.has_battle_modifier("pult_cabbage_butter"):
		super._shoot_bullet()
		return
	signal_shoot_bullet.emit()
	launch_projectile(attack_bullet_type, 0)
	if RoguelikeRun.has_battle_modifier("pult_cabbage_butter") and RoguelikeRun.rng.randf() < 0.25:
		launch_projectile(BulletRegistry.BulletType.Bullet011Butter, 0, Vector2(-9.0, -5.0))
	for index in extras:
		launch_projectile(BulletRegistry.BulletType.Bullet009Cabbage, 0, Vector2(-9.0 - 9.0 * index, 5.0 + 5.0 * index))
	play_throw_sfx()


func launch_expedition_lob(cherry := false) -> void:
	var start := markers_2d_bullet[0].global_position
	var destination := last_target_enemy.global_position if is_instance_valid(last_target_enemy) else last_target_enemy_global_pos
	var shell: Bullet016CobCannon = Global.bullet_registry.get_bullet_scenes(BulletRegistry.BulletType.Bullet016CobCannon).instantiate()
	shell.expedition_plant_power = RoguelikeRun.CombatModifiers.plant_attack_factor(owner)
	shell.expedition_from_fleeting = owner.is_from_fleeting_card
	shell.init_lob(start, destination, owner.lane, owner.plant_type, cherry)
	shell.z_index = owner.lane * 50 + 45
	shell.position = bullets.to_local(destination)
	if owner is Plant000Base and is_instance_valid(owner.graft_combat) \
			and not owner.graft_combat.modify_cannon(shell, start, destination):
		shell.free()
	else:
		bullets.add_child(shell)
	signal_shoot_bullet.emit()
	play_throw_sfx()


func get_bullet_paras(marker_2d_bullet_glo_pos:Vector2, ray_direction:Vector2) -> Dictionary[Bullet000NormBase.E_InitParasAttr,Variant]:
	var bullet_paras = super(marker_2d_bullet_glo_pos, ray_direction)
	bullet_paras[Bullet000NormBase.E_InitParasAttr.EnemyGloPos] = last_target_enemy_global_pos
	if is_instance_valid(last_target_enemy):
		bullet_paras[Bullet000NormBase.E_InitParasAttr.Enemy] = last_target_enemy
	bullet_paras[Bullet000NormBase.E_InitParasAttr.EnemyGloPos] = last_target_enemy_global_pos
	return bullet_paras
