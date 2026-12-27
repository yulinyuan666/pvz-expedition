extends Plant000Base
class_name Plant038UmbrellaLeaf

@export var is_activate_umbrella:=false

func _on_area_2d_umbrella_area_entered(area: Area2D) -> void:
	var area_owner = area.owner
	## 如果是蹦极僵尸
	if area_owner is Zombie021Bungi:
		is_activate_umbrella = true
		area_owner.be_umbrella_leaf()
		refresh_cards()

func activete_umbrella():
	z_index = 101
	is_activate_umbrella = true
	refresh_cards()

## 激活保护伞一次,动画调用
func activate_umbrella_once():
	is_activate_umbrella = false
	z_index = 0



func refresh_cards() -> void:
	if not RoguelikeRun.battle_actions_running() or not RoguelikeRun.has_battle_modifier("utility_umbrella_five"):
		return
	for card: Card in Global.main_game.card_manager.card_slot_battle.curr_cards:
		if card._cool_timer > 0:
			card.reduce_and_flash_cooldown(2.0)
