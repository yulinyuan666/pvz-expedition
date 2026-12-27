extends Label
class_name LabelZombieSum

func _ready() -> void:
	hide()
	EventBus.subscribe("main_game_progress_update", _on_main_game_progress_update)

func _on_main_game_progress_update(main_game_progress: MainGameManager.E_MainGameProgress) -> void:
	visible = not RoguelikeRun.in_battle() and main_game_progress not in [
		MainGameManager.E_MainGameProgress.CHOOSE_CARD,
		MainGameManager.E_MainGameProgress.RE_CHOOSE_CARD,
	]

