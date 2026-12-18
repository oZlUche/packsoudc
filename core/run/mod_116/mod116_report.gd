## MOD-116：委托交货与当场结案。交货预览把玩家选定的 UID、委托实例（id + 第几轮）与当前阶段绑在一张单上：
## 预览 = 在隔离副本（存档读出的另一份 MetaState）上跑原 [method Commissions.report]，列出实际交哪几件、跳过哪几件（原因）、
## 阶段与进度前后、当场结案的奖励与设施授权；预览不动真实存档。确认时重报一次，单子变了（撤单、换件、阶段变、锁件等）就拒；
## 再对真实存档按单上那几件跑同一入口，结果与副本逐项一致才写盘，奖励随交货一起交回 —— 不再调 claim。
## 已办成（等点完成）的旧单只读核对，领取归 MOD-112。关委托：不新推阶段，进度与已有领取权原样留着。
class_name Mod116Report
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const X_OK := ""
const X_BAD := "bad"
const X_OFF := "off"                     # 委托键关：不新推阶段
const X_HIDDEN := "hidden"
const X_NOT_TAKEN := "not_taken"
const X_READY := "ready_to_claim"        # 办成了等点完成：只读，领取走 MOD-112
const X_NOT_CAMP := "not_camp"           # 当前这一步不在营地办
const X_DUP_UID := "dup_uid"
const X_NONE := "none"                   # 选的件一件都交不了
const X_STALE := "stale"
const X_SAVE := "save"
const X_REPLAY := "replay"
const X_REQ_CLASH := "req_clash"
const X_MISMATCH := "mismatch"
const X_WRITE := "write"

const SKIP_GONE := "gone"
const SKIP_LOCKED := "locked"
const SKIP_UNFIT := "unfit"
const SKIP_OVER := "over_need"

var flow: GameFlow = null
var snap: Dictionary = {}
var save := ""
var book: Dictionary = {}
var writer: Callable = Callable()


static func fresh_book() -> Dictionary:
	return {"v": 1, "reqs": {}}


func _init(p_flow: GameFlow, p_snap: Dictionary, p_save: String, p_book: Dictionary = {}) -> void:
	flow = p_flow
	snap = p_snap
	save = p_save
	book = p_book.duplicate(true) if not p_book.is_empty() else fresh_book()


static func inst_of(meta: MetaState, id: StringName) -> String:
	return "%s#%d" % [String(id), int(meta.commissions.entry(id).get("times", 0)) + 1]


static func _entry(meta: MetaState, id: StringName) -> Dictionary:
	var e: Dictionary = meta.commissions.entry(id).duplicate(true)
	return {"state": String(e.get("state", "")), "stage": int(e.get("stage", 0)), "progress": int(e.get("progress", 0)),
		"times": int(e.get("times", 0)), "keys": (e.get("keys", []) as Array).size()}


static func _items(meta: MetaState) -> Dictionary:
	var out := {}
	for inst in meta.warehouse.items():
		var k := String((inst as ItemInstance).def.id)
		out[k] = int(out.get(k, 0)) + 1
	return out


static func _diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k in b:
		var n := int(b[k]) - int(a.get(k, 0))
		if n != 0:
			out[k] = n
	for k in a:
		if not b.has(k):
			out[k] = -int(a[k])
	return out


## 选的每件：交 / 跳过（原因）。顺序照原交货（能挑的排序，够数为止）
static func _sort(meta: MetaState, d: CommissionDef, stage: int, uids: Array) -> Dictionary:
	var need := Commissions.hand_in_need(meta, d, stage)
	var choices := Commissions.hand_in_choices(meta, d, stage)
	var want := {}
	for u in uids:
		want[int(u)] = true
	var take: Array = []
	var skip := {}
	for it in choices:
		if want.has(it.uid):
			if take.size() < need:
				take.append(it.uid)
			else:
				skip[str(it.uid)] = SKIP_OVER
	for u in uids:
		if take.has(int(u)) or skip.has(str(int(u))):
			continue
		var inst := meta.warehouse.get_item(int(u))
		if inst == null:
			skip[str(int(u))] = SKIP_GONE
		elif inst.is_locked_by_player():
			skip[str(int(u))] = SKIP_LOCKED
		else:
			skip[str(int(u))] = SKIP_UNFIT
	var defs := {}
	for u in take:
		defs[str(u)] = String(meta.warehouse.get_item(int(u)).def.id)
	return {"need": need, "take": take, "skip": skip, "defs": defs}


func _copy() -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(flow.meta.to_dict())), flow.items, flow.meta.rules, flow.tech_defs)


## 跑一次原交货，记下前后
static func _run(meta: MetaState, d: CommissionDef, items: ItemDatabase, uids: Array) -> Dictionary:
	var e0 := _entry(meta, d.id)
	var it0 := _items(meta)
	var f0 := meta.funds
	var g0 := meta.commissions.grants.duplicate(true)
	var r := Commissions.report(meta, d, items, uids)
	return {"ok": bool(r.get("ok", false)), "done": bool(r.get("done", false)), "handed": int(r.get("handed", 0)), "step": bool(r.get("step", false)),
		"ready": bool(r.get("ready", false)), "got": JSON.parse_string(JSON.stringify(r.get("got", {}))), "before": e0, "after": _entry(meta, d.id),
		"funds": meta.funds - f0, "items": _diff(it0, _items(meta)), "grants": _diff_keys(g0, meta.commissions.grants), "state": meta.commissions.state_of(d.id)}


static func _diff_keys(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in b:
		if not a.has(k):
			out.append(String(k))
	return out


## 预览（只读）：{why, save, id, inst, stage, goal, take, skip, sim, stamp}
func quote(id: StringName, uids: Array = []) -> Dictionary:
	var out := {"why": X_BAD, "save": save, "id": String(id), "uids": uids.duplicate(), "inst": "", "stage": -1, "goal": "", "take": [], "skip": {},
		"sim": {}, "stamp": ""}
	if flow == null or id == &"":
		return out
	var d := Commissions.def(id)
	if d == null:
		return out
	out["inst"] = inst_of(flow.meta, id)
	var seen := {}
	for u in uids:
		if seen.has(int(u)):
			out["why"] = X_DUP_UID
			return out
		seen[int(u)] = true
	var cb := flow.meta.commissions
	if cb.state_of(id) == CommissionBook.READY:
		out["why"] = X_READY
		return out
	var s := Commissions.current_stage(cb, id)
	if s < 0:
		out["why"] = X_NOT_TAKEN
		return out
	out["stage"] = s
	out["goal"] = String(d.stages[s].goal)
	if not Commissions.CAMP_GOALS.has(d.stages[s].goal):
		out["why"] = X_NOT_CAMP
		return out
	var hand := d.stages[s].goal == &"hand_in"
	if hand:
		var sorted := _sort(flow.meta, d, s, uids if not uids.is_empty() else Commissions.hand_in_picks(flow.meta, d, s).map(func(i: ItemInstance) -> int: return i.uid))
		out["take"] = sorted["take"]
		out["skip"] = sorted["skip"]
		out["defs"] = sorted["defs"]
		if (out["take"] as Array).is_empty():
			out["why"] = X_NONE
			return out
	var copy := _copy()
	if copy == null:
		return out
	out["sim"] = _run(copy, d, flow.items, out["take"])
	if not bool(out["sim"]["ok"]):
		out["why"] = X_NONE
		return out
	out["why"] = X_OK
	out["stamp"] = JSON.stringify([out["inst"], _entry(flow.meta, id), out["take"], out["defs"] if hand else {}, out["sim"]]).sha256_text()
	return out


## 确认：{ok, why, receipt}
func confirm(ticket: Dictionary, req: String) -> Dictionary:
	if flow == null or req == "" or String(ticket.get("id", "")) == "":
		return {"ok": false, "why": X_BAD, "receipt": {}}
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old["save"]) == save and String(old["inst"]) == String(ticket.get("inst", "")) and int(old["stage"]) == int(ticket.get("stage", -1)):
			return {"ok": true, "why": X_REPLAY, "receipt": old.duplicate(true)}
		return {"ok": false, "why": X_REQ_CLASH, "receipt": {}}
	if String(ticket.get("save", "")) != save:
		return {"ok": false, "why": X_SAVE, "receipt": {}}
	if not K.on(snap, K.COMMISSIONS):
		return {"ok": false, "why": X_OFF, "receipt": {}}
	if not flow.commissions_visible():
		return {"ok": false, "why": X_HIDDEN, "receipt": {}}
	var id := StringName(String(ticket["id"]))
	var now := quote(id, ticket.get("uids", []))
	if String(now["why"]) != X_OK:
		return {"ok": false, "why": String(now["why"]), "receipt": {}}
	if String(now["stamp"]) != String(ticket.get("stamp", "")):
		return {"ok": false, "why": X_STALE, "receipt": {}}
	var d := Commissions.def(id)
	var before := flow.meta.to_dict()
	var real := _run(flow.meta, d, flow.items, now["take"])
	if JSON.stringify(JSON.parse_string(JSON.stringify(real))) != JSON.stringify(JSON.parse_string(JSON.stringify(now["sim"]))):
		_restore(before)
		return {"ok": false, "why": X_MISMATCH, "receipt": {"want": now["sim"], "have": real}}
	var w: Callable = writer if writer.is_valid() else flow.save_meta
	if not bool(w.call()):
		_restore(before)
		return {"ok": false, "why": X_WRITE, "receipt": {}}
	var receipt := {"req": req, "save": save, "id": String(id), "inst": String(now["inst"]), "stage": int(now["stage"]), "take": now["take"],
		"skip": now["skip"], "done": real["done"], "got": real["got"], "funds": real["funds"], "items": real["items"], "grants": real["grants"],
		"before": real["before"], "after": real["after"], "state": real["state"]}
	var b := book.duplicate(true)
	(b["reqs"] as Dictionary)[req] = receipt
	book = b
	return {"ok": true, "why": X_OK, "receipt": receipt}


func _restore(before: Dictionary) -> void:
	flow.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(before)), flow.items, flow.meta.rules, flow.tech_defs)
