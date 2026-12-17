## MOD-66：恢复页（溜走或脱身后留在战点）与新遭遇的选单。原地再挑战走原 [method P07ActionChoicePractice.rechallenge]，
## 移动走原 walk，新遭遇的行动经 MOD-30 [code]Mod30Choice[/code]（按路径取）过滤与提交；MOD-30 不在时照原选单。
## 页面显示与执行同查：[method page] 列的可否、原因与 [method go] 的拒绝原因出自同一函数。
## 一次确认只走一步：请求号已答 = 回首次回执（不再走、不再开一场）；页面戳（敌人实例 @ 遭遇号 @ 页版本）变了 = stale。
## 拒绝时不改选别的、不扣、不掷、不写。开关变化不撤回已付溜走，不改敌人手序、随身物品与剩余次数；不写 MOD-47 账本。
class_name Mod66Revisit
extends RefCounted

const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")

const X_OK := ""
const X_STALE := "stale"
const X_NO_REQ := "no_request"
const X_BAD := "bad"
const X_NO_STAGE := "no_stage"     # 不在恢复页（还没离开这一场，或已不在战点）
const X_TIME := "time"

const DO_AGAIN := "again"
const DO_WALK := "walk"
const DO_ACT := "act"

const BLOCKED := [
	{"at": "P07ActionChoicePractice.rechallenge has no switch (core/run/faith/p07_action_choice_practice.gd)",
		"need": "the recovery page asks Mod66Revisit.again_why before showing / sending Challenge again; walk and fight untouched"},
]


static func fresh_rec() -> Dictionary:
	return {"done": {}}


## 页面戳：敌人实例 @ 遭遇号 @ 页版本
static func stamp(p: P07ActionChoicePractice) -> String:
	return "%d@%d@%d" % [int(p.st["enemy"]["inst"]), int(p.st["enc"]["no"]), p.ver()]


## 原地再挑战现在能否选（"" = 能）
static func again_why(p: P07ActionChoicePractice, cfg: Mod66Config) -> String:
	var w := cfg.why_off(Mod66Keys.AGAIN)
	if w != "":
		return w
	if not bool(p.st["stay"]) or String(p.st["pos"]) != "E":
		return X_NO_STAGE
	return X_OK


## 走一步能否走（与原 walk 的前置条件相同，只读）
static func move_why(p: P07ActionChoicePractice, to: String) -> String:
	var here := String(p.st["pos"])
	if not to in P.PLACES or to == here:
		return X_BAD
	if here == "E" and not bool(p.st["stay"]):
		return X_NO_STAGE
	if here != "E" and to != "E":
		return X_BAD
	if int(p.st["countdown"]) <= 0:
		return X_TIME
	return X_OK


static func _snap(p: P07ActionChoicePractice) -> Dictionary:
	var s := p.snapshot()
	s["enemy_id"] = int(p.st["enemy"]["inst"])
	s["enc_no"] = int(p.st["enc"]["no"])
	return s


## 行动能否选（"" = 能）：MOD-30 在 = 它的 why（关闭原因优先），不在 = 原选单
static func act_why(p: P07ActionChoicePractice, cfg: Mod66Config, act: String) -> String:
	var C: Variant = Mod66Keys.m30_choice()
	if C != null and cfg.has30():
		return String(C.why(_snap(p), cfg.c30, act))
	var r := R.action(_snap(p), act)
	return P.X_NOT_HERE if r.is_empty() else String(r["why"])


## 选单的行（MOD-30 过滤后）与因开关没列的 {id: 原因}
static func menu(p: P07ActionChoicePractice, cfg: Mod66Config) -> Dictionary:
	var C: Variant = Mod66Keys.m30_choice()
	if C != null and cfg.has30():
		var v: Dictionary = C.view(_snap(p), cfg.c30)
		return {"rows": v["rows"], "off": v["off"], "filter": "mod30"}
	return {"rows": R.view(_snap(p))["rows"], "off": {}, "filter": Mod66Keys.WHY_ABSENT}


## 恢复页（只读）
static func page(p: P07ActionChoicePractice, cfg: Mod66Config) -> Dictionary:
	var moves: Array = []
	for to in P.PLACES:
		if to != String(p.st["pos"]):
			moves.append({"to": to, "why": move_why(p, to)})
	var m := menu(p, cfg)
	var acts: Array = []
	for r in m["rows"]:
		acts.append({"id": String(r["id"]), "why": act_why(p, cfg, String(r["id"])), "cost": int(r["cost"]), "pct": int(r["pct"])})
	return {"stamp": stamp(p), "pos": String(p.st["pos"]), "stay": bool(p.st["stay"]), "stage": p.stage(),
		"left": int(p.st["left"]), "countdown": int(p.st["countdown"]), "steps": int(p.st["steps"]),
		"carried": (p.st["carried"] as Array).duplicate(), "enc": int(p.st["enc"]["no"]), "inst": int(p.st["enemy"]["inst"]),
		"hands": int(p.st["enemy"]["hands"]), "again": again_why(p, cfg), "moves": moves, "acts": acts, "off": m["off"],
		"filter": m["filter"], "pending": cfg.pending()}


static func brief(p: P07ActionChoicePractice) -> Dictionary:
	return {"pos": String(p.st["pos"]), "stay": bool(p.st["stay"]), "left": int(p.st["left"]), "countdown": int(p.st["countdown"]),
		"steps": int(p.st["steps"]), "enc": int(p.st["enc"]["no"]), "inst": int(p.st["enemy"]["inst"]),
		"hands": int(p.st["enemy"]["hands"]), "carried": (p.st["carried"] as Array).duplicate(), "stage": p.stage()}


## 一次确认。[param q]：req 请求号、stamp 页面戳、do（again / walk / act）、to（walk）、act（行动 ID）。
## 返回 {ok, why, do, req, replay, before, after, res}
static func go(p: P07ActionChoicePractice, cfg: Mod66Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var what := String(q.get("do", ""))
	var out := {"ok": false, "why": X_OK, "do": what, "req": req, "replay": false, "before": brief(p), "after": {}, "res": null}
	if req == "":
		out["why"] = X_NO_REQ
		return out
	var done: Dictionary = rec["done"]
	if done.has(req):
		var again: Dictionary = (done[req] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	if String(q.get("stamp", "")) != stamp(p):
		out["why"] = X_STALE
		return out
	var why := X_BAD
	match what:
		DO_AGAIN:
			why = again_why(p, cfg)
			if why == X_OK:
				why = p.rechallenge()
		DO_WALK:
			why = move_why(p, String(q.get("to", "")))
			if why == X_OK:
				why = p.walk(String(q["to"]))
		DO_ACT:
			var act := String(q.get("act", ""))
			why = act_why(p, cfg, act)
			if why == X_OK:
				var res := _submit(p, cfg, act, req)
				out["res"] = res
				why = String(res["why"]) if not bool(res["ok"]) else X_OK
	out["why"] = why
	if why != X_OK:
		return out
	out["ok"] = true
	out["after"] = brief(p)
	done[req] = out.duplicate(true)
	return out


static func _submit(p: P07ActionChoicePractice, cfg: Mod66Config, act: String, req: String) -> Dictionary:
	var C: Variant = Mod66Keys.m30_choice()
	if C != null and cfg.has30():
		var it: Dictionary = C.intent_of(p, cfg.c30, act)
		return C.submit(p, cfg.c30, it, "m66:" + req)
	return p.request(act, "m66:" + req, p.ver())
