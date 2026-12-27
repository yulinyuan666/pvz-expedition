extends Plant000Base
class_name Plant016DoomShroom

@onready var bomb_component: BombComponentBase = %BombComponent

func ready_norm_signal_connect():
	super()
	bomb_component.signal_bomb_once.connect(create_crater)


func create_crater() -> void:
	if bomb_component.is_bomb and not RoguelikeRun.has_battle_modifier("ash_no_crater"):
		plant_cell.create_crater()


## 亡语
func death_language():
	bomb_component.judge_death_bomb()
