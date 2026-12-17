## P07-T38 A2: when does a deal's borrowed soil end. Each check runs [P07TrialSoil] ops on the L2-11 practice and reads
## the record back: what was refused and why, whether gold, the soil's target and the acts stayed the same, and what the
## pouch says at each point (a deal not decided yet, after the soil moved, at the chapter's end) and after each event
## (put down, picked up, sold, a stale callback, the chapter turned, a step back, a fresh start).
class_name P07TrialSoilDeal
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_soil.gd")

## The six soils that must not take: [key, the state before (a list of ops), the soil target tag]
const REFUSE: Array[String] = ["ore", "own", "last", "no_card", "again", "walked"]


static func _do(t: Dictionary, op: Array) -> Dictionary:
	var out: Dictionary
	match String(op[0]):
		"buy":
			out = T.buy(t, op[1])
		"soil":
			out = T.soil(t, T.uid_of(t, String(op[1])) if op[1] is String else int(op[1]))
		"search":
			out = T.search(t, String(op[1]))
		"go":
			out = T.go(t, String(op[1]))
		"keep":
			out = T.keep(t)
		"plan":
			out = T.switch_plan(t, String(op[1]))
		_:
			out = T._no(t, T.W_BAD)
	assert(bool(out["ok"]), "setup op %s refused: %s" % [str(op), String(out["why"])])
	return out["trial"]


static func setup(ops: Array, plan := T.PL_CARD) -> Dictionary:
	var t := T.fresh(plan)
	for op in ops:
		t = _do(t, op)
	return t


## The state before each refusal and the soil tried
static func refusal_case(key: String) -> Dictionary:
	var first := [["buy", [T.BEAN]], ["soil", "black_bean@shop"]]
	match key:
		"ore":       # the iron ore of the same deal
			return {"t": setup(first + [["buy", [T.CABBAGE, T.ORE]]]), "tag": "iron_ore@shop"}
		"own":       # the black bean brought along (the same name as the one bought)
			return {"t": setup(first + [["buy", [T.CABBAGE]]]), "tag": "black_bean@own"}
		"last":      # the black bean of the deal before
			return {"t": setup(first + [["buy", [T.CABBAGE]]]), "tag": "black_bean@shop"}
		"no_card":   # 06S3 not held
			return {"t": setup([["buy", [T.BEAN]]], T.PL_NONE), "tag": "black_bean@shop"}
		"again":     # the soil used on this deal already, sent again to another piece of it
			return {"t": setup(first + [["buy", [T.CABBAGE, T.ORE]], ["soil", "cabbage@shop"]]), "tag": "iron_ore@shop"}
		"walked":    # the deal done, then a walk away, then the soil
			return {"t": setup(first + [["buy", [T.CABBAGE]], ["go", "n1"]]), "tag": "cabbage@shop"}
	return {}


## Each refusal: {key, why, ok, gold (before, after), target (before, after), acts (same), shield (before, after)}
static func refusals() -> Array:
	var out: Array = []
	for key in REFUSE:
		var c := refusal_case(key)
		var t: Dictionary = c["t"]
		var before := T.result(t)
		var r := T.soil(t, T.uid_of(t, String(c["tag"])))
		var after := T.result(r["trial"])
		out.append({"key": key, "why": String(r["why"]), "ok": bool(r["ok"]),
			"gold": [int(before["gold"]), int(after["gold"])],
			"target": [int(before["target"].get("uid", 0)), int(after["target"].get("uid", 0))],
			"acts": (r["trial"]["acts"] as Array).size() == (t["acts"] as Array).size(),
			"shield": [int(before["shield"]), int(after["shield"])]})
	return out


## One read back: {step, why, gold, target uid / id / held / live / counts, ids, shield, deal_open, here, chapter}
static func read(step: String, t: Dictionary, why := "") -> Dictionary:
	var r := T.result(t)
	var tg: Dictionary = r["target"]
	return {"step": step, "why": why, "gold": int(r["gold"]), "uid": int(tg.get("uid", 0)), "id": String(tg.get("id", "")),
		"held": bool(tg.get("held", false)), "live": bool(tg.get("live", false)), "counts": bool(tg.get("counts", false)),
		"ids": r["ids"], "shield": int(r["shield"]), "deal_open": bool(r["deal_open"]), "chapter": int(r["chapter"]),
		"state": String(r["state"])}


## The timeline on one premise ([param wild]): the deal not decided yet, a preview cancelled, the soil moved, then the
## events one after the other. Rows of [method read]
static func timeline(wild: bool) -> Array:
	var rows: Array = []
	var ops: Array = [["buy", [T.BEAN]], ["soil", "black_bean@shop"]]
	if wild:
		ops.append(["search", T.WILD])
	ops.append(["buy", [T.CABBAGE]])
	var t := setup(ops)
	rows.append(read("undecided", t))
	var cab := T.uid_of(t, "cabbage@shop")
	var pv := T.select(t, cab)["trial"] as Dictionary
	var look := T.preview(pv)
	var row := read("preview", pv)
	row["lapse"] = int(look["lapse"])
	row["lose"] = look["lose"]
	row["gain"] = look["gain"]
	row["to"] = int(look["to"])
	rows.append(row)
	t = T.cancel(pv)["trial"]
	rows.append(read("cancel", t))
	var moved := T.soil(t, cab)
	t = moved["trial"]
	var cid := String(moved["res"]["cid"])
	var mv := read("moved", t)
	var p: P07GardenerSeedPractice = T.now(t)["p"]
	mv["bean_held"] = bool(p.piece(T.uid_of(t, "black_bean@shop")).get("held", false))
	rows.append(mv)
	var r := T.drop(t, cab)
	t = r["trial"]
	rows.append(read("drop", t, String(r["why"])))
	r = T.pick(t, cab)
	t = r["trial"]
	rows.append(read("pick", t, String(r["why"])))
	r = T.resend(t, cid)
	rows.append(read("resend", r["trial"], String(r["why"])))
	r = T.end_chapter(t)
	t = r["trial"]
	rows.append(read("end", t, String(r["why"])))
	r = T.undo(t)
	t = r["trial"]
	rows.append(read("undo", t, String(r["why"])))
	r = T.resend(t, cid)
	rows.append(read("stale", r["trial"], String(r["why"])))
	r = T.sell(t, cab)
	t = r["trial"]
	rows.append(read("sell", t, String(r["why"])))
	r = T.retry(t)
	rows.append(read("retry", r["trial"], String(r["why"])))
	return rows
