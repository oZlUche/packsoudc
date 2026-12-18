## MOD-182 接线样板：GameFlow.begin 传给 RunState.start 的列表改为 [method Mod182Sources.ids]。
## 宿主正式接线只改 begin 里那一处调用；这里用子类等价演示（只换 meta_buffs 的取法，不动存档、科技、偏好与定义）。
class_name Mod182Flow
extends GameFlow

var mod182_cfg: Mod182Config = null


func meta_buffs() -> Array[StringName]:
	if mod182_cfg == null:
		return super.meta_buffs()
	return Mod182Sources.ids(meta, buff_defs, mod182_cfg)
