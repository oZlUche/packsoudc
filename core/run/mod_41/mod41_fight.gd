## MOD-41：乘机开关，套在 L2-17 的闪避事件上。原 [P07AndreusCombosDodge] fresh / mine / foe 原样调用，关着只把递进去的
## 乘机份数换成 0；偷袭削血与双方首动时刻全由原 [P07AndreusCombosScout] compare 给（经 T26 的 numbers / events）。
## 抢先是否可用是 MOD-25 的事（这里只收 rush_ok 输入）：想抢先而不可用 = 走普通路线。
## 开战按确认时的开关定快照，全程自动、不加选择；同一开战号只回第一次的回执，开关事后再变不重算。
class_name Mod41Fight
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/faith/p07_trial_initiative.gd")

const BLOCKED := [
	{"at": "P07AndreusCombosDodge.fresh reads wait copies as held; no switch",
		"need": "the fight host passes wait = 0 while combat.wait_hit is off (Mod41Fight.wait_of); nothing else"},
]


static func fresh_rec() -> Dictionary:
	return {"fights": {}}


static func wait_of(copies: int, cfg: Mod41Config) -> int:
	return copies if cfg.on(Mod41Keys.WAIT) else 0


## 一场：[param q] {id, scene, want_rush, rush_ok, wait（份数，默认 1）, resend（再送一次的事件 id 列表）}
static func fight(cfg: Mod41Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var id := String(q.get("id", ""))
	var done: Dictionary = rec["fights"]
	if id != "" and done.has(id):
		var again: Dictionary = (done[id] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var scene := String(q.get("scene", T.SC_MAIN))
	var rush := bool(q.get("want_rush", false)) and bool(q.get("rush_ok", true))
	var which := T.PICK_RUSH if rush else T.PICK_PLAIN
	var n := T.numbers(scene, which)
	var copies := int(q.get("wait", 1))
	var s := D.fresh({"wait": wait_of(copies, cfg)})
	var lines: Array = []
	var first_me := -1
	var first_foe := -1
	var first_hit := -1
	var actual := ""
	var waits: Array = []
	var again_ids: Array = q.get("resend", [])
	for ev in T.events(scene, which):
		var e: Dictionary = ev
		var sends := 1 + again_ids.count(String(e["id"]))
		for k in sends:
			var r := T.send(s, e, k > 0)
			s = r["state"]
			var res: Dictionary = r["res"]
			var rep := bool(res.get("replay", false)) or k > 0
			var sd := String(e["side"])
			var kind := String(e.get("kind", ""))
			lines.append({"id": String(e["id"]), "side": sd, "kind": kind, "t": int(e["t"]), "hit": bool(e.get("hit", false)),
				"wait": int(res.get("wait", 0)), "dodged": bool(res.get("dodged", false)), "replay": rep})
			if rep:
				continue
			if sd == "me" and kind == D.M_OWN:
				if first_me < 0:
					first_me = int(e["t"])
				if actual == "":
					actual = T.GUESS_ME
				if bool(e.get("hit", false)):
					if first_hit < 0:
						first_hit = int(e["t"])
					waits.append({"id": String(e["id"]), "t": int(e["t"]), "wait": int(res.get("wait", 0))})
			elif sd == "foe" and kind in [D.F_HIT, D.F_UNDODGEABLE]:
				if first_foe < 0:
					first_foe = int(e["t"])
				if actual == "":
					actual = T.GUESS_FOE
	var total := 0
	for w in waits:
		total += int(w["wait"])
	var out := {"id": id, "scene": scene, "pick": which, "want_rush": bool(q.get("want_rush", false)), "rush_ok": bool(q.get("rush_ok", true)),
		"off": cfg.off_keys(), "copies": copies, "eff": wait_of(copies, cfg), "pct": int(n["pct"]), "left": int(n["left"]),
		"cut": T.FOE_HP - int(n["left"]), "me0": int(n["me0"]), "me_at": int(n["me"]), "foe_at": int(n["foe"]),
		"predicted": T.first_actor(scene, which), "actual": actual, "first_me": first_me, "first_foe": first_foe,
		"first_hit": first_hit, "waits": waits, "first_wait": int(waits[0]["wait"]) if not waits.is_empty() else -1,
		"wait_total": total, "foe_acted": bool(s["foe_acted"]), "lines": lines, "replay": false}
	if id != "":
		done[id] = out.duplicate(true)
	return out
