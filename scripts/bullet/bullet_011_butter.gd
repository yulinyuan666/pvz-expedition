extends Bullet000ParabolaBase

## 黄油控制时间
@export var butter_time:float = 4.0

func _ready() -> void:
	if expedition_source_plant == CharacterRegistry.PlantType.P035CornPult and RoguelikeRun.has_battle_modifier("rainbow_butter"):
		attack_value = 0
	super()

## 攻击一次
func attack_once(enemy:Character000Base):
	super(enemy)
	if enemy is Zombie000Base:
		enemy.be_butter(butter_time)
