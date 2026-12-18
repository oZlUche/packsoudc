## MOD-89：战中升级机会延后到背包领取。选物、整理、强制应战、开战、求饶时机会只记进待领队（按存档、趟、来源、机会号去重），
## 不开升级、不供选、不弹窗、不碰账本；回到背包且账本不在遭遇的锁定段时，按到达顺序逐笔交 [Mod31Ledger]：
## 先 [method open_up]（这时才按当下资格与 MOD-31 开关出供选；同号重开 = 原记录，已揭晓不重抽），再 [method pick] 或 [method skip]；
## 确认或跳过成功一次才出队。提交写入失败：账本与队都不变，同一请求可重发。纯状态：每次给新的，旧的不动。
class_name Mod89Inbox
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")

## 机会到达的阶段
const P_PICK := "pick"
const P_TIDY := "tidy"
const P_FORCED := "forced"
const P_BATTLE := "battle"
const P_BEG := "beg"
const P_BAG := "bag"
const PHASES := [P_PICK, P_TIDY, P_FORCED, P_BATTLE, P_BEG, P_BAG]

const R_QUEUED := "queued"
const R_OFFERED := "offered"
const R_DONE := "done"

const X_OK := ""
const X_DUP := "dup"
const X_BAD := "bad"
const X_LOCKED := "locked"
const X_EMPTY := "empty"
const X_ORDER := "order"          # 不是队首：按到达顺序领
const X_NOT_OFFERED := "not_offered"
const X_DONE := "done"
const X_WRITE := L.X_WRITE


static func fresh() -> Dictionary:
	return {"v": 1, "seq": 0, "rows": []}


static func id_of(ev: Dictionary) -> String:
	return "%s|%s|%s|%s" % [String(ev.get("save", "")), String(ev.get("trip", "")), String(ev.get("source", "")), String(ev.get("opp", ""))]


## 交给账本的升级号
static func up_id(row: Dictionary) -> String:
	return "inbox:" + String(row["id"])


static func _r(ib: Dictionary, ok: bool, why: String, row: Dictionary = {}) -> Dictionary:
	return {"ok": ok, "why": why, "inbox": ib, "row": row.duplicate(true)}


static func find(ib: Dictionary, id: String) -> Dictionary:
	for r in ib["rows"]:
		if String(r["id"]) == id:
			return r
	return {}


## 机会到达（任何阶段都只记，不碰账本）：{ok, why, inbox, row}；同一机会再到 = dup，队不变
static func arrive(ib0: Dictionary, cfg: Mod89Config, ev: Dictionary) -> Dictionary:
	if not cfg.on():
		return _r(ib0, false, cfg.why())
	for k in ["save", "trip", "source", "opp"]:
		if String(ev.get(k, "")) == "":
			return _r(ib0, false, X_BAD)
	if not PHASES.has(String(ev.get("phase", ""))):
		return _r(ib0, false, X_BAD)
	var id := id_of(ev)
	var have := find(ib0, id)
	if not have.is_empty():
		return _r(ib0, false, X_DUP, have)
	var ib := ib0.duplicate(true)
	ib["seq"] = int(ib["seq"]) + 1
	var row := {"id": id, "save": String(ev["save"]), "trip": String(ev["trip"]), "source": String(ev["source"]),
		"opp": String(ev["opp"]), "seq": int(ib["seq"]), "phase": String(ev["phase"]), "state": R_QUEUED, "end": "", "req": ""}
	(ib["rows"] as Array).append(row)
	return _r(ib, true, X_OK, row)


## 现在能不能领（"" = 能）：只在背包里，且账本不在选物、整理、强制应战、开战、求饶段
static func lock_why(s: Dictionary, phase: String) -> String:
	if phase != P_BAG:
		return X_LOCKED
	var st := L.stage(s)
	if st in [L.ST_PICK, L.ST_TIDY, L.ST_FORCED, L.ST_RANSOM]:
		return X_LOCKED
	if st == L.ST_DONE and String(L.enc(s)["outcome"]) == L.O_BATTLE:
		return X_LOCKED
	return X_OK


## 队首（还没出队的最早一笔；没有 = {}）
static func head(ib: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for r in ib["rows"]:
		if String(r["state"]) != R_DONE and (best.is_empty() or int(r["seq"]) < int(best["seq"])):
			best = r
	return best


static func waiting(ib: Dictionary) -> int:
	return (ib["rows"] as Array).filter(func(r: Dictionary) -> bool: return String(r["state"]) != R_DONE).size()


static func _out(s: Dictionary, ib: Dictionary, step: Dictionary, why: String = "") -> Dictionary:
	return {"ok": bool(step.get("ok", false)) and why == "", "why": why if why != "" else String(step.get("why", "")),
		"state": step.get("state", s), "inbox": ib, "res": step.get("res", {})}


static func _refuse(s: Dictionary, ib: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "inbox": ib, "res": {}}


static func _gate(s: Dictionary, ib: Dictionary, cfg: Mod89Config, phase: String) -> String:
	if not cfg.on():
		return cfg.why()
	var w := lock_why(s, phase)
	if w != X_OK:
		return w
	if head(ib).is_empty():
		return X_EMPTY
	return X_OK


## 领队首：交 Mod31Ledger.open_up（当下 ctx 与开关）。{ok, why, state, inbox, res}
static func open_up(s0: Dictionary, cfg31: Mod31Config, ib0: Dictionary, cfg: Mod89Config, phase: String, ctx: Dictionary = {}) -> Dictionary:
	var w := _gate(s0, ib0, cfg, phase)
	if w != X_OK:
		return _refuse(s0, ib0, w)
	var h := head(ib0)
	var step := Mod31Ledger.open_up(s0, cfg31, up_id(h), ctx)
	if not bool(step["ok"]):
		return _out(s0, ib0, step)
	var ib := ib0.duplicate(true)
	find(ib, String(h["id"]))["state"] = R_OFFERED
	var out := _out(s0, ib, step)
	out["row"] = find(ib, String(h["id"])).duplicate()
	return out


## 选定前的共同检查：同一请求已成功 = 交 MOD-31 回原结果（队不变）；否则必须是已供选的队首
static func _target(s0: Dictionary, ib0: Dictionary, cfg: Mod89Config, phase: String, id: String, req: String) -> Dictionary:
	var row := find(ib0, id)
	if row.is_empty():
		return {"why": X_NOT_OFFERED}
	if String(row["state"]) == R_DONE:
		return {"why": X_DONE, "replay": req != "" and String(row["req"]) == req, "row": row}
	var w := _gate(s0, ib0, cfg, phase)
	if w != X_OK:
		return {"why": w}
	if String(head(ib0)["id"]) != id:
		return {"why": X_ORDER}
	if String(row["state"]) != R_OFFERED:
		return {"why": X_NOT_OFFERED}
	return {"why": X_OK, "row": row}


static func _settle(s0: Dictionary, ib0: Dictionary, id: String, step: Dictionary, write_ok: bool, end: String, req: String) -> Dictionary:
	var done := L.attempt(s0, step, write_ok)
	if not bool(done["ok"]):
		return _out(s0, ib0, done)
	var ib := ib0.duplicate(true)
	var r := find(ib, id)
	r["state"] = R_DONE
	r["end"] = end
	r["req"] = req
	var out := _out(s0, ib, done)
	out["row"] = r.duplicate()
	return out


## 确认一张牌（[param write_ok] = 这一步写入是否成功；失败 = 账本与队都不变，同请求可重发）
static func pick(s0: Dictionary, cfg31: Mod31Config, ib0: Dictionary, cfg: Mod89Config, phase: String, id: String, card: String,
		req: String, ctx: Dictionary = {}, write_ok: bool = true) -> Dictionary:
	var tg := _target(s0, ib0, cfg, phase, id, req)
	if String(tg["why"]) == X_DONE and bool(tg["replay"]):
		return _out(s0, ib0, Mod31Ledger.pick(s0, cfg31, up_id(tg["row"]), card, req, ctx))
	if String(tg["why"]) != X_OK:
		return _refuse(s0, ib0, String(tg["why"]))
	var step := Mod31Ledger.pick(s0, cfg31, up_id(tg["row"]), card, req, ctx)
	if not bool(step["ok"]):
		return _out(s0, ib0, step)
	return _settle(s0, ib0, id, step, write_ok, "picked", req)


## 跳过（同上；跳过的牌留给以后的升级）
static func skip(s0: Dictionary, ib0: Dictionary, cfg: Mod89Config, phase: String, id: String, write_ok: bool = true) -> Dictionary:
	var tg := _target(s0, ib0, cfg, phase, id, "")
	if String(tg["why"]) != X_OK:
		return _refuse(s0, ib0, String(tg["why"]))
	var step := Mod31Ledger.skip(s0, up_id(tg["row"]))
	if not bool(step["ok"]):
		return _out(s0, ib0, step)
	return _settle(s0, ib0, id, step, write_ok, "skipped", "")
