## MOD-106：升级来源到背包的安全移交。来源（升级、战斗奖励等）不直接开升级，只把机会记在自己的未签收表里
## （按存档、趟、来源、机会号去重）；[method deliver] 按到达顺序移交：
## - 待领接口开（[Mod89Config]）：交 [method Mod89Inbox.arrive]（任何阶段都只记），之后在背包按 MOD-89 领取；
## - 接口关：只在背包且账本不在锁定段时（[method Mod89Inbox.lock_why]），把最早一笔交原流程 [method Mod31Ledger.open_up]；
##   战斗或账本锁在时一笔不交、不供选；待领队里的旧机会原样留着，重开后按到达顺序先领。
## 移交与签收分开记：移交成功才签收，签收失败下次只补签、不再移交；直交原流程的那笔确认或跳过各只结清一次。
## 纯状态：每次给新的，旧的不动。
class_name Mod106Delivery
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const I := preload("res://core/run/mod_89/mod89_inbox.gd")

const S_OPEN := "open"         # 来源记下了，还没移交
const S_HANDED := "handed"     # 已移交，来源还没签收
const S_SIGNED := "signed"     # 来源已签收

const VIA_INBOX := "inbox"
const VIA_DIRECT := "direct"

const X_OK := ""
const X_BAD := "bad"
const X_DUP := "dup"
const X_LOCKED := I.X_LOCKED
const X_BUSY := "busy"         # 接口关：上一笔直交的还没结清
const X_NONE := "none"
const X_DONE := "done"
const X_NOT_DIRECT := "not_direct"
const X_WRITE := L.X_WRITE


static func fresh() -> Dictionary:
	return {"v": 1, "seq": 0, "rows": []}


static func up_id(row: Dictionary) -> String:
	return "src:" + String(row["id"])


static func find(src: Dictionary, id: String) -> Dictionary:
	for r in src["rows"]:
		if String(r["id"]) == id:
			return r
	return {}


static func unsigned(src: Dictionary) -> int:
	return (src["rows"] as Array).filter(func(r: Dictionary) -> bool: return String(r["state"]) != S_SIGNED).size()


## 来源记一笔机会（arrive 与原升级入口都走这里）：{ok, why, src, row}；同一机会再到 = dup
static func offer(src0: Dictionary, ev: Dictionary) -> Dictionary:
	for k in ["save", "trip", "source", "opp"]:
		if String(ev.get(k, "")) == "":
			return {"ok": false, "why": X_BAD, "src": src0, "row": {}}
	if not I.PHASES.has(String(ev.get("phase", ""))):
		return {"ok": false, "why": X_BAD, "src": src0, "row": {}}
	var id := I.id_of(ev)
	var have := find(src0, id)
	if not have.is_empty():
		return {"ok": false, "why": X_DUP, "src": src0, "row": have.duplicate()}
	var src := src0.duplicate(true)
	src["seq"] = int(src["seq"]) + 1
	var row := {"id": id, "save": String(ev["save"]), "trip": String(ev["trip"]), "source": String(ev["source"]), "opp": String(ev["opp"]),
		"phase": String(ev["phase"]), "seq": int(src["seq"]), "state": S_OPEN, "via": "", "end": "", "req": ""}
	(src["rows"] as Array).append(row)
	return {"ok": true, "why": X_OK, "src": src, "row": row.duplicate()}


static func _by_seq(src: Dictionary) -> Array:
	var rows: Array = (src["rows"] as Array).duplicate()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seq"]) < int(b["seq"]))
	return rows


static func _direct_open(src: Dictionary) -> bool:
	for r in src["rows"]:
		if String(r["via"]) == VIA_DIRECT and String(r["end"]) == "":
			return true
	return false


## 按到达顺序移交并签收。[param phase]：当前所在阶段；[param sign_off]：Callable(row) -> bool，来源签收（失败 = 留在已移交）。
## {ok, why, state, src, inbox, handed, signed}
static func deliver(s0: Dictionary, cfg31: Mod31Config, src0: Dictionary, ib0: Dictionary, cfg: Mod89Config, phase: String,
		ctx: Dictionary = {}, sign_off: Callable = Callable()) -> Dictionary:
	var src := src0.duplicate(true)
	var ib := ib0
	var s := s0
	var handed: Array = []
	var signed: Array = []
	var why := X_OK
	for r0 in _by_seq(src):
		var row := find(src, String(r0["id"]))
		if String(row["state"]) == S_OPEN and why == X_OK:
			if cfg.on():
				var a := I.arrive(ib, cfg, {"save": row["save"], "trip": row["trip"], "source": row["source"], "opp": row["opp"], "phase": row["phase"]})
				if not bool(a["ok"]) and String(a["why"]) != I.X_DUP:
					why = String(a["why"])
					continue
				ib = a["inbox"]
				row["via"] = VIA_INBOX
			else:
				var w := I.lock_why(s, phase)
				if w != I.X_OK:
					why = w
					continue
				if _direct_open(src):
					why = X_BUSY
					continue
				var o := Mod31Ledger.open_up(s, cfg31, up_id(row), ctx)
				if not bool(o["ok"]):
					why = String(o["why"])
					continue
				s = o["state"]
				row["via"] = VIA_DIRECT
			row["state"] = S_HANDED
			handed.append(String(row["id"]))
		if String(row["state"]) == S_HANDED:
			if not sign_off.is_valid() or bool(sign_off.call(row.duplicate())):
				row["state"] = S_SIGNED
				signed.append(String(row["id"]))
	return {"ok": why == X_OK, "why": why, "state": s, "src": src, "inbox": ib, "handed": handed, "signed": signed}


static func _direct(src: Dictionary, id: String, req: String) -> Dictionary:
	var row := find(src, id)
	if row.is_empty() or String(row["via"]) != VIA_DIRECT:
		return {"why": X_NOT_DIRECT}
	if String(row["end"]) != "":
		return {"why": X_DONE, "replay": req != "" and String(row["req"]) == req, "row": row}
	return {"why": X_OK, "row": row}


static func _finish(s0: Dictionary, src0: Dictionary, id: String, step: Dictionary, write_ok: bool, end: String, req: String) -> Dictionary:
	var done := L.attempt(s0, step, write_ok)
	if not bool(done["ok"]):
		return {"ok": false, "why": String(done["why"]), "state": s0, "src": src0, "res": done.get("res", {})}
	var src := src0.duplicate(true)
	var r := find(src, id)
	r["end"] = end
	r["req"] = req
	return {"ok": true, "why": X_OK, "state": done["state"], "src": src, "res": done.get("res", {})}


## 直交原流程的那笔：确认（同请求再发 = 原结果；写入失败 = 都不变，可重发）
static func pick_direct(s0: Dictionary, cfg31: Mod31Config, src0: Dictionary, id: String, card: String, req: String,
		ctx: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	var tg := _direct(src0, id, req)
	if String(tg["why"]) == X_DONE and bool(tg["replay"]):
		var again := Mod31Ledger.pick(s0, cfg31, up_id(tg["row"]), card, req, ctx)
		return {"ok": bool(again["ok"]), "why": String(again["why"]), "state": again["state"], "src": src0, "res": again.get("res", {})}
	if String(tg["why"]) != X_OK:
		return {"ok": false, "why": String(tg["why"]), "state": s0, "src": src0, "res": {}}
	var step := Mod31Ledger.pick(s0, cfg31, up_id(tg["row"]), card, req, ctx)
	if not bool(step["ok"]):
		return {"ok": false, "why": String(step["why"]), "state": s0, "src": src0, "res": step.get("res", {})}
	return _finish(s0, src0, id, step, write_ok, "picked", req)


static func skip_direct(s0: Dictionary, src0: Dictionary, id: String, write_ok: bool = true) -> Dictionary:
	var tg := _direct(src0, id, "")
	if String(tg["why"]) != X_OK:
		return {"ok": false, "why": String(tg["why"]), "state": s0, "src": src0, "res": {}}
	var step := Mod31Ledger.skip(s0, up_id(tg["row"]))
	if not bool(step["ok"]):
		return {"ok": false, "why": String(step["why"]), "state": s0, "src": src0, "res": step.get("res", {})}
	return _finish(s0, src0, id, step, write_ok, "skipped", "")
