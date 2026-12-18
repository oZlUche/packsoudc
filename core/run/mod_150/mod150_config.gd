## MOD-150：自然生长这一趟的三条开关与模块暂停（只读本趟快照，不写存档、不改宿主）。
## 走步生长 items.growth、阶段效果 items.growth_effects、军功 items.honor 各管各的：
## 关走步只停累计与离板清零，关阶段效果只停编译加成，军功照常。
class_name Mod150Config
extends RefCounted

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")

const MODULE := &"growth"


## {growth, effects, honor, paused, steps}；steps = 这一趟走步生长真的在跑（模块没暂停且开关开）
static func of(run: RunState) -> Dictionary:
	if run == null:
		return {"growth": false, "effects": false, "honor": false, "paused": true, "steps": false}
	var growth := run.item_on(K.GROWTH)
	var paused := run.module_paused(MODULE)
	return {
		"growth": growth,
		"effects": run.item_on(K.GROWTH_EFFECTS),
		"honor": run.item_on(K.HONOR),
		"paused": paused,
		"steps": growth and not paused,
	}


## 停着的原因："" = 在跑；"paused" 模块暂停；"off" 本趟关
static func why_off(run: RunState) -> String:
	var c := of(run)
	if bool(c["paused"]):
		return "paused"
	if not bool(c["growth"]):
		return "off"
	return ""
