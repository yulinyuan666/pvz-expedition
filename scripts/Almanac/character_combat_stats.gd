extends RefCounted

const PlantType = CharacterRegistry.PlantType
const BulletType = BulletRegistry.BulletType

static func plant_attack(plant: Plant000Base) -> String:
	match plant.plant_type:
		PlantType.P007Chomper:
			return "%d（撕咬）" % (plant as Plant007Chomper).eat_attack
		PlantType.P015IceShroom:
			return "%d（冰冻）" % Character000Base.ICE_FREEZE_DAMAGE
		PlantType.P018Squash:
			return "%d（砸击）" % Zombie000Base.SQUASH_DAMAGE
		PlantType.P020TangleKelp:
			return "拖走并消灭目标"
		PlantType.P021Jalapeno:
			return "%d（整行爆炸）" % ZombieManager.JALAPENO_DAMAGE
		PlantType.P022Caltrop:
			return "%d（每次）" % (plant as Plant022Caltrop).attack_value
		PlantType.P023TorchWood:
			return "0（点燃后的豌豆：%s）" % projectile_attack(BulletType.Bullet006PeaFire)
		PlantType.P028Blover:
			return "吹走空中僵尸"
		PlantType.P035CornPult:
			if RoguelikeRun.has_battle_modifier("rainbow_butter"):
				return "0（黄油，定身）"
			return "%s（玉米） / %s（黄油）" % [
				projectile_attack(BulletType.Bullet010Corn),
				projectile_attack(BulletType.Bullet011Butter),
			]
		PlantType.P043GloomShroom:
			return "%d（每段）" % Plant043GloomShroom.DAMAGE_PER_PULSE
		PlantType.P047SpikeRock:
			return "%d（每次）" % (plant as Plant047SpikeRock).attack_value
		PlantType.P048CobCannon:
			return projectile_attack(BulletType.Bullet016CobCannon)

	var bomb := plant.get_node_or_null("BombComponent") as BombComponentBase
	if bomb != null:
		return "%d（爆炸）" % bomb.bomb_value

	var attack := plant.get_node_or_null("AttackComponent") as AttackComponentBulletBase
	if attack != null:
		var damage := projectile_attack(attack.attack_bullet_type)
		if attack.attack_bullet_type in [BulletType.Bullet012Melon, BulletType.Bullet015WinterMelon]:
			return damage
		return "%s（每发）" % damage

	return "0"

static func projectile_attack(bullet_type: BulletRegistry.BulletType) -> String:
	var scene: PackedScene = Global.bullet_registry.get_bullet_scenes(bullet_type)
	var projectile := scene.instantiate()
	var result: String
	if projectile is Bullet016CobCannon:
		var bomb := projectile.get_node("BombComponent") as BombComponentBase
		result = "%d（爆炸）" % bomb.bomb_value
	else:
		var bullet := projectile as Bullet000NormBase
		result = str(bullet.attack_value)
		var splash := bullet.get_node_or_null("SpatterComponent") as SpatterComponent
		if splash != null:
			result = "%d 直击，%d–%d 溅射" % [
				bullet.attack_value, splash.range_attack_value.x, splash.range_attack_value.y,
			]
	projectile.free()
	return result

static func zombie_health(zombie: Zombie000Base) -> String:
	var hp := zombie.hp_component as HpComponentZombie
	if zombie is Zombie014Bobsled:
		var rider_scene: PackedScene = Global.character_registry.get_zombie_info(
			CharacterRegistry.ZombieType.Z1001BobsledSingle, CharacterRegistry.ZombieInfoAttribute.ZombieScenes
		)
		var rider := rider_scene.instantiate()
		var rider_hp := rider.get_node("HpComponent") as HpComponentZombie
		var health := "%d（乘车时），下车后每只 %d" % [hp.max_hp, rider_hp.max_hp]
		rider.free()
		return health

	var armor := hp.max_hp_armor1 + hp.max_hp_armor2
	if armor == 0:
		return str(hp.max_hp)

	if hp.max_hp_armor1 > 0 and hp.max_hp_armor2 > 0:
		return "%d（本体 %d，护甲 %d + %d）" % [
			hp.max_hp + armor, hp.max_hp, hp.max_hp_armor1, hp.max_hp_armor2,
		]
	return "%d（本体 %d，护甲 %d）" % [hp.max_hp + armor, hp.max_hp, armor]
