## P07-T39 A2: the cost of a second graft. On the A1 success path (a fresh black bean given up for the pear), on to n1:
## the preview of giving up the only datura for the pomelo, the confirm and the cancel; then the grafts that must not
## take (an ordinary point, a fresh find as the target, the old target counted already, a second graft on the same
## harvest, a stale callback) and the read backs (the chapter's end, a step back, a fresh start), each with what was
## refused and whether the pieces, the target and the shield stayed the same.
class_name P07TrialGraftOfferSwap
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_graft_offer.gd")

const REFUSE: Array[String] = ["plain", "fresh_aim", "counted", "again", "own_cost", "same_kind"]


static func setup(acts: Array) -> Dictionary:
	var t := T.fresh()
	for a in acts:
		var r := T._act(t, a)
		assert(bool(r["ok"]), "setup act %s refused: %s" % [str(a), String(r["why"])])
		t = r["trial"]
	return t


## A1 success, then n1 (12 shield)
static func at_n1() -> Dictionary:
	return setup(T.route("use", true))


## The piece counts of a trial: {held, given, all}
static func counts(t: Dictionary) -> Dictionary:
	var p: P07GardenerSeedPractice = T.now(t)["p"]
	var held := 0
	for pc in p.pieces():
		if bool(pc["held"]):
			held += 1
	return {"held": held, "given": T.given(p).size(), "all": p.pieces().size()}


## The A2 preview, confirm and cancel: {preview, confirm, cancel} (each a read of [method read])
static func swap() -> Dictionary:
	var t := at_n1()
	var s := T.select(T.select(t, 8)["trial"], 2)["trial"] as Dictionary
	var pv := T.preview(s)
	var conf := T.graft(s)
	var can := T.cancel(s)["trial"] as Dictionary
	return {"before": read("n1", t), "preview": pv, "preview_read": read("preview", s), "confirm": read("confirm", conf["trial"]),
		"cancel": read("cancel", can)}


## The state before each refusal and the graft tried: {t, give, uid}
static func refusal_case(key: String) -> Dictionary:
	match key:
		"plain":       # an ordinary point opens no harvest
			return {"t": setup(T.route("use") + [["search", "o1"]]), "give": 7, "uid": 2}
		"fresh_aim":   # a find of this harvest as the target
			return {"t": at_n1(), "give": 8, "uid": 7}
		"counted":     # the old target (the pear) counts already
			return {"t": at_n1(), "give": 8, "uid": 3}
		"again":       # a second graft on the same harvest
			return {"t": setup(T.route("use", true, true)), "give": 7, "uid": 1}
		"own_cost":    # the black bean brought along as the cost
			return {"t": setup([["search", T.WILD]]), "give": 1, "uid": 3}
		"same_kind":   # a fresh black bean for the black bean brought along
			return {"t": setup([["search", T.WILD]]), "give": 4, "uid": 1}
	return {}


## Each refusal: {key, why, ok, counts (before, after), target (before, after), shield (before, after), acts (same),
## chance (06S4 still usable on the open harvest after the refusal)}
static func refusals() -> Array:
	var out: Array = []
	for key in REFUSE:
		var c := refusal_case(key)
		var t: Dictionary = c["t"]
		var before := T.result(t)
		var r := T.graft(t, int(c["give"]), int(c["uid"]))
		var after := T.result(r["trial"])
		var p: P07GardenerSeedPractice = T.now(r["trial"])["p"]
		out.append({"key": key, "why": String(r["why"]), "ok": bool(r["ok"]), "counts": [counts(t), counts(r["trial"])],
			"target": [int(before["target"].get("uid", 0)), int(after["target"].get("uid", 0))],
			"shield": [int(before["shield"]), int(after["shield"])],
			"acts": (r["trial"]["acts"] as Array).size() == (t["acts"] as Array).size(),
			"chance": not T.harvest_of(p).is_empty() and not bool(p.event().get("used", false))})
	return out


## One read back: {step, why, shield, ids, target uid / id / held / live / counts, held, given, all, chapter}
static func read(step: String, t: Dictionary, why := "") -> Dictionary:
	var r := T.result(t)
	var tg: Dictionary = r["target"]
	var c := counts(t)
	return {"step": step, "why": why, "shield": int(r["shield"]), "ids": r["ids"], "uid": int(tg.get("uid", 0)),
		"id": String(tg.get("id", "")), "held_t": bool(tg.get("held", false)), "live": bool(tg.get("live", false)),
		"counts": bool(tg.get("counts", false)), "held": int(c["held"]), "given": int(c["given"]), "all": int(c["all"]),
		"chapter": int(r["chapter"])}


## After the swap: the same callback, the chapter's end, a step back, the stale callback, a fresh start
static func timeline() -> Array:
	var rows: Array = []
	var t := at_n1()
	rows.append(read("n1", t))
	var g := T.graft(t, 8, 2)
	t = g["trial"]
	var cid := String(g["res"]["cid"])
	rows.append(read("swap", t))
	var r := T.resend(t, cid)
	rows.append(read("resend", r["trial"], String(r["why"])))
	r = T.end_chapter(t)
	var ended: Dictionary = r["trial"]
	rows.append(read("end", ended, String(r["why"])))
	r = T.undo(ended)
	rows.append(read("undo_end", r["trial"], String(r["why"])))
	r = T.undo(r["trial"])
	t = r["trial"]
	rows.append(read("undo_swap", t, String(r["why"])))
	r = T.resend(t, cid)
	rows.append(read("stale", r["trial"], String(r["why"])))
	r = T.retry(t)
	rows.append(read("retry", r["trial"], String(r["why"])))
	return rows
