## MOD-74：在 MOD-22 的预查入口前分别控制 08P2 双槽与 08S4 区间（只读原规则，不复制）。
##
## 先后：MOD-22（待选限制 → 预查总键）→ 本层两键 → 原规则 check_why（件、槽、章、余次、类别）。
## - 关双槽：明确请求两槽的预查拒绝 [constant WHY_DOUBLE_OFF]，给可用选项（各槽单查；原请求带区间时，区间仍开就留在它那一槽），
##   不静默改成单槽；单槽请求照常（区间仍可用）；
## - 关区间：带 s4 的预查拒绝 [constant WHY_RANGE_OFF]，给可用选项（同槽不带区间的普通查）；双槽普通查照常；
## - 本层拒绝与原规则拒绝都在调原服务前判定（[method look] 只读），拒单不进原演练：不扣次数、不写记录、不关已开的 08S3 窗口、
##   不改搜索风险（p4_cut）与鉴定资格；
## - [method options]：某件现在能怎么查（合法槽、单次上限、两项开关与持牌、各槽可选区间类别、余次、已看过的槽）。
## 请求单沿用 MOD-22（动作数 + 章），[method submit] 先核单、再走本层。
class_name Mod74Check
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const G22 := preload("res://core/run/mod_22/mod22_appraiser_gate.gd")
const K22 := preload("res://core/run/mod_22/mod22_appraiser_keys.gd")
const K := preload("res://core/run/mod_74/mod74_keys.gd")

const WHY_DOUBLE_OFF := "mod74:double_off"
const WHY_RANGE_OFF := "mod74:range_off"


## 两份解析（MOD-22 总键 + 本层两键）合在一起传：{m22, m74}
static func cfg(m22: Variant = {}, m74: Variant = {}, dev: Variant = {}) -> Dictionary:
	return {"m22": K22.resolve(m22, dev), "m74": K.resolve(m74, dev)}


## 某件现在能怎么查（只读）
static func options(p: P07AppraiserCheckPractice, c: Dictionary, uid: int) -> Dictionary:
	var piece := p.piece(uid)
	var held := p.held()
	var dbl := {"held": held.has(R.P2), "on": K.on(c["m74"], K.DOUBLE_KEY), "why": K.why(c["m74"], K.DOUBLE_KEY)}
	var rng := {"held": held.has(R.S4), "on": K.on(c["m74"], K.RANGE_KEY), "why": K.why(c["m74"], K.RANGE_KEY)}
	var slots: Array[int] = [] if piece.is_empty() else R.legal_slots(piece)
	var cats := {}
	if bool(rng["held"]) and bool(rng["on"]):
		for s in slots:
			cats[s] = R.cats_at(String(piece["id"]), piece["rolls"], s)
	var top := 2 if bool(dbl["held"]) and bool(dbl["on"]) else 1
	return {"why": R.piece_why(piece), "slots": slots, "top": top, "double": dbl, "range": rng, "cats": cats,
		"left": p.left(), "seen": R.seen_slots(p.record, uid), "check": K22.on(c["m22"], K22.CHECK_KEY)}


## 本层两键挡下的原因与可用选项；"" = 交原规则
static func _gate(p: P07AppraiserCheckPractice, c: Dictionary, uid: int, slots: Array, s4: Dictionary) -> Dictionary:
	if slots.size() > 1 and p.holds(R.P2) and not K.on(c["m74"], K.DOUBLE_KEY):
		var offer: Array = []
		for s in slots:
			var one := {"slots": [int(s)], "s4": {}}
			if not s4.is_empty() and int(s4.get("slot", -1)) == int(s) and K.on(c["m74"], K.RANGE_KEY):
				one["s4"] = s4.duplicate(true)
			if R.check_why(p.record, p.pieces, p.held(), uid, one["slots"], one["s4"]) == R.X_OK:
				offer.append(one)
		return {"why": WHY_DOUBLE_OFF, "offer": offer}
	if not s4.is_empty() and p.holds(R.S4) and not K.on(c["m74"], K.RANGE_KEY):
		var offer: Array = []
		if R.check_why(p.record, p.pieces, p.held(), uid, slots, {}) == R.X_OK:
			offer.append({"slots": slots.duplicate(), "s4": {}})
		return {"why": WHY_RANGE_OFF, "offer": offer}
	return {"why": "", "offer": []}


## 预览（只读）：MOD-22 的 check_look + 本层闸门；{why, again, cost, rows, s4, p4, offer}
static func look(p: P07AppraiserCheckPractice, c: Dictionary, uid: int, slots: Array, s4: Dictionary = {}) -> Dictionary:
	var lk := G22.check_look(p, c["m22"], uid, slots, s4).duplicate(true)
	lk["offer"] = []
	if String(lk["why"]) == G22.WHY_CHECK_OFF or String(lk["why"]) == A.X_PENDING or A.state(p.record) == A.ST_SHOWN:
		return lk
	var g := _gate(p, c, uid, slots, s4)
	if String(g["why"]) != "":
		return {"why": g["why"], "again": false, "cost": 0, "rows": [], "s4": {}, "p4": {}, "offer": g["offer"]}
	return lk


## 提交：先在只读预览里判定，拒就不进原演练；过了交 MOD-22（再由原服务自己核一次）
static func check(p: P07AppraiserCheckPractice, c: Dictionary, uid: int, slots: Array, s4: Dictionary = {}) -> String:
	var lk := look(p, c, uid, slots, s4)
	if String(lk["why"]) != R.X_OK:
		return String(lk["why"])
	return G22.check(p, c["m22"], uid, slots, s4)


## 请求单（MOD-22 格式，kind = check）
static func request(p: P07AppraiserCheckPractice, uid: int, slots: Array, s4: Dictionary = {}) -> Dictionary:
	return G22.request(p, "check", [uid, slots.duplicate(), s4.duplicate(true)])


static func submit(p: P07AppraiserCheckPractice, c: Dictionary, req: Dictionary) -> String:
	if String(req.get("kind", "")) != "check":
		return G22.WHY_KIND
	if int(req.get("at", -1)) != p.acts.size() or int(req.get("ch", 0)) != p.chapter():
		return G22.WHY_STALE
	var a: Array = req["args"]
	return check(p, c, int(a[0]), a[1], a[2] if a.size() > 2 else {})


## 可比样子：MOD-22 facts + 搜索风险 + 鉴定状态
static func facts(p: P07AppraiserCheckPractice) -> Dictionary:
	var f := G22.facts(p)
	f["p4_cut"] = R.p4_cut(p.record, p.held())
	f["state"] = A.state(p.record)
	return f
