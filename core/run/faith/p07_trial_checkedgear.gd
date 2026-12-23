## P07-T32: a challenge on L2-12's precheck, "swap in the same-named sword after a precheck, keep the opening shield
## and the direct damage". 08P1 (numeric) and 08P3 are held. Chapter 1: sw_a, sw_b and the mail are prechecked at slot
## 0; sw_a is then processed (a sample: its affixes stay, its processing count goes up); chapter 2 starts with sw_a on
## and sw_c in reserve. Goal: opening shield at least 9 and weapon direct damage at least +6%, with the new sword
## (sw_c) itself among the counted rows of both 08P1 and 08P3. Any order works: precheck then put on, or the other way;
## sw_a may stay in the bag. Nothing tells the order.
##
## Every number is L2-12's own: [method P07AppraiserCheckPractice.check] / equip / unequip / process / set_layout /
## next_chapter for the acts, [method P07AppraiserCheckPractice.plan] for the rows, [method P07AppraiserCheckFight.play]
## for a fight (the same board with no card is the contrast, so a weapon swap's own difference is not counted as a
## card's).
##
## A state: {"v", "sample", "prac" (the practice's to_dict), "receipts", "log"}. Every operation answers {"ok", "why",
## "state", "res"} and never changes the state it was given.
class_name P07TrialCheckedgear
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const F := preload("res://core/run/faith/p07_appraiser_check_fight.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")

const V := 1
const CARDS: Array[String] = ["08P1", "08P3"]
const SWORDS: Array[String] = ["sw_a", "sw_b", "sw_c"]
const NEW := "sw_c"
const OLD := "sw_a"
const GOAL_SHIELD := 9
const GOAL_PCT := 6

#region samples
const S_TRIAL := "trial"        # chapter 2: sw_a processed and on, sw_c unchecked in reserve
const S_FRESH := "fresh"        # A2: nothing processed; three prechecked in chapter 1, then chapter 2 (caps)
const S_SPACE := "space"        # A2: 08P1 on the space category, sw_b slot 0 and kite slot 1 prechecked (layouts)
const ORDER: Array[String] = [S_TRIAL, S_FRESH, S_SPACE]
#endregion

const X_OK := ""
const X_SAMPLE := "sample"
const X_NO_UNDO := "no_undo"

## Why a piece in the equipment area is not counted in a column
const N_OFF := "off"             # not in the equipment area
const N_UNCHECKED := "unchecked" # not prechecked this trip
const N_CAT := "cat"             # 08P1: no random affix of the chosen category in force
const N_PROC := "proc"           # 08P3: processed since it was taken
const N_OVER := "over"           # past the four counted

const G_NONE := ""
const G_SHIELD := "shield"
const G_PCT := "pct"
const G_NEW := "new"
const HINT_MAX := 2


#region state
static func has_goal(sample: String) -> bool:
	return sample == S_TRIAL


static func practice_of(s: Dictionary) -> P07AppraiserCheckPractice:
	return P07AppraiserCheckPractice.from_dict(s["prac"])


## The sample's start, built by L2-12's own acts
static func start_practice(sample: String) -> P07AppraiserCheckPractice:
	var cat := "space" if sample == S_SPACE else "numeric"
	var p := P07AppraiserCheckPractice.open(CARDS, {"cat": cat})
	match sample:
		S_SPACE:
			p.check(p.uid_of("sw_b"), [0])
			p.check(p.uid_of("kite"), [1])
		_:
			for key in ["sw_a", "sw_b", "mail"]:
				p.check(p.uid_of(key), [0])
			if sample == S_TRIAL:
				p.process(p.uid_of(OLD))
			p.next_chapter()
	return p


static func fresh(sample: String = S_TRIAL) -> Dictionary:
	var at := sample if sample in ORDER else S_TRIAL
	var p := start_practice(at)
	return {"v": V, "sample": at, "prac": p.to_dict(), "base": p.acts.size(), "receipts": [], "log": []}


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func uid_of(s: Dictionary, key: String) -> int:
	return practice_of(s).uid_of(key)


static func name_of(id: String, lang: String = "zh") -> String:
	var def := R.def_of(id)
	return Names.of(def, lang) if def != null else id
#endregion


#region acts (L2-12's own)
static func _act(s0: Dictionary, a: Array) -> Dictionary:
	var p := practice_of(s0)
	var before := plan_rows(p)
	var why := p.replay(a)
	if why != R.X_OK:
		return _no(s0, why)
	var s := copy(s0)
	s["prac"] = p.to_dict()
	var after := plan_rows(p)
	var rc := {"act": a.duplicate(true), "ch": p.chapter(), "before": before, "after": after}
	(s["receipts"] as Array).append(rc)
	(s["log"] as Array).append(a.duplicate(true))
	return _done(s, rc)


static func check(s0: Dictionary, uid: int, slots: Array) -> Dictionary:
	return _act(s0, ["check", uid, slots.duplicate(), {}])


static func equip(s0: Dictionary, uid: int) -> Dictionary:
	return _act(s0, ["equip", uid])


static func unequip(s0: Dictionary, uid: int) -> Dictionary:
	return _act(s0, ["unequip", uid])


static func process(s0: Dictionary, uid: int) -> Dictionary:
	return _act(s0, ["process", uid])


static func layout(s0: Dictionary, lay: String) -> Dictionary:
	return _act(s0, ["layout", lay])


static func next_chapter(s0: Dictionary) -> Dictionary:
	return _act(s0, ["chapter"])


## Take back the last act of this trial (not the sample's own start)
static func undo(s0: Dictionary) -> Dictionary:
	var p := practice_of(s0)
	if p.acts.size() <= int(s0["base"]):
		return _no(s0, X_NO_UNDO)
	var s := copy(s0)
	s["prac"] = p.undone().to_dict()
	(s["receipts"] as Array).pop_back()
	(s["log"] as Array).append(["undo"])
	return _done(s)


static func reset(s0: Dictionary) -> Dictionary:
	return _done(fresh(String(s0["sample"])))


static func switch(s0: Dictionary, sample: String) -> Dictionary:
	if not sample in ORDER:
		return _no(s0, X_SAMPLE)
	return _done(fresh(sample))


static func read_back(s0: Dictionary) -> Dictionary:
	var s := copy(s0)
	s["prac"] = practice_of(s0).round_trip().to_dict()
	var v: Variant = JSON.parse_string(JSON.stringify({"receipts": s["receipts"], "log": s["log"], "base": s["base"]}))
	for k in ["receipts", "log", "base"]:
		s[k] = R.ints(v[k])
	return _done(s)
#endregion


#region reading
## The two columns now: {shield, pct, p1 {rows, over}, p3 {rows, over}, inst {practice uid: instance uid}}
static func plan_rows(p: P07AppraiserCheckPractice) -> Dictionary:
	var built := p.built()
	var pl := p.plan()
	var inst := {}
	var uids: Dictionary = built["uids"]
	for u in uids:
		inst[int(u)] = int(uids[u])
	return {"shield": int(pl["shield"]), "pct": int(pl["pct"]),
		"p1": {"rows": (pl["p1"]["rows"] as Array).duplicate(), "over": (pl["p1"]["over"] as Array).duplicate()},
		"p3": {"rows": (pl["p3"]["rows"] as Array).duplicate(), "over": (pl["p3"]["over"] as Array).duplicate()},
		"inst": inst}


static func plan(s: Dictionary) -> Dictionary:
	return plan_rows(practice_of(s))


## Why [param uid] is or is not counted in each column: {p1, p3} with "" = counted
static func why_not(s: Dictionary, uid: int) -> Dictionary:
	var p := practice_of(s)
	var pl := plan_rows(p)
	var piece := p.piece(uid)
	var out := {"p1": "", "p3": ""}
	if piece.is_empty() or not bool(piece["on"]) or not (pl["inst"] as Dictionary).has(uid):
		return {"p1": N_OFF, "p3": N_OFF}
	var checked := R.checked(p.record, uid)
	for col in ["p1", "p3"]:
		var c: Dictionary = pl[col]
		if (c["rows"] as Array).has(uid):
			continue
		if (c["over"] as Array).has(uid):
			out[col] = N_OVER
		elif not checked:
			out[col] = N_UNCHECKED
		elif col == "p3":
			out[col] = N_PROC
		else:
			out[col] = N_CAT
	return out


## The same-named swords: [{key, uid, tag, on, place, checked (slots), proc, hist, p1, p3}] (p1 / p3 = why not, "" =
## counted)
static func swords(s: Dictionary) -> Array:
	var p := practice_of(s)
	var out: Array = []
	var tags := ["A", "B", "C"]
	for i in SWORDS.size():
		var key := SWORDS[i]
		var uid := p.uid_of(key)
		var piece := p.piece(uid)
		var w := why_not(s, uid)
		var place: Variant = Vector2i(-1, -1)
		if bool(piece["on"]):
			place = PC.spot(key, p.layout())
		out.append({"key": key, "uid": uid, "tag": tags[i], "on": bool(piece["on"]),
			"place": place, "checked": R.seen_slots(p.record, uid),
			"proc": int(piece.get("proc", 0)), "hist": (piece.get("hist", []) as Array).duplicate(true), "p1": w["p1"], "p3": w["p3"]})
	return out


## A fight on the board now with the cards, and the same board with no card: {with, plain, granted, absorbed,
## dealt_with, dealt_plain}
static func fight_compare(s: Dictionary) -> Dictionary:
	var p := practice_of(s)
	var cat := String(p.record["p1_cat"])
	var a := F.play(p.pieces, p.layout(), p.record, p.held(), cat)
	var b := F.play(p.pieces, p.layout(), p.record, [] as Array[String], cat)
	return {"granted": int(a["plan"]["shield"]), "absorbed": int(a["shield"]), "pct": int(a["plan"]["pct"]),
		"dealt_with": int(a["dealt"]), "dealt_plain": int(b["dealt"]), "boosted": int(a["boosted"])}
#endregion


#region judging
## {met, gap, shield, pct, new_p1, new_p3, goal}
static func judge(s: Dictionary) -> Dictionary:
	var pl := plan(s)
	var nu := uid_of(s, NEW)
	var in1 := (pl["p1"]["rows"] as Array).has(nu)
	var in3 := (pl["p3"]["rows"] as Array).has(nu)
	var out := {"shield": int(pl["shield"]), "pct": int(pl["pct"]), "new_p1": in1, "new_p3": in3,
		"goal": has_goal(String(s["sample"])), "gap": G_NONE, "met": false}
	if int(pl["shield"]) < GOAL_SHIELD:
		out["gap"] = G_SHIELD
	elif int(pl["pct"]) < GOAL_PCT:
		out["gap"] = G_PCT
	elif not (in1 and in3):
		out["gap"] = G_NEW
	out["met"] = String(out["gap"]) == G_NONE and bool(out["goal"])
	return out


static func gap_text(s: Dictionary, lang: String = "zh") -> String:
	var j := judge(s)
	if not bool(j["goal"]):
		return text("no_goal", lang) % [int(j["shield"]), int(j["pct"])]
	match String(j["gap"]):
		G_SHIELD:
			return text("g_shield", lang) % [int(j["shield"]), GOAL_SHIELD]
		G_PCT:
			return text("g_pct", lang) % [int(j["pct"]), GOAL_PCT]
		G_NEW:
			return text("g_new", lang)
	return text("met", lang) % [int(j["shield"]), int(j["pct"])]


## Level 1: what is short (shield, damage, or the new sword not counted); level 2: what each column depends on
static func hint(s: Dictionary, level: int, lang: String = "zh") -> String:
	var j := judge(s)
	if level <= 0 or bool(j["met"]) or not bool(j["goal"]):
		return ""
	if level == 1:
		match String(j["gap"]):
			G_SHIELD:
				return text("h_shield", lang)
			G_PCT:
				return text("h_pct", lang)
		return text("h_new", lang)
	return text("h_cols", lang)
#endregion


#region the table
## The card's four states from the same start: [{state, shield, pct, p1, p3, inst}]
static func table() -> Array:
	var out: Array = []
	var p := P07AppraiserCheckPractice.open(CARDS, {"cat": "numeric"})
	for key in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(key), [0])
	out.append(_row("before", p))
	p.process(p.uid_of(OLD))
	out.append(_row("processed", p))
	p.next_chapter()
	p.unequip(p.uid_of(OLD))
	p.equip(p.uid_of(NEW))
	out.append(_row("swapped", p))
	p.check(p.uid_of(NEW), [0])
	out.append(_row("checked", p))
	return out


static func _row(state: String, p: P07AppraiserCheckPractice) -> Dictionary:
	var pl := plan_rows(p)
	var keys := {}
	for piece in p.pieces:
		keys[int(piece["uid"])] = String(piece["key"])
	var named := func(rows: Array) -> Array:
		return rows.map(func(u: int) -> String: return "%s(%d→%d)" % [keys[u], u, int(pl["inst"].get(u, 0))])
	return {"state": state, "shield": int(pl["shield"]), "pct": int(pl["pct"]), "p1": named.call(pl["p1"]["rows"]),
		"p3": named.call(pl["p3"]["rows"]), "p1_over": named.call(pl["p1"]["over"]), "p3_over": named.call(pl["p3"]["over"])}
#endregion


#region text
const TEXT := {
	"zh": {
		"goal": "换上同名的剑，开场盾至少 9，武器直伤至少 +6%，新剑两栏都计入",
		"no_goal": "仅演练，不设目标 · 开场盾 %d · 直伤 +%d%%",
		"met": "达成：开场盾 %d，直伤 +%d%%，新剑两栏都计入",
		"g_shield": "开场盾 %d，目标 %d",
		"g_pct": "直伤 +%d%%，目标 +%d%%",
		"g_new": "数够了，但新换上的剑没有同时计入两栏",
		"h_shield": "开场盾不够：有一件该算的没算上",
		"h_pct": "直伤加成不够：有一件该算的没算上",
		"h_new": "新换上的剑还没计入",
		"h_cols": "开场盾看这件预查过、且所选类别的词条在生效；直伤看这件预查过、且取得后没加工过。两栏各自判断",
		"off": "不在装备区", "unchecked": "本趟没预查", "cat": "所选类别没有生效的词条", "proc": "取得后加工过", "over": "超过四件",
		"sample": "没有这个样本", "no_undo": "没有可撤回的",
	},
	"en": {
		"goal": "Swap in the same-named sword: opening shield 9+, weapon direct damage +6%+, the new sword counted in both",
		"no_goal": "Practice only, no goal · opening shield %d · direct damage +%d%%",
		"met": "Done: opening shield %d, direct damage +%d%%, the new sword counted in both",
		"g_shield": "Opening shield %d, goal %d",
		"g_pct": "Direct damage +%d%%, goal +%d%%",
		"g_new": "The numbers are there, but the new sword is not counted in both columns",
		"h_shield": "Opening shield short: a piece that should count does not",
		"h_pct": "Direct damage short: a piece that should count does not",
		"h_new": "The new sword is not counted yet",
		"h_cols": "Opening shield needs the piece prechecked with an affix of the chosen category in force; direct damage needs it prechecked and not processed since it was taken. Each column on its own",
		"off": "not in the equipment area", "unchecked": "not prechecked this trip", "cat": "no affix of the category in force",
		"proc": "processed since taken", "over": "past four",
		"sample": "No such sample", "no_undo": "Nothing to undo",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion
