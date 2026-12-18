## MOD-85：路标报价与地图版本绑定。MOD-67 的报价戳用日志条数当修订号，分不出同长度的分岔存档；本层给 quote / step 加一张凭据，
## 绑定 趟、图修订（地图内容与日志内容的摘要）、整条路径、当前位置、路标余量（每枚的目标）、次数与有效配置。
## 报价与实走仍走 MOD-67（报价在副本上逐步调原 step_to，实走一步调原 step_to），本层只在提交前核凭据：
## - 凭据对不上 = 拒绝（[constant X_STALE]），什么都不扣，附这条路径的新报价；重报后只扣这一步；
## - 一张凭据只管路径第一步：走完一步，状态就变了，剩下的路要重报（已走段不追扣不退款）；
## - 过期的路标（换章）不会因为旧凭据恢复；
## - 只有关掉报价（route.quote）时允许不带凭据普通行走；
## - 同一请求号只回首次回执，换了目的地拒绝（[constant X_OTHER]）。
class_name Mod85Route
extends RefCounted

const X_STALE := "mod85:stale"
const X_OTHER := "mod85:other"
const X_PATH := "mod85:path"

const V := 1


static func fresh(trip: String) -> Dictionary:
	return {"v": V, "trip": trip, "rec": Mod67Route.fresh_rec(), "to": {}}


## 图修订：地图内容（节点、边、类型）与日志内容的摘要（日志条数相同、内容不同也分得开）
static func rev(p: P07StarRerollPractice) -> String:
	return JSON.stringify(_ints([p.graph().to_dict(), p.record.get("log", [])])).md5_text()


## 读档后整数会变成小数：先统一成整数再算摘要
static func _ints(v: Variant) -> Variant:
	if v is float and is_equal_approx(float(v), roundf(float(v))):
		return int(roundf(float(v)))
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	if v is Array:
		var arr: Array = []
		for x in v:
			arr.append(_ints(x))
		return arr
	return v


## 有效配置：关着的键与待接的键
static func cfg_key(cfg: Mod67Config) -> String:
	var c24: Variant = cfg.c24
	var sub: Variant = c24.off_keys() if c24 != null and c24.has_method("off_keys") else []
	return JSON.stringify({"off": cfg.off_keys(), "pending": cfg.pending(), "c24": sub})


## 凭据的各项
static func parts(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, path: Array) -> Dictionary:
	var marks: Array = []
	for m in p.markers():
		marks.append(int(m["target"]))
	var ints: Array = []
	for x in path:
		ints.append(int(x))
	return {"trip": String(st["trip"]), "map": p.map_key, "chapter": p.chapter(), "here": p.here(), "rev": rev(p), "path": ints,
		"markers": marks, "left": p.left(), "cfg": cfg_key(cfg)}


static func ticket(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, path: Array) -> String:
	return JSON.stringify(parts(st, p, cfg, path)).md5_text()


## 报价（只读，MOD-67 原报价）+ 凭据
static func quote(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, path: Array) -> Dictionary:
	var q := Mod67Route.quote(p, cfg, path)
	q["ticket"] = ticket(st, p, cfg, path) if bool(q["ok"]) else ""
	q["parts"] = parts(st, p, cfg, path)
	return q


## 走一步。[param q]：req、ticket、path（报价时的整条路径，走第一步）；关报价时可只给 to。
## 回执 = MOD-67 的回执 + {rest（还没走的路，要重报）, fresh（凭据对不上时的新报价）}
static func step(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var path: Array = q.get("path", [])
	var to := int(path[0]) if not path.is_empty() else int(q.get("to", -1))
	var base := {"ok": false, "why": "", "req": req, "replay": false, "quoted": {}, "actual": {}, "same": false, "rest": [], "fresh": {}}
	if req == "":
		base["why"] = Mod67Route.X_NO_REQ
		return base
	var tos: Dictionary = st["to"]
	if tos.has(req):
		if int(tos[req]) != to:
			base["why"] = X_OTHER
			return base
		var again := Mod67Route.step(p, cfg, st["rec"], {"req": req, "to": to})
		again["rest"] = []
		again["fresh"] = {}
		return again
	if cfg.on(Mod67Keys.QUOTE):
		if path.is_empty():
			base["why"] = X_PATH
			return base
		if String(q.get("ticket", "")) != ticket(st, p, cfg, path):
			base["why"] = X_STALE
			base["fresh"] = quote(st, p, cfg, path)
			return base
	var r := Mod67Route.step(p, cfg, st["rec"], {"req": req, "stamp": Mod67Route.stamp(p), "to": to})
	if bool(r["ok"]):
		tos[req] = to
	r["rest"] = path.slice(1) if bool(r["ok"]) else path.duplicate()
	r["fresh"] = {}
	return r


## 存读：本层状态（趟、MOD-67 的回执、请求号 → 目的地）
static func to_dict(st: Dictionary) -> Dictionary:
	return {"v": V, "trip": String(st["trip"]), "rec": (st["rec"] as Dictionary).duplicate(true), "to": (st["to"] as Dictionary).duplicate()}


static func from_dict(d: Dictionary) -> Dictionary:
	var back: Array = Mod67Run.restore(Mod67Run.save(Mod67Config.from({}), d["rec"]))
	var tos := {}
	for k in d["to"]:
		tos[String(k)] = int(d["to"][k])
	return {"v": V, "trip": String(d["trip"]), "rec": back[1], "to": tos}
