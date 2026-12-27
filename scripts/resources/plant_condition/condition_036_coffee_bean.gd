extends ResourcePlantCondition
class_name ResourcePlantConditionCoffeeBean


## 特殊植物种植函数判断是否可以种植，特殊植物重写,如墓碑吞噬者，咖啡豆等
func _judge_special_plants_condition(plant_cell:PlantCell) -> bool:
	return plant_cell.coffee_target() != null
