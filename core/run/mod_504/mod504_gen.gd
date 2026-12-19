## MOD-504 隔离格阵生成器：形状直接由对照代码给，不读配置；只给对照用，不登记进生成器表。
class_name Mod504Gen
extends LatticeMapGenerator

var given: LatticeShape = null


func shape(_cfg: Resource) -> LatticeShape:
	return given
