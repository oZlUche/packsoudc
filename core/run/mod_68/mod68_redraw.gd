## MOD-68：鉴定页与确认。普通鉴定、保留 / 采用、结束拒绝走原演练（MOD-22 在时经它的门，鉴定总键关 = 不能新鉴定、
## 不能另看）；08S3 另看一件另由 [constant Mod68Keys.REDRAW] 控制：关着不抽、不占次数、不改状态，拒绝仍开着，
## 结束拒绝照常。已揭晓的结果不看开关，只能在它自己的原件原槽保留或采用一次；另看是新的抽取（不退次、不重抽同件、
## 不静默改到同名另一件）。页面显示与执行同查（[method other_why] 同时给 [method page] 与 [method go]）。
## 一次确认只走一次：请求号已答 = 回首次回执；页面戳（章 @ 动作数）变了 = stale。
class_name Mod68Redraw
extends RefCounted

const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const X_OK := ""
const X_STALE := "stale"
const X_NO_REQ := "no_request"
const X_BAD := "bad"

const DO_APPRAISE := "appraise"
const DO_TAKE := "take"
const DO_OTHER := "other"
const DO_END := "end"

const BLOCKED := [
	{"at": "P07AppraiserCheckPractice.appraise_other has no switch (core/run/faith/p07_appraiser_check_practice.gd)",
		"need": "the appraisal page asks Mod68Redraw.other_why before listing / sending Look at another; keep, take and end untouched"},
]


static func fresh_rec() -> Dictionary:
	return {"done": {}}


## 页面戳：章 @ 动作数
static func stamp(p: P07AppraiserCheckPractice) -> String:
	return "c%d@a%d" % [p.chapter(), p.acts.size()]


## 另看 [param uid] 的 [param slot] 能否选（"" = 能）：先本键，再 MOD-22 鉴定总键，最后原演练
static func other_why(p: P07AppraiserCheckPractice, cfg: Mod68Config, uid: int, slot: int) -> String:
	if A.state(p.record) == A.ST_REFUSED and p.holds(R.S3):
		var w := cfg.why_off(Mod68Keys.REDRAW)
		if w != "":
			return w
		if cfg.have22:
			var K: Variant = Mod68Keys.m22_keys()
			if not bool(K.on(cfg.res22, "appraiser.appraise")):
				return "mod22:appraise_off"
	return A.other_why(p.record, p.pieces, p.held(), uid, slot)


## 新鉴定能否开（"" = 能）
static func appraise_why(p: P07AppraiserCheckPractice, cfg: Mod68Config, uid: int, slot: int, opts: Dictionary = {}) -> String:
	var G: Variant = Mod68Keys.m22_gate()
	if G != null and cfg.have22:
		return String(G.appraise_look(p, cfg.res22, uid, slot, opts)["why"])
	return String(p.appraise_look(uid, slot, opts)["why"])


## 能另看的件：[{uid, key, slots: [槽], why}]（拒绝开着时才列；关着的件列出原因，不能选）
static func others(p: P07AppraiserCheckPractice, cfg: Mod68Config) -> Array:
	var out: Array = []
	if A.state(p.record) != A.ST_REFUSED:
		return out
	var first := int(p.record["appraise"]["first"]["uid"])
	for row in p.appraise_rows():
		if int(row["uid"]) == first:
			continue
		var slots: Array = []
		var why := String(row["why"])
		for s in row["slots"]:
			var w := other_why(p, cfg, int(row["uid"]), int(s))
			if w == X_OK:
				slots.append(int(s))
			elif why == X_OK:
				why = w
		out.append({"uid": int(row["uid"]), "key": String(row["key"]), "slots": slots, "why": X_OK if not slots.is_empty() else why})
	return out


## 鉴定页（只读）
static func page(p: P07AppraiserCheckPractice, cfg: Mod68Config) -> Dictionary:
	var a: Dictionary = p.record.get("appraise", {})
	var cur := A.current(p.record)
	return {"stamp": stamp(p), "state": A.state(p.record), "used": A.used(p.record), "round": int(a.get("round", 0)),
		"current": {"uid": int(cur.get("uid", 0)), "slot": int(cur.get("slot", -1)), "orig": String(cur.get("orig", ""))} if not cur.is_empty() else {},
		"shown": (A.shown(p.record) as Array).map(func(d: Dictionary) -> String: return String(d["id"])),
		"others": others(p, cfg), "can_end": A.state(p.record) == A.ST_REFUSED, "left": p.left(), "pending": cfg.pending(),
		"redraw": cfg.why_off(Mod68Keys.REDRAW), "held_s3": p.holds(R.S3)}


## 可比的事实：{left, state, round, used, first, second, gave_up, took, acts, pieces: {uid: {ids, proc}}}
static func facts(p: P07AppraiserCheckPractice) -> Dictionary:
	var ps := {}
	for piece in p.pieces:
		var ids: Array = []
		for r in piece["rolls"]:
			ids.append(String((r as Dictionary).get("id", "")))
		ps[str(int(piece["uid"]))] = {"key": String(piece["key"]), "ids": ids, "proc": int(piece.get("proc", 0))}
	var a: Dictionary = p.record.get("appraise", {})
	return {"left": p.left(), "state": A.state(p.record), "round": int(a.get("round", 0)), "used": A.used(p.record),
		"first": (a.get("first", {}) as Dictionary).duplicate(true), "second": (a.get("second", {}) as Dictionary).duplicate(true),
		"gave_up": (a.get("gave_up", []) as Array).duplicate(true), "took": (a.get("took", {}) as Dictionary).duplicate(true),
		"acts": p.acts.size(), "pieces": ps}


## 一次确认。[param q]：req、stamp、do（appraise / take / other / end）、uid、slot、k（take：-1 保留，0.. 采用）、opts。
## 返回 {ok, why, do, req, replay, before, after}
static func go(p: P07AppraiserCheckPractice, cfg: Mod68Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var what := String(q.get("do", ""))
	var out := {"ok": false, "why": X_OK, "do": what, "req": req, "replay": false, "before": facts(p), "after": {}}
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
	var G: Variant = Mod68Keys.m22_gate()
	var gated: bool = G != null and cfg.have22
	var why := X_BAD
	match what:
		DO_APPRAISE:
			var opts: Dictionary = q.get("opts", {})
			why = String(G.appraise(p, cfg.res22, int(q.get("uid", 0)), int(q.get("slot", -1)), opts)) if gated else p.appraise(int(q.get("uid", 0)), int(q.get("slot", -1)), opts)
		DO_TAKE:
			why = String(G.appraise_take(p, cfg.res22, int(q.get("k", -2)))) if gated else p.appraise_take(int(q.get("k", -2)))
		DO_OTHER:
			why = other_why(p, cfg, int(q.get("uid", 0)), int(q.get("slot", -1)))
			if why == X_OK:
				why = p.appraise_other(int(q["uid"]), int(q["slot"]))
		DO_END:
			why = String(G.appraise_end(p, cfg.res22)) if gated else p.appraise_end()
	out["why"] = why
	if why != X_OK:
		return out
	out["ok"] = true
	out["after"] = facts(p)
	done[req] = out.duplicate(true)
	return out
