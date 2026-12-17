## MOD-18 A1：玩家在万神院分组目录里看到哪些演练。
##
## 以原版为准：目录行取 [method P07PantheonGroups.all_rows]（资格每次现读，马库斯那两项再看 [method P07PantheonMarcus.ready]），
## 只按 ID 拿掉被开关停掉的马库斯那一项，其余行原顺序、原双语、原标签不动。两项都关时角色组照原四项，不留空位；组空了不给组。
## 开关不读信仰、不读实战协防或换位预测，也不被它们读。
class_name Mod18PracticeRules
extends RefCounted

const K := preload("res://core/run/mod_18/mod18_practice_keys.gd")

const WHY_OK := ""
const WHY_NOT_OURS := "not_ours"   # 不是这两项（本卡不管，照原版）
const WHY_NOT_READY := "not_ready" # 原版资格不够（马库斯不在 / 入口没接上 / 目录没开）


## 这一项此刻能不能演练：{"ok", "why", "key"}。不是马库斯两项 = 照原版（ok 看原版行里有没有）
static func allowed(flow: GameFlow, res: Dictionary, id: StringName) -> Dictionary:
	var key := K.key_of(id)
	if key == "":
		var there := _ids(P07PantheonGroups.all_rows(flow)).has(id) and P07PantheonGroups.open(flow)
		return {"ok": there, "why": WHY_NOT_OURS if there else WHY_NOT_READY, "key": ""}
	if not K.on(res, key):
		return {"ok": false, "why": K.why(res, key), "key": key}
	if not P07PantheonMarcus.ready(flow, id) or not P07PantheonGroups.open(flow):
		return {"ok": false, "why": WHY_NOT_READY, "key": key}
	return {"ok": true, "why": WHY_OK, "key": key}


## 目录所有行（原格式），拿掉被停掉的马库斯那一项
static func all_rows(flow: GameFlow, res: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in P07PantheonGroups.all_rows(flow):
		var id := StringName(String(r["id"]))
		if K.key_of(id) != "" and not K.on(res, K.key_of(id)):
			continue
		out.append(r)
	return out


## 目录开不开：原版开着，且过滤后还有行
static func open(flow: GameFlow, res: Dictionary) -> bool:
	return P07PantheonGroups.open(flow) and not all_rows(flow, res).is_empty()


## 一组的行（同 [method P07PantheonGroups.rows] 的格式）
static func rows(flow: GameFlow, res: Dictionary, group: StringName) -> Array[Dictionary]:
	var keep := _ids(all_rows(flow, res))
	var out: Array[Dictionary] = []
	for r in P07PantheonGroups.rows(flow, group):
		if keep.has(StringName(String(r["id"]))):
			out.append(r)
	return out


## 有行的组（空组不给）
static func groups(flow: GameFlow, res: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for g in P07PantheonGroups.GROUPS:
		if not rows(flow, res, g).is_empty():
			out.append(g)
	return out


## 看得见的 ID（按目录顺序）
static func visible_ids(flow: GameFlow, res: Dictionary) -> Array[StringName]:
	return _ids(all_rows(flow, res)) if P07PantheonGroups.open(flow) else [] as Array[StringName]


static func _ids(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for r in list:
		out.append(StringName(String(r["id"])))
	return out
