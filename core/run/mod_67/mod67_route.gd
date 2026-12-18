## MOD-67：路标行走的只读路线报价与逐步实走。报价在一份读回的副本上逐步调真实 step_to（经 MOD-24 的
## Mod24Star.step_to，按路径取；不在 = 原 step_to），列每步的路、耗时、会用的路标与是否进战斗点，不扣、不写原演练。
## 实走一次只走一步（真实 step_to），回执并列这一步的报价与实扣；不预扣整条路径。报价戳 = 地图 @ 章 @ 位置 @ 修订号
## （演练日志条数：改星、走路、换章、拒绝都会加），戳变了 = 旧报价，不能确认（跨图、换章、读回后都要重新报价）。
## 改星接 MOD-24 的 confirm（关扩距 = 三边意图被拒且不耗次数；关新改星 = 不能再改，已成路标照留）；关路标（arrive.marker）
## 由 MOD-24 让原演练按「没持 04P2」算：正常耗时、路标冻结，事后再开也不追扣。不改 MOD-24 的持牌实现。
class_name Mod67Route
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")

const X_OK := ""
const X_STALE := "stale"
const X_NO_REQ := "no_request"
const X_BAD := "bad"

const BLOCKED := [
	{"at": "P07StarRerollPractice.step_to charges and uses a marker in one call; there is no read-only route quote",
		"need": "the map host shows Mod67Route.quote(p, cfg, path) before a walk and sends one Mod67Route.step per confirmed step"},
]


static func fresh_rec() -> Dictionary:
	return {"done": {}}


static func rev(p: P07StarRerollPractice) -> int:
	return (p.record.get("log", []) as Array).size()


## 报价戳：地图 @ 章 @ 位置 @ 修订号
static func stamp(p: P07StarRerollPractice) -> String:
	return "%s@c%d@h%d@r%d" % [p.map_key, p.chapter(), p.here(), rev(p)]


static func brief(p: P07StarRerollPractice) -> Dictionary:
	var marks: Array = []
	for m in p.markers():
		marks.append(int(m["target"]))
	return {"map": p.map_key, "chapter": p.chapter(), "here": p.here(), "left": p.left(), "markers": marks,
		"clock": p.travel().clock.total, "p2": (p.record.get("p2", {}) as Dictionary).duplicate(true)}


static func _copy(p: P07StarRerollPractice) -> P07StarRerollPractice:
	return P.restore(p.to_dict())


static func _step(p: P07StarRerollPractice, cfg: Mod67Config, to: int) -> Dictionary:
	var S: Variant = Mod67Keys.m24_star()
	if S != null and cfg.has24():
		return S.step_to(p, cfg.c24, to)
	return p.step_to(to)


static func _fought(p: P07StarRerollPractice, n0: int) -> bool:
	var lines: Array = p.record.get("log", [])
	for i in range(n0, lines.size()):
		if String((lines[i] as Dictionary).get("act", "")) == "fight":
			return true
	return false


## 一行：{from, to, why, time, marker, first, fight}
static func _row(p: P07StarRerollPractice, cfg: Mod67Config, to: int) -> Dictionary:
	var from := p.here()
	var n0 := rev(p)
	var r := _step(p, cfg, to)
	return {"from": from, "to": to, "why": String(r.get("why", "")), "time": int(r.get("time", 0)),
		"marker": int(r.get("marker", -1)), "first": bool(r.get("first", false)), "fight": _fought(p, n0)}


## 只读路线报价：{ok, why, stamp, from, steps: [行], total, left, markers}。中途走不通：那一步记原因，后面不再报
static func quote(p: P07StarRerollPractice, cfg: Mod67Config, path: Array) -> Dictionary:
	var off := cfg.why_off(Mod67Keys.QUOTE)
	if off != "":
		return {"ok": false, "why": off, "stamp": stamp(p), "steps": [], "total": 0}
	if path.is_empty():
		return {"ok": false, "why": X_BAD, "stamp": stamp(p), "steps": [], "total": 0}
	var c := _copy(p)
	var rows: Array = []
	var total := 0
	for to in path:
		var row := _row(c, cfg, int(to))
		rows.append(row)
		if String(row["why"]) != X_OK:
			break
		total += int(row["time"])
	var b := brief(p)
	return {"ok": true, "why": X_OK, "stamp": stamp(p), "from": p.here(), "steps": rows, "total": total, "left": b["left"],
		"markers": b["markers"], "reach": String((rows.back() as Dictionary)["why"]) == X_OK}


## 实走一步。[param q]：req、stamp（看报价时的戳）、to。回执 {ok, why, req, replay, quoted（这一步的报价行，报价关着 = {}）,
## actual（实扣行）, same, before, after}
static func step(p: P07StarRerollPractice, cfg: Mod67Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var out := {"ok": false, "why": X_OK, "req": req, "replay": false, "quoted": {}, "actual": {}, "same": false,
		"before": brief(p), "after": {}}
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
	var to := int(q.get("to", -1))
	var qt := quote(p, cfg, [to])
	if bool(qt["ok"]):
		out["quoted"] = qt["steps"][0]
	var row := _row(p, cfg, to)
	out["actual"] = row
	out["why"] = String(row["why"])
	if String(row["why"]) != X_OK:
		return out
	out["ok"] = true
	out["same"] = not bool(qt["ok"]) or (int(out["quoted"]["time"]) == int(row["time"]) and int(out["quoted"]["marker"]) == int(row["marker"]))
	out["after"] = brief(p)
	done[req] = out.duplicate(true)
	return out


## 改星（交 MOD-24 的 confirm；不在 = 原 confirm）。[param q]：req、id、far / two / avoid。回执 {ok, why, req, replay, res, before, after}
static func change(p: P07StarRerollPractice, cfg: Mod67Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var out := {"ok": false, "why": X_OK, "req": req, "replay": false, "res": {}, "before": brief(p), "after": {}}
	if req == "":
		out["why"] = X_NO_REQ
		return out
	var done: Dictionary = rec["done"]
	if done.has(req):
		var again: Dictionary = (done[req] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var opts := {}
	for k in ["far", "two", "avoid"]:
		if q.has(k):
			opts[k] = q[k]
	var S: Variant = Mod67Keys.m24_star()
	var res: Dictionary = S.confirm(p, cfg.c24, int(q.get("id", -1)), opts) if S != null and cfg.has24() else p.confirm(int(q.get("id", -1)), opts)
	out["res"] = res
	out["why"] = String(res.get("why", ""))
	out["after"] = brief(p)
	if out["why"] != X_OK:
		return out
	out["ok"] = true
	done[req] = out.duplicate(true)
	return out


## 换章（交 MOD-24；不在 = 原 next_chapter）：上一张图的报价全部作废（戳里的章变了）
static func next_chapter(p: P07StarRerollPractice, cfg: Mod67Config) -> Dictionary:
	var S: Variant = Mod67Keys.m24_star()
	if S != null and cfg.has24():
		return S.next_chapter(p, cfg.c24)
	return p.next_chapter()
