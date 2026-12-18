## MOD-75：鉴定的 08S1 指定类别加权与 08S2 双候选各自一个开关，经 MOD-22 的原鉴定入口（appraise_look / appraise /
## appraise_take）调原规则，不复制抽取。
##
## - [method quote]（只读）：MOD-22（待选 → 鉴定总键）→ 本层两键 → 原 look；报价分开给原权重（plain）、有效权重（rows：08S1
##   开着才乘 2 后归一）、本次会揭晓几项、所用种子（原规则 seed_of：趟、件、槽、第 1 轮）与报价戳；
## - 关加权 / 关双选：明确请求它的报价与提交拒绝（[constant WHY_PREFER_OFF] / [constant WHY_PAIR_OFF]），给去掉这一项后的可用选项，
##   不静默改成别的抽法；拒单不进原演练，不占本趟次数；
## - [method reveal]：按报价提交，先再查开关，再核报价戳（动作数、章、件、槽、两项请求、两键终值），都对上才交 MOD-22 / 原服务；
##   回执记原权重、有效权重与实际抽取（原序）；同一请求号成交后只结一次；
## - [method take]：已揭晓的结果按原序保留（-1）或采用一次，不看开关；同号只结一次。
class_name Mod75Draw
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const G22 := preload("res://core/run/mod_22/mod22_appraiser_gate.gd")
const K22 := preload("res://core/run/mod_22/mod22_appraiser_keys.gd")
const K := preload("res://core/run/mod_75/mod75_keys.gd")

const WHY_PREFER_OFF := "mod75:prefer_off"
const WHY_PAIR_OFF := "mod75:pair_off"
const WHY_STALE := "mod75:stale"
const WHY_NO_REQ := "mod75:no_req"


static func cfg(m22: Variant = {}, m75: Variant = {}, dev: Variant = {}) -> Dictionary:
	return {"m22": K22.resolve(m22, dev), "m75": K.resolve(m75, dev)}


static func new_state() -> Dictionary:
	return {"done": {}}


static func _ask(opts: Dictionary) -> Dictionary:
	return {"s1": String(opts.get("s1", "")), "s2": bool(opts.get("s2", false))}


static func stamp(p: P07AppraiserCheckPractice, c: Dictionary, uid: int, slot: int, opts: Dictionary) -> String:
	var a := _ask(opts)
	return "%d@%d@%d@%d@%s@%s@%s%s" % [p.acts.size(), p.chapter(), uid, slot, a["s1"], str(a["s2"]),
		"1" if K.on(c["m75"], K.PREFER_KEY) else "0", "1" if K.on(c["m75"], K.PAIR_KEY) else "0"]


## 本层两键挡下的原因与可用选项（"" = 交原服务）
static func _gate(p: P07AppraiserCheckPractice, c: Dictionary, uid: int, slot: int, opts: Dictionary) -> Dictionary:
	var a := _ask(opts)
	var why := ""
	var rest := a.duplicate()
	if String(a["s1"]) != "" and p.holds(R.S1) and not K.on(c["m75"], K.PREFER_KEY):
		why = WHY_PREFER_OFF
		rest["s1"] = ""
	if bool(a["s2"]) and p.holds(R.S2) and not K.on(c["m75"], K.PAIR_KEY):
		why = WHY_PAIR_OFF if why == "" else why
		rest["s2"] = false
	if why == "":
		return {"why": "", "offer": []}
	var offer: Array = []
	if A.why(p.record, p.pieces, p.held(), uid, slot, rest) == R.X_OK:
		offer.append(rest)
	return {"why": why, "offer": offer}


## 报价（只读）：{why, plain, rows, n, seed, stamp, offer, uid, slot, opts}
static func quote(p: P07AppraiserCheckPractice, c: Dictionary, uid: int, slot: int, opts: Dictionary = {}) -> Dictionary:
	var lk := G22.appraise_look(p, c["m22"], uid, slot, opts).duplicate(true)
	var out := {"why": String(lk["why"]), "plain": lk["plain"], "rows": lk["rows"], "n": int(lk["n"]),
		"seed": A.seed_of(p.trip_seed(), uid, slot, 1), "stamp": "", "offer": [], "uid": uid, "slot": slot, "opts": _ask(opts)}
	if A.state(p.record) == A.ST_SHOWN or String(lk["why"]) == G22.WHY_APPRAISE_OFF:
		return out
	var g := _gate(p, c, uid, slot, opts)
	if String(g["why"]) != "":
		out["why"] = g["why"]
		out["rows"] = lk["plain"]
		out["n"] = 0
		out["offer"] = g["offer"]
		return out
	if String(out["why"]) == R.X_OK:
		out["stamp"] = stamp(p, c, uid, slot, opts)
	return out


static func _once(st: Dictionary, req: String, f: Callable) -> Dictionary:
	if req == "":
		return {"why": WHY_NO_REQ, "req": req, "replay": false}
	var done: Dictionary = st["done"]
	if done.has(req):
		var first: Dictionary = (done[req] as Dictionary).duplicate(true)
		first["replay"] = true
		return first
	var out: Dictionary = f.call()
	out["req"] = req
	out["replay"] = false
	if String(out.get("why", "")) == R.X_OK:
		done[req] = out.duplicate(true)
	return out


## 按报价揭晓：{why, plain, effective, drawn（原序）, seed, uid, slot, opts}
static func reveal(p: P07AppraiserCheckPractice, c: Dictionary, st: Dictionary, req: String, q: Dictionary) -> Dictionary:
	return _once(st, req, func() -> Dictionary:
		var uid := int(q.get("uid", 0))
		var slot := int(q.get("slot", -1))
		var opts: Dictionary = q.get("opts", {})
		var now := quote(p, c, uid, slot, opts)
		if String(now["why"]) != R.X_OK:
			return {"why": String(now["why"]), "offer": now["offer"]}
		if String(q.get("stamp", "")) != String(now["stamp"]):
			return {"why": WHY_STALE, "offer": []}
		var why := G22.appraise(p, c["m22"], uid, slot, opts)
		if why != R.X_OK:
			return {"why": why, "offer": []}
		return {"why": why, "plain": now["plain"], "effective": now["rows"], "drawn": A.shown(p.record).duplicate(true),
			"seed": int(now["seed"]), "uid": uid, "slot": slot, "opts": opts.duplicate()})


## 已揭晓结果：保留（-1）或采用第 k 项（原序），不看开关；同号只结一次
static func take(p: P07AppraiserCheckPractice, c: Dictionary, st: Dictionary, req: String, k: int) -> Dictionary:
	return _once(st, req, func() -> Dictionary:
		var shown := A.shown(p.record).duplicate(true)
		var why := G22.appraise_take(p, c["m22"], k)
		return {"why": why, "k": k, "shown": shown, "took": (p.record["appraise"] as Dictionary).get("took", {}).duplicate(true) if why == R.X_OK else {}})


## 可比样子：MOD-22 facts + 鉴定状态与已用
static func facts(p: P07AppraiserCheckPractice) -> Dictionary:
	var f := G22.facts(p)
	f["state"] = A.state(p.record)
	f["used"] = A.used(p.record)
	return f
