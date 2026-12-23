## P07-L2-16 A2 · 01S5 趁乱脱身：每次接敌最多试一次，确认时锁定，不重掷。
##
## 资格（按顺序，拒绝时什么都不改、不掷）：持牌 → 没在选物 → 没有偷取失手 → 能开战（不能开战给调用方的原因）→
## 本次遭遇确实偷到过东西 → 这次还没试过。不耗共享次数，零次也能试。
## 概率用 [P07EscapeOdds]：本次遭遇偷到的原始实格（再入只算新遭遇）、整理后的真实负重（旧物照算）、这个敌人付过的探头
## （再入不重复收）。0～99 取样低于概率为成功：成功留在原点、所得照留、没有胜利收益；失败立即开战，不能再花次数补救。
## 取样只由种子、敌人、遭遇号和用途决定，不碰正式随机流。同一请求号在同一遭遇里重发回首次结果，跨遭遇一律过期。
## 纯状态转换：每个操作收一份状态、给一份新状态（`ok`、`why`、`state`、`res`），传进来的不改。
class_name P07EscapeOddsTry
extends RefCounted

const O := preload("res://core/run/faith/p07_escape_odds.gd")

const V := 1

const X_OK := ""
const X_BAD := "bad"
const X_STALE := "stale"
const X_NO_CARD := "no_card"
const X_BUSY := "busy"
const X_FORCED := "forced"
const X_BLOCK := "block"
const X_NONE := O.X_NONE
const X_TRIED := "tried"
const REASONS: Array[String] = [X_BAD, X_STALE, X_NO_CARD, X_BUSY, X_FORCED, X_BLOCK, X_NONE, X_TRIED]

## 结果去向
const GO_STAY := "stay"
const GO_FIGHT := "fight"


static func fresh(enemy: String, base_seed: int) -> Dictionary:
	return {"v": V, "enemy": enemy, "seed": base_seed, "tries": {}, "ver": 0, "hist": []}


#region rules
## 这一刻能不能试（"" = 能）。[param ctx]：`card` 持 01S5、`picking` 还在选物 / 没整理回页、`forced` 偷取失手、
## `fight_why` 不能开战的原因（"" = 能开战）、`cells` 本次遭遇偷到的原始实格、`enc` 当前遭遇号
static func why_not(s: Dictionary, ctx: Dictionary) -> String:
	if not bool(ctx.get("card", false)):
		return X_NO_CARD
	if bool(ctx.get("picking", false)):
		return X_BUSY
	if bool(ctx.get("forced", false)):
		return X_FORCED
	if String(ctx.get("fight_why", "")) != "":
		return X_BLOCK
	if int(ctx.get("cells", 0)) < 1:
		return X_NONE
	if tried(s, int(ctx.get("enc", -1))):
		return X_TRIED
	return X_OK


static func tried(s: Dictionary, enc: int) -> bool:
	return (s["tries"] as Dictionary).has(str(enc))


static func try_of(s: Dictionary, enc: int) -> Dictionary:
	return (s["tries"] as Dictionary).get(str(enc), {})


## 当前预计率（候选时用 [method P07EscapeOdds.estimate]，这里是整理回页后的实际）
static func odds_of(ctx: Dictionary) -> Dictionary:
	return O.after_tidy({"cells": int(ctx.get("cells", 0)), "weight": int(ctx.get("weight", 0)),
		"capacity": int(ctx.get("capacity", 0)), "rules": ctx.get("rules", null), "probe": int(ctx.get("probe", 0))})


## 本次判定的取样（0～99）：只由种子、敌人、遭遇号和用途决定
static func roll_of(s: Dictionary, enc: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = ("%s|%d|chaos|%d" % [String(s["enemy"]), int(s["seed"]), enc]).hash()
	return r.randi_range(0, 99)


static func lands(pct: int, roll: int) -> bool:
	return roll < pct
#endregion


#region request
## 确认一次趁乱脱身。[param q]：`req` 请求号、`enc` 遭遇号。res：`{req, enc, pct, roll, ok, go, cells, weight, row,
## level, base, bonus, pay 0, keep_loot true, reward false, replay}`
static func request(s0: Dictionary, ctx: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	if req == "":
		return _no(s0, X_BAD)
	var enc := int(q.get("enc", -1))
	for k in s0["tries"]:
		var seen: Dictionary = s0["tries"][k]
		if String(seen["req"]) == req:
			if int(seen["enc"]) != enc:
				return _no(s0, X_STALE)
			var again := seen.duplicate(true)
			again["replay"] = true
			return _done(s0, again)
	if enc != int(ctx.get("enc", -2)):
		return _no(s0, X_STALE)
	var why := why_not(s0, ctx)
	if why != X_OK:
		var res := {"pay": 0}
		if why == X_BLOCK:
			res["block"] = String(ctx.get("fight_why", ""))
		return _no(s0, why, res)
	var od := odds_of(ctx)
	var roll := roll_of(s0, enc)
	var ok := lands(int(od["pct"]), roll)
	var rec := {"req": req, "enc": enc, "pct": int(od["pct"]), "roll": roll, "ok": ok, "go": GO_STAY if ok else GO_FIGHT,
		"cells": int(od["cells"]), "weight": int(od["weight"]), "capacity": int(od["capacity"]), "row": String(od["row"]),
		"level": int(od["level"]), "load_why": String(od["load_why"]), "base": int(od["base"]), "bonus": int(od["bonus"]),
		"pay": 0, "keep_loot": true, "reward": false}
	var s := s0.duplicate(true)
	(s["tries"] as Dictionary)[str(enc)] = rec
	s["ver"] = int(s["ver"]) + 1
	_log(s, ["chaos", enc, int(od["pct"]), roll, ok])
	var out := rec.duplicate(true)
	out["replay"] = false
	return _done(s, out)
#endregion


#region hand-off
## 给 L1-18：每次遭遇的判定（遭遇号、概率、取样、成败、去向、当时的格数和负重）
static func snapshot(s: Dictionary) -> Dictionary:
	var rows: Array = []
	var encs: Array = []
	for k in s["tries"]:
		encs.append(int(k))
	encs.sort()
	for e in encs:
		rows.append(try_of(s, int(e)).duplicate(true))
	return {"enemy": String(s["enemy"]), "tries": rows, "ver": int(s["ver"])}


static func to_text(s: Dictionary) -> String:
	return JSON.stringify(s)


static func from_text(raw: String) -> Dictionary:
	var d: Variant = JSON.parse_string(raw)
	if not (d is Dictionary) or int((d as Dictionary).get("v", 0)) != V:
		return {}
	var s := d as Dictionary
	for f in ["v", "seed", "ver"]:
		s[f] = int(s[f])
	for k in s["tries"]:
		var row: Dictionary = s["tries"][k]
		for f in row:
			if row[f] is float:
				row[f] = int(row[f])
	var hist: Array = []
	for h in s["hist"]:
		var line: Array = []
		for v in h:
			line.append(int(v) if v is float else v)
		hist.append(line)
	s["hist"] = hist
	return s


static func read_back(s: Dictionary) -> Dictionary:
	return from_text(to_text(s))
#endregion


#region text
const TEXT := {
	"zh": {
		X_BAD: "请求不完整",
		X_STALE: "这个确认已经过期了",
		X_NO_CARD: "没有趁乱脱身",
		X_BUSY: "先把这一手的东西选好",
		X_FORCED: "失手后只能开战",
		X_BLOCK: "现在不能开战：%s",
		X_NONE: "这次还没偷到东西",
		X_TRIED: "这次已经试过了",
		GO_STAY: "脱身了，敌人还在，所得都留着",
		GO_FIGHT: "没脱身，立刻开战",
		"roll": "趁乱脱身 %d%%：%s",
	},
	"en": {
		X_BAD: "Incomplete request",
		X_STALE: "That confirm is out of date",
		X_NO_CARD: "No Vanish in the Fuss",
		X_BUSY: "Pick from this steal first",
		X_FORCED: "Caught stealing: only the fight is left",
		X_BLOCK: "Can't fight now: %s",
		X_NONE: "Nothing stolen in this fight yet",
		X_TRIED: "Already tried this time",
		GO_STAY: "Got away; the enemy is still here, you keep what you took",
		GO_FIGHT: "Didn't get away; the fight starts now",
		"roll": "Vanish in the Fuss %d%%: %s",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	if t.has(key):
		return String(t[key])
	return O.text(key, lang)
#endregion


#region helpers
static func _done(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _log(s: Dictionary, line: Array) -> void:
	(s["hist"] as Array).append(line)
#endregion
