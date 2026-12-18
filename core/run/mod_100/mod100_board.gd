## MOD-100：委托告示栏按趟推进与旧单领取。用同一趟结算记录包住 MOD-05 的 board_refresh（扣时限、撤下、补位、保底）
## 与 sync_commissions（自动接取、首次贴满）：每趟各只跑一次，同趟重放回原记录、不再扣时限、不再补位。
## 关着（camp.commissions）或委托簿不可见：这一趟记成跳过（不倒计时、不补信），重开后不追扣这些趟。
## 领取旧单与自动接单分开：领取只调原 Commissions.claim（不顺带自动接取与补信），按请求号只兑一次；
## 关着时手上的旧凭据（在做或办成等领）照样能领。查看告示栏只读，不推进。
class_name Mod100Board
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")

const X_OK := ""
const X_DONE := "done"          # 这一趟已跑过（回原记录）
const X_HIDDEN := "hidden"      # 委托簿不可见
const X_BAD := "bad"
const X_REPLAY := "replay"      # 同一领取请求：回原结果


static func fresh_book() -> Dictionary:
	return {"v": 1, "board": {}, "sync": {}, "claims": {}}


## 默认趟号：局外已结算的局数
static func trip_of(flow: GameFlow) -> String:
	return "r%d" % flow.meta.runs


static func _skip(flow: GameFlow, host: Mod05CampHost, action: String) -> String:
	var r := host.ask(action)
	if not bool(r["ok"]):
		return String(r["why"])
	if not flow.commissions_visible():
		return X_HIDDEN
	return X_OK


## 一趟结算后的告示栏：{ok, why, book, res}；res = {expired, posted} 或 {skip}
static func refresh(flow: GameFlow, snap: Dictionary, book0: Dictionary, trip: String) -> Dictionary:
	if trip == "":
		return {"ok": false, "why": X_BAD, "book": book0, "res": {}}
	if (book0["board"] as Dictionary).has(trip):
		return {"ok": false, "why": X_DONE, "book": book0, "res": (book0["board"][trip] as Dictionary).duplicate(true)}
	var host := H.new(flow, snap)
	var w := _skip(flow, host, "commission.board")
	var res: Dictionary = {"skip": w} if w != X_OK else NoticeBoard.refresh(flow.meta)
	var book := book0.duplicate(true)
	(book["board"] as Dictionary)[trip] = res.duplicate(true)
	return {"ok": true, "why": w, "book": book, "res": res}


## 一趟的自动接取与首次贴满：{ok, why, book, res}；res = {took: [...]} 或 {skip}
static func sync(flow: GameFlow, snap: Dictionary, book0: Dictionary, trip: String) -> Dictionary:
	if trip == "":
		return {"ok": false, "why": X_BAD, "book": book0, "res": {}}
	if (book0["sync"] as Dictionary).has(trip):
		return {"ok": false, "why": X_DONE, "book": book0, "res": (book0["sync"][trip] as Dictionary).duplicate(true)}
	var host := H.new(flow, snap)
	var w := _skip(flow, host, "commission.sync")
	var res := {"skip": w}
	if w == X_OK:
		var got := flow.sync_commissions()
		res = {"took": Array(got).map(func(x: StringName) -> String: return String(x))}
	var book := book0.duplicate(true)
	(book["sync"] as Dictionary)[trip] = res.duplicate(true)
	return {"ok": true, "why": w, "book": book, "res": res}


## 领取旧单（请求号 [param req] 只兑一次）：{ok, why, book, res}
static func claim(flow: GameFlow, snap: Dictionary, book0: Dictionary, id: StringName, req: String) -> Dictionary:
	if req == "":
		return {"ok": false, "why": X_BAD, "book": book0, "res": {}}
	if (book0["claims"] as Dictionary).has(req):
		return {"ok": true, "why": X_REPLAY, "book": book0, "res": (book0["claims"][req] as Dictionary).duplicate(true)}
	var host := H.new(flow, snap)
	var r := host.ask("commission.claim", {"taken": flow.meta.commissions.in_hand().has(id)})
	if not bool(r["ok"]):
		return {"ok": false, "why": H.refused(r), "book": book0, "res": {}}
	var d := Commissions.def(id)
	if d == null or not flow.commissions_visible():
		return {"ok": false, "why": X_HIDDEN if d != null else X_BAD, "book": book0, "res": {}}
	var got := Commissions.claim(flow.meta, d, flow.items)
	if not bool(got["ok"]):
		return {"ok": false, "why": "not_ready", "book": book0, "res": got}
	flow.save_meta()
	var book := book0.duplicate(true)
	var res := {"id": String(id), "got": JSON.parse_string(JSON.stringify(got.get("got", {})))}
	(book["claims"] as Dictionary)[req] = res
	return {"ok": true, "why": X_OK, "book": book, "res": res}


## 查看告示栏（只读）：钉位上的纸条与剩余趟数
static func view(flow: GameFlow) -> Array:
	var out: Array = []
	var cb := flow.meta.commissions
	for i in cb.pins.size():
		var nid := String(cb.pins[i])
		out.append({"pin": i, "id": nid, "left": int((cb.notes.get(nid, {}) as Dictionary).get("left", 0)) if nid != "" else 0,
			"state": cb.state_of(StringName(nid)) if nid != "" else ""})
	return out
