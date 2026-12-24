## MOD-07：局内七项能力的键表（v1）。按点暂存、拖拽合成、地图增益、腰带、进食和营地餐食沿用 main 已有模块键，
## 不另造同名开关；主动技能与烤制原来没有开关，新增独立键。
class_name Mod07Keys
extends RefCounted

const VERSION := 1

const SKILLS := &"run.skills"
const ROAST := &"run.roast"

## 新增独立键（读法同 MOD-06：写了非布尔值 = invalid，回到默认开）
const ORDER: Array[StringName] = [SKILLS, ROAST]

## 七项能力 → 键。module = 沿用已有模块键；own = 本卡新增
const ABILITIES := {
	"stash": {"key": &"node_storage", "kind": "module", "off": "原有暂存只可取回；离点遗留的实物按原整理流程留在该点，不丢、不带走"},
	"craft": {"key": &"crafting", "kind": "module", "off": "不合成，摆放照常"},
	"buff": {"key": &"buff", "kind": "module", "off": "地图增益不发、不走时"},
	"belt": {"key": &"belt", "kind": "module", "off": "腰带不收不用；角色固有技能不受影响"},
	"skills": {"key": SKILLS, "kind": "own", "off": "主动技能不能用、不立旗；已立旗的照常结算"},
	"food": {"key": &"food", "kind": "module", "off": "局内不能进食"},
	"meal": {"key": &"meal", "kind": "module", "off": "营地餐食效果停；口粮照常可吃"},
	"roast": {"key": ROAST, "kind": "own", "off": "篝火不能烤；生食规则不变"},
}


static func has(key: StringName) -> bool:
	return ORDER.has(key)
