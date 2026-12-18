## MOD-118：撤离收费与关门时点核对。把 Mod06Actions.row 的撤离行、RunState.try_extract 与 NodeEvents.pay_extract_fee 的条件收在一处：
## 按玩家实际所在的点与阶段重读费用、关门时点、倒计时与钱包；预览不扣款，确认只经原 try_extract 扣一次。
## 关收费（MOD-06 落点时抹掉 fee）就走原免费路径；倒计时造成的关门照旧。首领胜利直撤（extract_after_boss）不经这里。
class_name Mod118Extract
extends RefCounted

const X_OK := ""
const X_BAD := "bad"
const X_OVER := "over"                   # 这一局已经结束
const X_NOT_ON_MAP := "not_on_map"       # 不在地图阶段（战斗、事件里等）
const X_NOT_EXTRACT := "not_extract"     # 站的不是撤离点
const X_CLOSED := "closed"               # 倒计时关门
const X_SHORT := "short"                 # 钱不够
const X_MOVED := "moved"                 # 预览后换了点
const X_STALE := "stale"                 # 费用、关门时点、倒计时或钱包变了
const X_SAVE := "save"
const X_REPLAY := "replay"
const X_REQ_CLASH := "req_clash"
const X_BUSY := "busy"                   # 撤离结算回调里重入
const X_REFUSED := "refused"             # 核对都过了、原入口仍拒（不该发生）：原样报回，没动

var run: RunState = null
var save := ""
var book: Dictionary = {}
var _busy := false


static func fresh_book() -> Dictionary:
	return {"reqs": {}}


func _init(p_run: RunState, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	save = p_save
	book = p_book.duplicate(true) if p_book.has("reqs") else fresh_book()


## 当前这一点的撤离事实（只读）
func facts() -> Dictionary:
	var out := {"node": -1, "type": "", "phase": -1, "fee": 0, "closes_at": -1, "countdown": false, "left": -1, "closed": false, "wallet": 0,
		"clock": 0, "row_coins": 0}
	if run == null:
		return out
	out["phase"] = run.phase
	out["wallet"] = run.wallet.balance if run.wallet != null else 0
	out["clock"] = run.travel.clock.total if run.travel != null and run.travel.clock != null else 0
	var node := run.current_node()
	if node == null:
		return out
	out["node"] = node.id
	out["type"] = String(NodeEvents.effective_type(node))
	out["fee"] = run.events.extract_fee(node) if run.events != null else PaidExtracts.fee_of(node)
	out["closes_at"] = PaidExtracts.closes_at(node)
	var cd := CountdownModule.of(run)
	out["countdown"] = cd != null and cd.has_countdown()
	out["left"] = cd.left() if cd != null else -1
	out["closed"] = cd != null and cd.extract_closed(node)
	var row := Mod06Actions.row(run, node.id)
	for cmd in row.get("commands", []):
		if String((cmd as Dictionary).get("cmd", "")) == "extract":
			out["row_coins"] = int((cmd as Dictionary).get("coins", 0))
	return out


static func why_of(f: Dictionary, over: bool) -> String:
	if over:
		return X_OVER
	if int(f["phase"]) != RunState.Phase.ON_MAP:
		return X_NOT_ON_MAP
	if String(f["type"]) != "extract":
		return X_NOT_EXTRACT
	if bool(f["closed"]):
		return X_CLOSED
	if int(f["fee"]) > 0 and int(f["wallet"]) < int(f["fee"]):
		return X_SHORT
	return X_OK


## 预览：{why, save, node, fee, closes_at, left, wallet, after, stamp}。不扣款、不动会话
func look() -> Dictionary:
	if run == null:
		return {"why": X_BAD, "save": save, "stamp": ""}
	var f := facts()
	var out := f.duplicate()
	out["save"] = save
	out["why"] = why_of(f, run.is_over())
	out["after"] = int(f["wallet"]) - int(f["fee"]) if out["why"] == X_OK else int(f["wallet"])
	out["stamp"] = JSON.stringify([save, f["node"], f["phase"], f["fee"], f["closes_at"], f["countdown"], f["left"], f["closed"], f["wallet"]]).sha256_text()
	return out


## 撤离：{ok, why, receipt}。成功只经原 try_extract 一次
func go(ticket: Dictionary, req: String) -> Dictionary:
	if run == null or req == "" or String(ticket.get("stamp", "")) == "":
		return {"ok": false, "why": X_BAD, "receipt": {}}
	if _busy:
		return {"ok": false, "why": X_BUSY, "receipt": {}}
	var reqs: Dictionary = book["reqs"]
	if reqs.has(req):
		var old: Dictionary = reqs[req]
		if String(old["save"]) == save and String(old["stamp"]) == String(ticket["stamp"]):
			return {"ok": true, "why": X_REPLAY, "receipt": old.duplicate(true)}
		return {"ok": false, "why": X_REQ_CLASH, "receipt": {}}
	if String(ticket.get("save", "")) != save:
		return {"ok": false, "why": X_SAVE, "receipt": {}}
	var now := look()
	if String(now["why"]) != X_OK:
		return {"ok": false, "why": String(now["why"]), "receipt": {}}
	if int(now["node"]) != int(ticket.get("node", -1)):
		return {"ok": false, "why": X_MOVED, "receipt": {}}
	if String(now["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": X_STALE, "receipt": {}}
	var spent: Array = []
	var ends: Array = []
	var on_coin := func(_bal: int, delta: int, reason: StringName) -> void: spent.append([delta, String(reason)])
	var on_phase := func(p: int, reason: StringName) -> void: ends.append([p, String(reason)])
	run.wallet.changed.connect(on_coin)
	run.phase_changed.connect(on_phase)
	_busy = true
	var ok := run.try_extract()
	_busy = false
	run.wallet.changed.disconnect(on_coin)
	run.phase_changed.disconnect(on_phase)
	if not ok:
		return {"ok": false, "why": X_REFUSED, "receipt": {"spent": spent, "ends": ends}}
	var receipt := {"req": req, "save": save, "stamp": String(now["stamp"]), "node": int(now["node"]), "fee": int(now["fee"]),
		"before": int(now["wallet"]), "after": run.wallet.balance, "spent": spent, "ends": ends, "reason": String(run.end_reason)}
	var b := book.duplicate(true)
	(b["reqs"] as Dictionary)[req] = receipt
	book = b
	return {"ok": true, "why": X_OK, "receipt": receipt}
