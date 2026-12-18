## MOD-125：普通地图事件的选项与结果交接。把 NodeEvents.pending_event / option_state / choose / resume_held_option
## 分成只读预览与一次提交：预览绑定本趟、点、事件实例与原选项（序号 + 选项内容摘要，两项同名也分得开）；
## 确认前重查锁定原因，只调一次原 choose；原结果挂起（held_option）时记下进度，只经原 resume_held_option 续做一次。
## 不接管猎手、搜索遭遇与战斗事件，不重抽已有事件。原 NodeEvents 与 RunState 只读。
class_name Mod125Choice
extends RefCounted

const X_OK := ""
const X_BAD := "bad"
const X_OFF := "off"                     # 普通事件关：不派新事件
const X_OVER := "over"
const X_NONE := "none"                   # 没有等着选的事件
const X_NOT_MINE := "not_mine"           # 猎手、搜索遭遇、战斗事件：不归这里
const X_MOVED := "moved"                 # 人不在这个事件的点上
const X_EXPIRED := "expired"             # 预览的那个事件已经不在（选过了、换了别的事件）
const X_OPTION := "option"               # 序号对不上原选项（内容摘要不同）
const X_LOCKED := "locked"               # 现在选不了：原因见 lock
const X_SAVE := "save"
const X_REPLAY := "replay"
const X_REQ_CLASH := "req_clash"
const X_BUSY := "busy"
const X_NO_HELD := "no_held"             # 没有挂起要续的
const X_REFUSED := "refused"             # 原入口拒了（核对都过了，不该发生）

const ST_DONE := "done"
const ST_HELD := "held"

const BATTLE_TYPES := ["battle", "elite", "core"]

var run: RunState = null
var cfg: Mod06Config = null
var save := ""
var book: Dictionary = {}
var _busy := false


static func fresh_book() -> Dictionary:
	return {"reqs": {}, "held": {}}


func _init(p_run: RunState, p_cfg: Mod06Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg
	save = p_save
	book = p_book.duplicate(true) if p_book.has("reqs") and p_book.has("held") else fresh_book()


## 选项内容摘要：文字（各语言）、标签、条件与后果的脚本和参数
static func option_digest(o: EventOption) -> String:
	var parts: Array = [o.label, o.labels, o.tags.map(func(x: StringName) -> String: return String(x))]
	for group in [o.requires, o.outcomes]:
		var g: Array = []
		for r in group:
			g.append(var_to_str(r.get_property_list().filter(func(p: Dictionary) -> bool: return int(p["usage"]) & PROPERTY_USAGE_STORAGE != 0 and String(p["name"]) != "script")
				.map(func(p: Dictionary) -> Array: return [p["name"], r.get(p["name"])])) + "@" + String((r as Resource).get_script().resource_path))
		parts.append(g)
	return var_to_str(parts).sha256_text()


func trip() -> String:
	return "%s|%d|%s" % [save, run.run_seed, String(run.chapter.id) if run.chapter != null else ""]


## 事件实例：本趟 + 待选记录 + 那个点的内容（冻结的奖励在里面）
func instance_of() -> String:
	var ev := run.events
	var node := ev.pending_node()
	return var_to_str([trip(), ev.pending, node.content if node != null else {}]).sha256_text()


func _scope() -> String:
	if run == null or run.events == null:
		return X_BAD
	if run.is_over():
		return X_OVER
	if cfg != null and not cfg.on(Mod06Keys.EVENTS):
		return X_OFF
	var ev := run.events
	if ev.pending.is_empty() or ev.pending_event() == null:
		return X_NONE
	var p := ev.pending
	if int(p.get("hunter", -1)) >= 0 or bool(p.get("search_stage", false)) or bool(p.get("search_encounter", false)) \
			or BATTLE_TYPES.has(String(p.get("type", ""))) or ev.extra_defs.has(StringName(String(p.get("event", "")))):
		return X_NOT_MINE
	if run.travel != null and run.travel.current_id != int(p.get("node", -1)):
		return X_MOVED
	return X_OK


## 只读预览：{why, trip, node, event, inst, options: [{i, label, digest, ok, lock}]}
func look() -> Dictionary:
	var out := {"why": X_BAD, "save": save, "trip": "", "node": -1, "event": "", "inst": "", "options": []}
	var s := _scope()
	out["why"] = s
	if s != X_OK:
		return out
	var ev := run.events
	var def := ev.pending_event()
	out["trip"] = trip()
	out["node"] = int(ev.pending["node"])
	out["event"] = String(def.id)
	out["inst"] = instance_of()
	var opts: Array = []
	for i in def.options.size():
		var o := def.options[i] as EventOption
		var st := ev.option_state(i)
		opts.append({"i": i, "label": o.label_for(), "digest": option_digest(o), "ok": bool(st["ok"]), "lock": String(st["why"])})
	out["options"] = opts
	return out


## 选第 i 项的凭据（不执行）
func pick(view: Dictionary, i: int) -> Dictionary:
	if String(view.get("why", X_BAD)) != X_OK or i < 0 or i >= (view["options"] as Array).size():
		return {"why": String(view.get("why", X_BAD)) if String(view.get("why", X_BAD)) != X_OK else X_OPTION}
	var o: Dictionary = view["options"][i]
	return {"why": X_OK if bool(o["ok"]) else X_LOCKED, "lock": o["lock"], "save": save, "trip": view["trip"], "node": view["node"],
		"event": view["event"], "inst": view["inst"], "i": i, "digest": o["digest"]}


func _facts() -> Dictionary:
	var items: Array = []
	for c in [run.board, run.storage]:
		if c != null:
			for inst in (c as ItemContainer).items():
				items.append([(inst as ItemInstance).uid, String((inst as ItemInstance).def.id)])
	items.sort()
	return {"wallet": run.wallet.balance if run.wallet != null else 0, "clock": run.travel.clock.total if run.travel != null and run.travel.clock != null else 0,
		"rng": var_to_str(run.rng.to_dict()).sha256_text() if run.rng != null else "", "items": items, "phase": run.phase,
		"vitality": run.vitality.current if run.vitality != null else 0}


## 一次提交：{ok, why, lock, receipt}
func go(ticket: Dictionary, req: String) -> Dictionary:
	if run == null or req == "":
		return {"ok": false, "why": X_BAD, "receipt": {}}
	if _busy:
		return {"ok": false, "why": X_BUSY, "receipt": {}}
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old["save"]) == save and String(old["inst"]) == String(ticket.get("inst", "")) and int(old["i"]) == int(ticket.get("i", -1)):
			return {"ok": true, "why": X_REPLAY, "receipt": old.duplicate(true)}
		return {"ok": false, "why": X_REQ_CLASH, "receipt": {}}
	if String(ticket.get("why", X_BAD)) not in [X_OK, X_LOCKED]:
		return {"ok": false, "why": String(ticket.get("why", X_BAD)), "receipt": {}}
	if String(ticket.get("save", "")) != save:
		return {"ok": false, "why": X_SAVE, "receipt": {}}
	var now := look()
	if String(now["why"]) == X_NONE:
		return {"ok": false, "why": X_EXPIRED, "receipt": {}}
	if String(now["why"]) != X_OK:
		return {"ok": false, "why": String(now["why"]), "receipt": {}}
	if String(now["inst"]) != String(ticket.get("inst", "")) or int(now["node"]) != int(ticket.get("node", -1)):
		return {"ok": false, "why": X_EXPIRED, "receipt": {}}
	var i := int(ticket.get("i", -1))
	if i < 0 or i >= (now["options"] as Array).size() or String(now["options"][i]["digest"]) != String(ticket.get("digest", "")):
		return {"ok": false, "why": X_OPTION, "receipt": {}}
	var st := run.events.option_state(i)
	if not bool(st["ok"]):
		return {"ok": false, "why": X_LOCKED, "lock": String(st["why"]), "receipt": {}}
	var f0 := _facts()
	var ends: Array = []
	var on_phase := func(p: int, reason: StringName) -> void: ends.append([p, String(reason)])
	run.phase_changed.connect(on_phase)
	_busy = true
	var ok := run.events.choose(i)
	_busy = false
	run.phase_changed.disconnect(on_phase)
	if not ok:
		return {"ok": false, "why": X_REFUSED, "receipt": {}}
	var held := run.events.held_option.duplicate(true)
	var receipt := {"req": req, "save": save, "trip": String(now["trip"]), "node": int(now["node"]), "event": String(now["event"]), "inst": String(now["inst"]),
		"i": i, "digest": String(ticket["digest"]), "before": f0, "after": _facts(), "ends": ends, "state": ST_HELD if not held.is_empty() else ST_DONE,
		"held": held, "next": String(run.events.pending.get("event", ""))}
	var b := book.duplicate(true)
	(b["reqs"] as Dictionary)[req] = receipt
	if not held.is_empty():
		(b["held"] as Dictionary)[req] = held
	book = b
	return {"ok": true, "why": X_OK, "receipt": receipt}


static func _norm(v: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(v)))


## 挂起的那个选项续做一次（只经原 resume_held_option）：{ok, why, receipt}
func resume(req: String) -> Dictionary:
	if run == null or not (book["reqs"] as Dictionary).has(req):
		return {"ok": false, "why": X_BAD, "receipt": {}}
	var rc: Dictionary = book["reqs"][req]
	if String(rc["state"]) == ST_DONE:
		return {"ok": true, "why": X_REPLAY, "receipt": rc.duplicate(true)}
	if _busy:
		return {"ok": false, "why": X_BUSY, "receipt": {}}
	var held: Dictionary = run.events.held_option
	if held.is_empty() or _norm(held) != _norm(book["held"].get(req, {})):
		return {"ok": false, "why": X_NO_HELD, "receipt": {}}
	var f0 := _facts()
	_busy = true
	var ok := run.events.resume_held_option()
	_busy = false
	if not ok:
		return {"ok": false, "why": X_REFUSED, "receipt": {}}
	var b := book.duplicate(true)
	var r2: Dictionary = (b["reqs"] as Dictionary)[req]
	r2["state"] = ST_DONE
	r2["resumed"] = {"before": f0, "after": _facts()}
	(b["held"] as Dictionary).erase(req)
	book = b
	return {"ok": true, "why": X_OK, "receipt": r2.duplicate(true)}
