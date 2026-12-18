## MOD-114：多步路线的报价续接与途中遇敌。在 [Mod85Route] 的 quote / step 外面保留「剩余目的地」与「已走段」：
## - plan：给一条路径，报价（MOD-85 凭据）存下，等确认；
## - go：按当前报价只走第一步（MOD-85 实走，一步一结，路标只结一次）；走完自动给余程续算报价，但不自动移动；
## - 续算时余程各步的耗时、路标、能否走到都和上一份报价剩下的部分一样 = 自动续接；有任何不同 = 交回差异，
##   须 accept 这份新报价后才能再走（不复用旧确认）；
## - 到了战斗点（第一次到达记了一场战斗）= 暂停：战中一律拒绝（不请求玩家操作），fight_done 后按当前位置重新核路；
## - 换章、不在计划的位置（普通行走去了别处、读了旧档）= 余程作废，不覆盖当前路线；
## - 关报价（route.quote）时不留计划，walk 照 MOD-85 普通行走。
## 只用现有演练地图接口与 MOD-67 / MOD-85，不引入角色牌或新的行走规则。
class_name Mod114Resume
extends RefCounted

const G := preload("res://core/run/mod_85/mod85_route.gd")

const PREFIX := "mod114:"
const X_FIGHT := PREFIX + "fight"      # 战斗中：什么都不请求
const X_NONE := PREFIX + "none"        # 没有进行中的路线
const X_DIFF := PREFIX + "diff"        # 余程报价变了：须确认新报价
const X_CHAPTER := PREFIX + "chapter"  # 换章：余程作废
const X_MOVED := PREFIX + "moved"      # 不在计划的位置：余程作废
const X_QUOTE := PREFIX + "quote"      # 报价没成（关报价、路不通等），附原因
const X_OTHER := PREFIX + "other"      # 同一请求号用在别处

const V := 1


static func fresh(trip: String) -> Dictionary:
	return {"v": V, "m85": G.fresh(trip), "plan": {}, "fight": {}, "done": {}}


## 计划：{dest, path（还没走的）, walked（已走段）, at（该在哪）, chapter, q（当前报价）, need_ok（变了待确认）}
static func plan(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, path: Array) -> Dictionary:
	if not (st["fight"] as Dictionary).is_empty():
		return {"ok": false, "why": X_FIGHT}
	var ints: Array = []
	for x in path:
		ints.append(int(x))
	var q := G.quote(st["m85"], p, cfg, ints)
	if not bool(q["ok"]):
		return {"ok": false, "why": X_QUOTE, "quote_why": String(q["why"])}
	st["plan"] = {"dest": int(ints.back()), "path": ints, "walked": [], "at": p.here(), "chapter": p.chapter(), "q": q,
		"need_ok": false}
	return {"ok": true, "why": "", "quote": q}


## 余程续算：没变 = 自动续接（auto），变了 = 交回差异（须 accept）。不移动
static func next(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config) -> Dictionary:
	if not (st["fight"] as Dictionary).is_empty():
		return {"ok": false, "why": X_FIGHT}
	var pl: Dictionary = st["plan"]
	if pl.is_empty() or (pl["path"] as Array).is_empty():
		return {"ok": false, "why": X_NONE}
	if p.chapter() != int(pl["chapter"]):
		st["plan"] = {}
		return {"ok": false, "why": X_CHAPTER}
	if p.here() != int(pl["at"]):
		st["plan"] = {}
		return {"ok": false, "why": X_MOVED}
	var old: Dictionary = pl["q"]
	var q := G.quote(st["m85"], p, cfg, pl["path"])
	if not bool(q["ok"]):
		pl["need_ok"] = true
		return {"ok": false, "why": X_QUOTE, "quote_why": String(q["why"])}
	var was := _rows(old["steps"]).slice(_rows(old["steps"]).size() - (pl["path"] as Array).size()) if old.has("steps") else []
	var now := _rows(q["steps"])
	pl["q"] = q
	if was == now:
		return {"ok": true, "why": "", "auto": true, "quote": q}
	pl["need_ok"] = true
	return {"ok": false, "why": X_DIFF, "auto": false, "quote": q, "diff": {"was": was, "now": now}}


## 认可当前（变了的）报价
static func accept(st: Dictionary) -> Dictionary:
	if not (st["fight"] as Dictionary).is_empty():
		return {"ok": false, "why": X_FIGHT}
	var pl: Dictionary = st["plan"]
	if pl.is_empty():
		return {"ok": false, "why": X_NONE}
	pl["need_ok"] = false
	return {"ok": true, "why": ""}


## 按当前报价走第一步。回 MOD-85 的回执 + {plan（剩下的）, paused（进了战斗）, next（没进战斗时的续算）}
static func go(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, req: String) -> Dictionary:
	var done: Dictionary = st["done"]
	if done.has(req):
		var back: Dictionary = (done[req] as Dictionary).duplicate(true)
		back["replay"] = true
		return back
	if not (st["fight"] as Dictionary).is_empty():
		return {"ok": false, "why": X_FIGHT}
	var pl: Dictionary = st["plan"]
	if pl.is_empty() or (pl["path"] as Array).is_empty():
		return {"ok": false, "why": X_NONE}
	if p.chapter() != int(pl["chapter"]):
		st["plan"] = {}
		return {"ok": false, "why": X_CHAPTER}
	if p.here() != int(pl["at"]):
		st["plan"] = {}
		return {"ok": false, "why": X_MOVED}
	if bool(pl["need_ok"]):
		return {"ok": false, "why": X_DIFF}
	var q: Dictionary = pl["q"]
	var r := G.step(st["m85"], p, cfg, {"req": req, "ticket": q["ticket"], "path": pl["path"]})
	if not bool(r["ok"]):
		if String(r["why"]) == G.X_OTHER:
			r["why"] = X_OTHER
		return r
	(pl["walked"] as Array).append(int(pl["path"][0]))
	pl["path"] = (pl["path"] as Array).slice(1)
	pl["at"] = p.here()
	r["paused"] = bool(r["actual"].get("fight", false))
	if bool(r["paused"]):
		st["fight"] = {"id": p.here(), "chapter": p.chapter()}
	elif not (pl["path"] as Array).is_empty():
		r["next"] = next(st, p, cfg)
	if (pl["path"] as Array).is_empty() and not bool(r["paused"]):
		st["plan"] = {}
	r["plan"] = (st["plan"] as Dictionary).duplicate(true)
	done[req] = r.duplicate(true)
	return r


## 战斗结束：按当前位置重新核路（不移动）。到终点了就收掉计划
static func fight_done(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config) -> Dictionary:
	if (st["fight"] as Dictionary).is_empty():
		return {"ok": false, "why": X_NONE}
	st["fight"] = {}
	var pl: Dictionary = st["plan"]
	if not pl.is_empty() and (pl["path"] as Array).is_empty():
		st["plan"] = {}
		return {"ok": true, "why": "", "arrived": true}
	return next(st, p, cfg)


## 普通行走（关报价时；开报价时照 MOD-85 要凭据）。走到哪里由玩家定，余程下次续算时按位置判断是否作废
static func walk(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, req: String, to: int) -> Dictionary:
	if not (st["fight"] as Dictionary).is_empty():
		return {"ok": false, "why": X_FIGHT}
	var r := G.step(st["m85"], p, cfg, {"req": req, "to": to})
	if bool(r["ok"]) and bool(r["actual"].get("fight", false)):
		st["fight"] = {"id": p.here(), "chapter": p.chapter()}
		r["paused"] = true
	return r


## 比较用的报价行：每步 {to, why, time, marker}
static func _rows(steps: Array) -> Array:
	var out: Array = []
	for s in steps:
		out.append({"to": int(s["to"]), "why": String(s["why"]), "time": int(s["time"]), "marker": int(s["marker"])})
	return out


static func to_dict(st: Dictionary) -> Dictionary:
	return {"v": V, "m85": G.to_dict(st["m85"]), "plan": (st["plan"] as Dictionary).duplicate(true),
		"fight": (st["fight"] as Dictionary).duplicate(true), "done": (st["done"] as Dictionary).duplicate(true)}


static func from_dict(d: Dictionary) -> Dictionary:
	var st := {"v": V, "m85": G.from_dict(d["m85"]), "plan": _ints(d.get("plan", {})), "fight": _ints(d.get("fight", {})),
		"done": d.get("done", {})}
	return st


static func _ints(v: Variant) -> Variant:
	return G._ints(v)
