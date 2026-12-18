## MOD-112：委托领取与奖励入账共用回执。领取协调台：先在隔离副本（存档读出的另一份 MetaState）上调真实
## [method Commissions.claim]，得到奖励、委托状态与告示栏前后；再对真实存档调同一入口，核对结果与副本一致后写盘，
## 奖励、委托状态与回执一次交回。按存档、委托实例（委托 id + 第几轮）与请求号核对：
## 同号同单 = 回原回执；同号换单、同单换号、跨档的单都拒，不发奖。旧回执（MOD-100 账本，没有存档与实例）核不出归属：
## 只留作旧记录，不配给任何请求。沿用营地开关：关着仍能领手上办成的旧单（[Mod05CampHost] commission.claim），
## 不自动接单、不补信（不调 sync / refresh）。写盘失败：真实存档退回领取前，回执不记，可同号重发。
class_name Mod112Claim
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")

const X_OK := ""
const X_BAD := "bad"
const X_REPLAY := "replay"
const X_REQ_CLASH := "req_clash"     # 同号换单
const X_CLAIMED := "claimed"         # 同单换号：这一轮已领
const X_SAVE := "save"               # 不是这个存档的单
const X_STALE := "stale"             # 报价后委托换了轮次
const X_HIDDEN := "hidden"
const X_NOT_READY := "not_ready"
const X_UNVERIFIED := "unverified"   # 旧回执核不出归属
const X_BUSY := "busy"               # 这一单正在领（回调重入）
const X_MISMATCH := "mismatch"       # 真实结果与副本不符：退回
const X_WRITE := "write"

var flow: GameFlow = null
var snap: Dictionary = {}
var save := ""
var book: Dictionary = {}
var writer: Callable = Callable()       # () -> bool，默认 flow.save_meta
var on_commit: Callable = Callable()    # (receipt) -> void，交回之后通知宿主（可重入）
var _busy: Dictionary = {}


static func fresh_book() -> Dictionary:
	return {"v": 1, "reqs": {}, "insts": {}, "legacy": {}}


## MOD-100 账本的 claims：没有存档与实例，只留作旧记录
static func adopt_legacy(book0: Dictionary, claims: Dictionary) -> Dictionary:
	var b := book0.duplicate(true)
	for req in claims:
		(b["legacy"] as Dictionary)[String(req)] = (claims[req] as Dictionary).duplicate(true) if claims[req] is Dictionary else {}
	return b


func _init(p_flow: GameFlow, p_snap: Dictionary, p_save: String, p_book: Dictionary = {}) -> void:
	flow = p_flow
	snap = p_snap
	save = p_save
	book = p_book.duplicate(true) if not p_book.is_empty() else fresh_book()


## 委托实例：id + 这一轮是第几次领（可重复委托每轮不同）
static func inst_of(meta: MetaState, id: StringName) -> String:
	return "%s#%d" % [String(id), int(meta.commissions.entry(id).get("times", 0)) + 1]


static func board_of(meta: MetaState, id: StringName) -> Dictionary:
	var cb := meta.commissions
	return {"state": cb.state_of(id), "times": int(cb.entry(id).get("times", 0)), "pins": cb.pins.duplicate(),
		"taken": Array(cb.taken()).map(func(x: StringName) -> String: return String(x)), "receipts": cb.receipts.size(),
		"note": (cb.notes.get(String(id), {}) as Dictionary).duplicate(true)}


static func items_of(meta: MetaState) -> Dictionary:
	var out := {}
	for inst in meta.warehouse.items():
		var k := String((inst as ItemInstance).def.id)
		out[k] = int(out.get(k, 0)) + 1
	for inst in meta.reward_pending:
		var k := "pending:" + String((inst as ItemInstance).def.id)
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


## 报价（只读）
func quote(id: StringName) -> Dictionary:
	if flow == null:
		return {"save": save, "id": String(id), "inst": "", "ready": false}
	return {"save": save, "id": String(id), "inst": inst_of(flow.meta, id), "ready": Commissions.is_ready(flow.meta.commissions, id)}


func _no(why: String, extra: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "receipt": extra}


## 一次领取：{ok, why, receipt}
func claim(ticket: Dictionary, req: String) -> Dictionary:
	var id := StringName(String(ticket.get("id", "")))
	var inst := String(ticket.get("inst", ""))
	if flow == null or req == "" or id == &"" or inst == "":
		return _no(X_BAD)
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old["save"]) == save and String(old["inst"]) == inst:
			return {"ok": true, "why": X_REPLAY, "receipt": old.duplicate(true)}
		return _no(X_REQ_CLASH)
	if (book["legacy"] as Dictionary).has(req):
		return _no(X_UNVERIFIED)
	var key := "%s|%s" % [save, inst]
	if (book["insts"] as Dictionary).has(key):
		return _no(X_CLAIMED)
	if _busy.has(key):
		return _no(X_BUSY)
	if String(ticket.get("save", "")) != save:
		return _no(X_SAVE)
	var r := H.new(flow, snap).ask("commission.claim", {"taken": flow.meta.commissions.in_hand().has(id)})
	if not bool(r["ok"]):
		return _no(H.refused(r))
	var d := Commissions.def(id)
	if d == null:
		return _no(X_BAD)
	if not flow.commissions_visible():
		return _no(X_HIDDEN)
	if inst_of(flow.meta, id) != inst:
		return _no(X_STALE)
	if not Commissions.is_ready(flow.meta.commissions, id):
		return _no(X_NOT_READY)
	# 1. 隔离副本
	var before := flow.meta.to_dict()
	var copy := MetaState.from_dict(JSON.parse_string(JSON.stringify(before)), flow.items, flow.meta.rules, flow.tech_defs)
	if copy == null:
		return _no(X_BAD)
	var items0 := items_of(copy)
	var funds0 := copy.funds
	var board0 := board_of(copy, id)
	var sim := Commissions.claim(copy, d, flow.items)
	if not bool(sim["ok"]):
		return _no(X_NOT_READY)
	var want := {"got": JSON.parse_string(JSON.stringify(sim["got"])), "funds": copy.funds - funds0, "items": _diff(items0, items_of(copy)),
		"board": board_of(copy, id)}
	# 2. 真实存档，同一入口
	_busy[key] = true
	var real_items0 := items_of(flow.meta)
	var real_funds0 := flow.meta.funds
	var got := Commissions.claim(flow.meta, d, flow.items)
	var have := {"got": JSON.parse_string(JSON.stringify(got.get("got", {}))), "funds": flow.meta.funds - real_funds0,
		"items": _diff(real_items0, items_of(flow.meta)), "board": board_of(flow.meta, id)}
	if not bool(got["ok"]) or JSON.stringify(have) != JSON.stringify(want):
		_restore(before)
		_busy.erase(key)
		return _no(X_MISMATCH, {"want": want, "have": have})
	var receipt := {"req": req, "save": save, "inst": inst, "id": String(id), "got": want["got"], "funds": want["funds"],
		"items": want["items"], "board_before": board0, "board_after": want["board"]}
	var w: Callable = writer if writer.is_valid() else flow.save_meta
	if not bool(w.call()):
		_restore(before)
		_busy.erase(key)
		return _no(X_WRITE)
	var b := book.duplicate(true)
	(b["reqs"] as Dictionary)[req] = receipt
	(b["insts"] as Dictionary)[key] = req
	book = b
	_busy.erase(key)
	if on_commit.is_valid():
		on_commit.call(receipt.duplicate(true))
	return {"ok": true, "why": X_OK, "receipt": receipt}


func _restore(before: Dictionary) -> void:
	flow.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(before)), flow.items, flow.meta.rules, flow.tech_defs)
