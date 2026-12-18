## MOD-154：图鉴事实与成就授予分开看（不改 GameFlow、Achievements、MetaState）。
##
## - [method split]：按真实成就条件（[member AchievementDef.kind]）分出依赖图鉴的（codex_count / codex_has，
##   [constant Mod09Keys.CODEX_KINDS]）和不依赖的，原定义顺序不变；
## - [method view]：只读资格。每枚一行：分组、进度、目标、已完成、达成、闸门（done / met / not_met / paused 图鉴关暂停 /
##   off 成就关 / unlock_all 全部解锁不计）、还没有的解锁；附戳。不写局外、不攒通知；
## - [method grant]：一次授予。一个请求只调一次宿主 [method GameFlow.check_achievements]（成就、解锁、通知、补发难度解锁、存盘全由宿主做），
##   返回前后差异与预演是否一致。同号返回第一次的结果，戳对不上拒绝。
## 图鉴关时宿主在局终把这一局的点亮还原（旧记录保留），依赖图鉴的成就暂停：开回来只按当时局外的图鉴算，不补关停期间的获得事实。
class_name Mod154Awards
extends RefCounted

const M := preload("res://core/run/mod_10/mod10_settle.gd")

const CODEX := "codex"
const PLAIN := "plain"

const DONE := "done"
const MET := "met"
const NOT_MET := "not_met"
const PAUSED := "paused"
const OFF := "off"
const UNLOCK_ALL := "unlock_all"

var _done: Dictionary = {}
var _busy := false


static func group_of(def: AchievementDef) -> String:
	return CODEX if def != null and Mod09Keys.CODEX_KINDS.has(def.kind) else PLAIN


## {codex: [id], plain: [id]}，各自保持原定义顺序
static func split(defs: Array) -> Dictionary:
	var out := {CODEX: [], PLAIN: []}
	for d in defs:
		var def := d as AchievementDef
		if def != null:
			(out[group_of(def)] as Array).append(String(def.id))
	return out


## 本趟两条开关（宿主原问法）与全部解锁
static func switches(flow: GameFlow) -> Dictionary:
	return {"codex": flow.settle_on(M.KEY_CODEX), "achievements": flow.settle_on(M.KEY_ACHIEVEMENTS),
		"unlock_all": flow.settings != null and flow.settings.unlock_all}


## 只读资格：{sw, rows, will: [会授予的 id], stamp}
static func view(flow: GameFlow) -> Dictionary:
	var sw := switches(flow)
	var meta := flow.meta
	var rows: Array = []
	var will: Array = []
	for d in flow.achievement_defs:
		var def := d as AchievementDef
		if def == null:
			continue
		var g := group_of(def)
		var row := {"id": String(def.id), "kind": String(def.kind), "group": g, "progress": def.progress(meta), "goal": def.goal(),
			"done": meta.has_achievement(def.id), "met": def.is_met(meta), "new_unlocks": []}
		for u in def.grants:
			if not meta.has_unlock(u):
				(row["new_unlocks"] as Array).append(String(u))
		var gate := NOT_MET
		if bool(row["done"]):
			gate = DONE
		elif not bool(sw["achievements"]):
			gate = OFF
		elif bool(sw["unlock_all"]):
			gate = UNLOCK_ALL
		elif g == CODEX and not bool(sw["codex"]):
			gate = PAUSED
		elif bool(row["met"]):
			gate = MET
		row["gate"] = gate
		if gate == MET:
			will.append(row["id"])
		rows.append(row)
	return {"sw": sw, "rows": rows, "will": will, "stamp": _stamp(sw, rows, meta)}


static func _stamp(sw: Dictionary, rows: Array, meta: MetaState) -> String:
	var keys: Array = meta.achievements.keys()
	keys.sort()
	var un: Array = []
	for u in meta.unlocks:
		un.append(String(u))
	un.sort()
	var parts: Array = [sw, keys, un, meta.codex.size()]
	for r in rows:
		parts.append([r["id"], r["progress"], r["gate"]])
	return "%08x" % (hash(str(parts)) & 0xffffffff)


## 一次授予。[param req]：{id, stamp}
func grant(flow: GameFlow, req: Dictionary) -> Dictionary:
	var rid := String(req.get("id", ""))
	if rid == "":
		return {"ok": false, "why": "no_id"}
	if _done.has(rid):
		var again: Dictionary = (_done[rid] as Dictionary).duplicate(true)
		again["reused"] = true
		return again
	if _busy:
		return {"ok": false, "why": "busy"}
	var before := view(flow)
	if String(req.get("stamp", "")) != String(before["stamp"]):
		return _finish(rid, {"ok": false, "why": "stale", "stamp": before["stamp"]})
	var ach0: Dictionary = flow.meta.achievements.duplicate()
	var un0: Array = flow.meta.unlocks.duplicate()
	var codex0: Dictionary = flow.meta.codex.duplicate()
	var notes0 := flow._notes.size()
	_busy = true
	var got := flow.check_achievements()
	_busy = false
	var ids: Array = []
	for d in got:
		ids.append(String(d.id))
	var new_unlocks: Array = []
	for u in flow.meta.unlocks:
		if not un0.has(u):
			new_unlocks.append(String(u))
	var new_ach: Array = []
	for k in flow.meta.achievements:
		if not ach0.has(k):
			new_ach.append(String(k))
	return _finish(rid, {"ok": true, "why": "", "got": ids, "predicted": before["will"], "match": ids == before["will"],
		"new_achievements": new_ach, "new_unlocks": new_unlocks, "notes_added": flow._notes.size() - notes0,
		"codex_same": flow.meta.codex == codex0, "before": before, "after": view(flow)})


func _finish(rid: String, res: Dictionary) -> Dictionary:
	res["reused"] = false
	_done[rid] = res.duplicate(true)
	return res
