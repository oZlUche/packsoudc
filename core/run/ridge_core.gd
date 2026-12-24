## RIDGE-BOSS-02：雷鸣山径的首领 —— 敌池里雷殿之主、雷羽母鹫、喊山的人（RIDGE-BOSS-03）权重一样，三选一写进核心点内容，整局固定、读档不变。
## 做法和矿井一样（[MineCore]），这里只补入图迹象
class_name RidgeCore
extends RefCounted

const CHAPTER := &"thunder_ridge"
const BOSSES: Array[StringName] = [&"thunder_sovereign", &"storm_matriarch", &"echo_herald"]


## 仅正式准备页调用。续玩不会经过这里
static func apply(run: RunState, gear: DifficultyDef) -> void:
	MineCore.stamp_sign(run, gear, CHAPTER, BOSSES)


## 这一局的首领是谁（没有返回空）
static func boss_of(run: RunState) -> StringName:
	return MineCore.find_boss(run, BOSSES)
