## MOD-645：把一份现成的格阵形状交给真实的格阵生成器跑一遍（铺点、连边、断边、附加点、定类型都是原生成器的）。
## 只用来对照附加点的引用顺序：形状每次另抄一份传进来，生成器改不到原配置
class_name Mod645ShapeGen
extends LatticeMapGenerator

var given: LatticeShape = null


func _init(p_shape: LatticeShape = null) -> void:
	given = p_shape


func shape(_cfg: Resource) -> LatticeShape:
	return given
