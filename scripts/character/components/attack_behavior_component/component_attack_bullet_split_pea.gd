extends AttackComponentBulletBase
class_name AttackComponentBulletSplitPea


## 攻击间隔后触发执行攻击
func _on_bullet_attack_cd_timer_timeout() -> void:
	graft_first_shot = true
	# 在这里调用实际攻击逻辑
	if not RoguelikeRun.has_battle_modifier("rainbow_split_pea"):
		animation_tree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	animation_tree.set("parameters/OneShot 2/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func set_cancel_attack():
	#animation_tree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	#animation_tree.set("parameters/OneShot 2/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	pass

## 发射子弹（动画调用）
func _shoot_bullet():
	if RoguelikeRun.has_battle_modifier("rainbow_split_pea"):
		return
	launch_projectile(attack_bullet_type, 0)
	play_throw_sfx()

func _shoot_bullet_2():
	launch_projectile(attack_bullet_type, 1)
	play_throw_sfx()
