## MOD-127：猎手移动与抵达遭遇的交接。三段分开：
## [method sense] 只读感知（不掷随机数、不改状态）；[method begin] / [method finish] 包住原 HunterSystem.on_player_step（移动）；
## [method handoff] 读开打前事件屏挂着的那只猎手（遭遇移交）。按实际移动序号（行动时钟累计、走过的点数、当前点）认步：
## 同点不同步是两步，同一步的重复通知只记一次。出现那一步的不追击、冷却、相邻开打全部沿用原规则；不改战斗选项。
class_name Mod127Step
extends RefCounted

const H := preload("res://core/run/mod_127/mod127_hunters.gd")

const X_OK := ""
const X_OFF := "off"                    # 猎手没装（MOD-06 关）
const X_PAUSED := "paused"              # 宿主暂停（不动、不开打；恢复不补追）
const X_DUP := "dup"                    # 同一步的重复通知
const X_NONE := "none"                  # 没有挂着的猎手遭遇
const X_GONE := "gone"                  # 挂着的猎手已不在
const X_CHANGED := "changed"            # 挂着的事件屏和这只猎手的身份对不上

var run: RunState = null
var cfg: Mod06Config = null
var save := ""
var book: Dictionary = {}
var paused := false
var sys: HunterSystem = null
var _cur: Dictionary = {}


static func fresh_book() -> Dictionary:
	return {"steps": {}, "encounters": [], "dups": 0, "skipped": 0}


func _init(p_run: RunState, p_cfg: Mod06Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg
	save = p_save
	book = p_book.duplicate(true) if p_book.has("steps") else fresh_book()


## 装上外壳（猎手关着 = null，什么都不接）
func install() -> HunterSystem:
	if cfg != null and not cfg.on(Mod06Keys.HUNTERS):
		return null
	sys = H.adopt(run, self)
	return sys


func installed() -> bool:
	return sys != null and run != null and run.hunters == sys


func live() -> bool:
	return installed() and not paused


## 实际移动序号：同点原地耗时，时钟变；走回旧点，走过的点数变；同一步的重复通知三者都不变
func seq() -> String:
	if run == null or run.travel == null:
		return ""
	var clock := run.travel.clock.total if run.travel.clock != null else 0
	return "%d|%d|%d" % [clock, run.travel.history.size(), run.travel.current_id]


## 只读感知：每只猎手在哪、离多远、感知到没有、现在够不够得着；不掷随机数、不改任何状态
func sense() -> Dictionary:
	var out := {"installed": installed(), "paused": paused, "seq": seq(), "spawned": false, "rng": -1, "hunters": [], "pending": -1}
	if not installed():
		return out
	out["spawned"] = sys.has_spawned
	out["rng"] = run.rng.index_of(HunterSystem.STREAM)
	out["pending"] = int(run.events.pending.get("hunter", -1)) if run.events != null else -1
	var seen := sys.visible_hunters()
	for h in sys.hunters:
		var def := sys.def_of(h)
		var d := sys.distance_to_player(h)
		out["hunters"].append({"uid": h.uid, "def": String(h.def_id), "node": h.node_id, "alive": h.alive, "cooldown": h.cooldown,
			"dist": d, "senses": h.alive and sys.senses_player(h), "sensed": h.sensed, "visible": seen.has(h),
			"reach": h.alive and def != null and h.cooldown <= 0 and d <= def.engage_range, "chase": h.chase})
	return out


func _view() -> Dictionary:
	var rows := {}
	for h in sys.hunters:
		rows[h.uid] = {"node": h.node_id, "alive": h.alive, "moved": h.moved, "chased": h.chased, "cooldown": h.cooldown, "sensed": h.sensed}
	return {"spawned": sys.has_spawned, "rng": run.rng.index_of(HunterSystem.STREAM), "rows": rows}


## 外壳调：这一步要不要真的走（暂停 / 重复通知不走）
func begin() -> bool:
	if not installed():
		return false
	if paused:
		book["skipped"] = int(book["skipped"]) + 1
		return false
	var k := seq()
	if (book["steps"] as Dictionary).has(k):
		book["dups"] = int(book["dups"]) + 1
		return false
	_cur = {"seq": k, "before": _view(), "pending": int(run.events.pending.get("hunter", -1))}
	return true


## 外壳调：原回合走完，记这一步的收据；这一步排上了开打前事件屏就记一次遭遇
func finish() -> void:
	if _cur.is_empty():
		return
	var before: Dictionary = _cur["before"]
	var after := _view()
	var moved := {}
	var chased := {}
	for uid in after["rows"]:
		var a: Dictionary = after["rows"][uid]
		var b: Dictionary = before["rows"].get(uid, {"node": a["node"], "moved": 0, "chased": 0})
		moved[uid] = int(a["moved"]) - int(b["moved"])
		chased[uid] = int(a["chased"]) - int(b["chased"])
	var spawned_now := not bool(before["spawned"]) and bool(after["spawned"])
	var engaged := int(run.events.pending.get("hunter", -1))
	if engaged == int(_cur["pending"]):
		engaged = -1
	var row := {"seq": _cur["seq"], "spawned_now": spawned_now, "born": after["rows"].size() - before["rows"].size(),
		"moved": moved, "chased": chased, "rng": int(after["rng"]) - int(before["rng"]), "engaged": engaged,
		"at": {}}
	for uid in after["rows"]:
		row["at"][uid] = after["rows"][uid]["node"]
	book["steps"][_cur["seq"]] = row
	if engaged >= 0:
		_note(engaged, "step")
	_cur = {}


## 外壳调：空下来再问一声（RunState.poke_hunters）时排上的遭遇
func note_poke() -> void:
	var uid := int(run.events.pending.get("hunter", -1))
	if uid >= 0:
		_note(uid, "poke")


func _note(uid: int, how: String) -> void:
	var h := sys.by_uid(uid)
	book["encounters"].append({"seq": seq(), "uid": uid, "def": String(h.def_id) if h != null else "", "loss": String(h.loss_id) if h != null else "",
		"node": int(run.events.pending.get("node", -1)), "event": String(run.events.pending.get("event", "")), "how": how})


func encounters_of(uid: int) -> int:
	var n := 0
	for e in book["encounters"]:
		if int(e["uid"]) == uid:
			n += 1
	return n


## 遭遇移交：开打前事件屏挂着的是哪只猎手、身份对不对得上、选项原样列出（不改选项）
func handoff() -> Dictionary:
	var out := {"ok": false, "why": X_NONE, "uid": -1, "def": "", "loss": "", "node": -1, "event": "", "options": [], "known": false, "count": 0}
	if not installed():
		out["why"] = X_OFF
		return out
	var p := run.events.pending
	if p.is_empty() or String(p.get("type", "")) != String(HunterSystem.TYPE):
		return out
	var uid := int(p.get("hunter", -1))
	out["uid"] = uid
	out["node"] = int(p.get("node", -1))
	out["event"] = String(p.get("event", ""))
	var ev := run.events.pending_event()
	if ev != null:
		for o in ev.options:
			out["options"].append(o.label)
	var h := sys.by_uid(uid)
	if h == null or not h.alive:
		out["why"] = X_GONE
		return out
	var opt := sys.loss_option_of(h)
	out["def"] = String(h.def_id)
	out["loss"] = String(opt.id) if opt != null else ""
	var want := HunterSystem.ENCOUNTER_PREFIX + String(h.def_id) + ("/" + String(opt.id) if opt != null else "")
	for e in book["encounters"]:
		if int(e["uid"]) == uid and int(e["node"]) == out["node"]:
			out["known"] = true
	out["count"] = encounters_of(uid)
	out["why"] = X_OK if out["event"] == want else X_CHANGED
	out["ok"] = out["why"] == X_OK
	return out


func receipt(k: String) -> Dictionary:
	return (book["steps"] as Dictionary).get(k, {})
