## MOD-484 混入的其他作用域效果（地图）：掉落查询里不该出现。
class_name Mod484Other
extends Effect

@export var tag: String = ""


func scope() -> StringName:
	return EffectScope.MAP
