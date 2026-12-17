## P07-T25 trial "get the dodge stacks back before the attack lands": Andreus with three copies of the rat card (shown as
## 游走, the module's own wording), 1 stack, no hide, no sure dodge. Fixed practice events, time in tenths of a second,
## no battle clock. The first wave is played for the player: three paid own attacks with two weapons in turn at 0, 5,
## 10 (the second misses, the third has three segments) refill 1 → 4 stacks and start the cooldown to 40; the
## dodgeable attack at 15 (sample 0) is dodged at 20%, 2 stacks left. From that same snapshot the player picks the
## next wave: "attack now" (39, 45, 50) or "wait 0.1 s" (40, 45, 50), then steps through it; the dodgeable attack at
## 51 (sample 20, would lose 6) ends it.
## Every event goes through [method P07AndreusCombosDodge.mine] / [method P07AndreusCombosDodge.foe] with its own id
## (segments ride on the same event); the rate is read with [method P07AndreusCombosDodge.chance].
## The judge reads only the second refill's record and the last dodge receipt. Nothing outside the copy changes.
class_name P07TrialRestack
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const ROUTE_NOW := "now"
const ROUTE_WAIT := "wait"
const LOSS := 6
const LAST_T := 51
## Samples: base (the puzzle), roll9 (the last sample 9), rat1 (one copy), near8 (start 7 stacks), four (four
## refills in a row). The last three are only compared
const SAMPLES: Array[String] = ["base", "roll9", "rat1", "near8", "four"]
const COMPARE_ONLY: Array[String] = ["rat1", "near8", "four"]
## What the first attack of the "wait" wave can be (A2): a paid hit, a paid miss, unpaid, a call, an extra, a counter
const VARIANTS: Array[String] = ["paid", "miss", "unpaid", D.M_CALL, D.M_EXTRA, D.M_COUNTER]

const G_SECOND := "second"
const G_LAST := "last"
const G_RECORD := "record"

const X_ROUTE := "route"
const X_DONE := "done"
const X_NONE := "none"
const X_SAMPLE := "sample"
const X_VARIANT := "variant"

var sample := "base"
var route := ""
var variant := "paid"
var goal_shown := true
var events: Array = []
var cursor := 0
var state: Dictionary = {}
var receipts: Array = []
var verdict: Dictionary = {}
var hint_level := 0
var tries := 0


static func open(which: String = "base") -> P07TrialRestack:
	var t := P07TrialRestack.new()
	t._load(which)
	return t


static func opts_of(which: String) -> Dictionary:
	match which:
		"rat1":
			return {"rat": 1}
		"near8":
			return {"rat": 3, "light": 6}
	return {"rat": 3}


static func _me(id: String, t: int, weapon: int, hit: bool = true, segments: int = 1, kind: String = D.M_OWN, paid: bool = true) -> Dictionary:
	return {"side": "me", "id": "T25-" + id, "name": id, "t": t, "weapon": weapon, "hit": hit, "segments": segments, "kind": kind, "paid": paid}


static func _foe(id: String, t: int, roll: int) -> Dictionary:
	return {"side": "foe", "id": "T25-" + id, "name": id, "t": t, "kind": D.F_HIT, "segments": 1, "loss": LOSS, "roll": roll}


## The first wave and the attack at 15 (played for the player)
static func first_wave() -> Array:
	return [_me("w0", 0, 1), _me("w5", 5, 2, false), _me("w10", 10, 1, true, 3), _foe("f15", 15, 0)]


## The second wave for [param r]; [param v] changes the first attack of the "wait" wave
static func wave(r: String, v: String = "paid") -> Array:
	var first := _me("w39", 39, 2)
	if r == ROUTE_WAIT:
		match v:
			"miss":
				first = _me("w40", 40, 2, false)
			"unpaid":
				first = _me("w40", 40, 2, true, 1, D.M_OWN, false)
			D.M_CALL, D.M_EXTRA, D.M_COUNTER:
				first = _me("w40", 40, 2, true, 1, v)
			_:
				first = _me("w40", 40, 2)
	return [first, _me("w45", 45, 1), _me("w50", 50, 2)]


static func last_roll(which: String) -> int:
	return 9 if which == "roll9" else 20


func _load(which: String) -> void:
	sample = which
	route = ""
	variant = "paid"
	tries = 0
	_rebuild()


## From the very start: the first wave is replayed, then the chosen wave (if any) waits for the steps
func _rebuild() -> void:
	state = D.fresh(opts_of(sample))
	receipts = []
	verdict = {}
	hint_level = 0
	events = first_wave()
	cursor = 0
	while cursor < events.size():
		_send(events[cursor])
		cursor += 1
	if sample == "four":
		route = ROUTE_WAIT
		for e in [_me("w40", 40, 2), _me("w45", 45, 1), _me("w50", 50, 2), _me("w80", 80, 1), _me("w85", 85, 2), _me("w90", 90, 1),
				_me("w120", 120, 2), _me("w125", 125, 1), _me("w130", 130, 2)]:
			events.append(e)
	elif route != "":
		events.append_array(wave(route, variant))
		events.append(_foe("f51", LAST_T, last_roll(sample)))


func _send(ev: Dictionary) -> Dictionary:
	var r := D.mine(state, ev) if String(ev["side"]) == "me" else D.foe(state, ev)
	if bool(r["ok"]):
		state = r["state"]
		if not bool(r["res"].get("replay", false)):
			receipts.append({"ev": ev.duplicate(), "res": r["res"], "chance_after": D.chance(state), "cool": int(state["rat_cool"]), "count": int(state["rat_count"])})
	return r


func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "res": {}}


func compare_only() -> bool:
	return sample in COMPARE_ONLY


func first_n() -> int:
	return first_wave().size()


func done() -> bool:
	return route != "" and cursor >= events.size()


#region actions
func choose(r: String) -> Dictionary:
	if sample == "four":
		return _no(X_ROUTE)
	if not r in [ROUTE_NOW, ROUTE_WAIT]:
		return _no(X_ROUTE)
	route = r
	_rebuild()
	return {"ok": true, "why": "", "res": {}}


## Take the choice back: back to the snapshot after 15
func undo() -> Dictionary:
	if route == "" or sample == "four":
		return _no(X_NONE)
	route = ""
	_rebuild()
	return {"ok": true, "why": "", "res": {}}


func set_variant(v: String) -> Dictionary:
	if not v in VARIANTS:
		return _no(X_VARIANT)
	variant = v
	_rebuild()
	return {"ok": true, "why": "", "res": {}}


func step() -> Dictionary:
	if route == "":
		return _no(X_ROUTE)
	if done():
		return _no(X_DONE)
	var r := _send(events[cursor])
	if bool(r["ok"]):
		cursor += 1
		if done():
			verdict = judge()
	return r


func run_all() -> Dictionary:
	var last := _no(X_DONE)
	while not done():
		last = step()
		if not bool(last["ok"]):
			break
	return last


## The last sent attack again with the same id: its first receipt back, nothing changes
func resend() -> Dictionary:
	if cursor <= 0:
		return _no(X_NONE)
	return _send(events[cursor - 1])


## The same choice again from the snapshot after 15 (the three attacks of the last try are not carried over)
func retry() -> void:
	tries += 1
	_rebuild()


func restart() -> void:
	_load(sample)


func switch_to(which: String) -> Dictionary:
	if not which in SAMPLES:
		return _no(X_SAMPLE)
	_load(which)
	return {"ok": true, "why": "", "res": {}}


func toggle_goal() -> void:
	goal_shown = not goal_shown


func next_hint() -> int:
	if done() and goal_shown and not compare_only() and not bool(verdict.get("ok", false)):
		hint_level = mini(2, hint_level + 1)
	return hint_level
#endregion


#region judge
func judge() -> Dictionary:
	var log_v: Array = D.snapshot(state)
	var gaps: Array = []
	var ok_rec := log_v.size() == receipts.size() and receipts.size() == events.size()
	var ids := {}
	var fired: Array = []
	var missed: Array = []
	for i in log_v.size():
		var rec: Dictionary = log_v[i]
		ok_rec = ok_rec and not ids.has(String(rec["id"])) and i < events.size() and String(rec["id"]) == String(events[i]["id"])
		ids[String(rec["id"])] = true
		if String(rec["side"]) == "me":
			if bool(rec["rat_fired"]):
				fired.append(String(events[i]["name"]))
			if i >= first_n() and not bool(rec["counted"]):
				missed.append(String(events[i]["name"]))
	ok_rec = ok_rec and fired.size() == int(state["rat_fired"])
	var last: Dictionary = log_v[log_v.size() - 1] if not log_v.is_empty() else {}
	var last_ok := not last.is_empty() and String(last["side"]) == "foe" and bool(last.get("dodged", false))
	if not ok_rec:
		gaps.append(G_RECORD)
	if fired.size() < 2:
		gaps.append(G_SECOND)
	if not compare_only() and not last_ok and sample != "four":
		gaps.append(G_LAST)
	return {"ok": gaps.is_empty() and not compare_only(), "compare": compare_only(), "gaps": gaps, "fired": fired, "missed": missed,
		"layers": int(state["layers"]), "last": last, "cool_end": _first_cool_end()}


## Where the first refill's cooldown ends (40 on the puzzle)
func _first_cool_end() -> int:
	for r in receipts:
		if bool(r["res"].get("rat_fired", false)):
			return int(r["res"]["t"]) + D.RAT_COOL
	return -1
#endregion


#region text
const TEXT := {
	"title": {"zh": "试补层：赶在来袭前补回闪避", "en": "Trial: get the dodge back before the attack"},
	"goal": {"zh": "第二次补层，并闪过 5.1 秒的那次攻击", "en": "Refill a second time and dodge the attack at 5.1 s"},
	"start": {"zh": "安德烈乌斯 · 游走 %d 份 · 开场 %d 层 · 无常驻、无必闪", "en": "Andreus · Wander x%d · %d stack(s) at the start · no hide, no sure dodge"},
	"now": {"zh": "立即出手", "en": "Attack now"},
	"wait": {"zh": "等 0.1 秒", "en": "Wait 0.1 s"},
	"me": {"zh": "%s 秒 · 武器 %d · %s%s", "en": "%s s · weapon %d · %s%s"},
	"me_hit": {"zh": "命中", "en": "hit"},
	"me_miss": {"zh": "落空", "en": "missed"},
	"segs": {"zh": " · %d 段", "en": " · %d segments"},
	"foe": {"zh": "%s 秒 · 敌方可闪来袭", "en": "%s s · dodgeable enemy attack"},
	"r_me": {"zh": "计数 %d/3 · %d 层", "en": "count %d/3 · %d stack(s)"},
	"r_cool": {"zh": " · 冷却还剩 %s 秒", "en": " · cooldown left %s s"},
	"r_fired": {"zh": "补层！%d → %d 层，冷却到 %s 秒", "en": "Refill! %d → %d stacks, cooldown until %s s"},
	"r_foe": {"zh": "闪避率 %d%%", "en": "Dodge %d%%"},
	"r_foe_done": {"zh": "闪避率 %d%% · 取样 %d · %s · 扣 %d · %d → %d 层", "en": "Dodge %d%% · sample %d · %s · lost %d · %d → %d stacks"},
	"why_cool": {"zh": "在冷却里，不计数（冷却到 %s 秒）", "en": "In the cooldown, not counted (until %s s)"},
	"why_kind": {"zh": "不是已付费的自主出手，不计数", "en": "Not a paid own attack, not counted"},
	"pass": {"zh": "达成", "en": "Done"},
	"fail": {"zh": "未达成", "en": "Not yet"},
	"compare": {"zh": "对照样本（不判达成）", "en": "Comparison sample (not judged)"},
	"free": {"zh": "自由演练（目标已隐藏）", "en": "Free practice (goal hidden)"},
	"sum": {"zh": "补层 %d 次，最后剩 %d 层", "en": "%d refill(s), %d stack(s) left"},
	"h_missed": {"zh": "%s 秒那一击没计数", "en": "The attack at %s s was not counted"},
	"h_second": {"zh": "没有第二次补层", "en": "No second refill"},
	"h_last": {"zh": "5.1 秒的攻击没闪过", "en": "The attack at 5.1 s was not dodged"},
	"h_record": {"zh": "回执对不上，这次不算", "en": "The receipts do not add up; this one does not count"},
	"h2_cool": {"zh": "对照冷却终点：第一次补层后冷却到 %s 秒，这之前的出手不计数", "en": "Check the cooldown's end: after the first refill it runs until %s s; attacks before that are not counted"},
	"h2_rate": {"zh": "层数越多闪避率越高：每层 5%，补层后再迎来袭", "en": "More stacks, a higher rate: 5% each; refill before the attack lands"},
	"x_route": {"zh": "先选立即出手或等 0.1 秒", "en": "Pick attack now or wait 0.1 s first"},
	"x_done": {"zh": "已经走完，撤销、重试或重开", "en": "All played: undo, retry or start over"},
	"x_none": {"zh": "还没有可撤销或重发的", "en": "Nothing to undo or resend yet"},
	"x_sample": {"zh": "没有这个样本", "en": "No such sample"},
	"x_variant": {"zh": "没有这种出手", "en": "No such attack"},
	"s_base": {"zh": "原题", "en": "Puzzle"},
	"s_roll9": {"zh": "最后取样 9", "en": "Last sample 9"},
	"s_rat1": {"zh": "游走 1 份", "en": "Wander x1"},
	"s_near8": {"zh": "接近八层", "en": "Near 8 stacks"},
	"s_four": {"zh": "连续四次补层", "en": "Four refills in a row"},
	"v_paid": {"zh": "实付命中", "en": "paid hit"},
	"v_miss": {"zh": "实付落空", "en": "paid miss"},
	"v_unpaid": {"zh": "未支付", "en": "unpaid"},
	"v_" + D.M_CALL: {"zh": "调用", "en": "called"},
	"v_" + D.M_EXTRA: {"zh": "追加", "en": "extra"},
	"v_" + D.M_COUNTER: {"zh": "反击", "en": "counter"},
}


static func text(key: String, lang: String = "zh") -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(lang, row.get("zh", key)))


static func sec(t: int) -> String:
	return "%.1f" % (t / 10.0)


## An event as the player reads it before it is played
static func event_line(ev: Dictionary, lang: String = "zh") -> String:
	if String(ev["side"]) == "foe":
		return text("foe", lang) % sec(int(ev["t"]))
	var what := text("me_hit" if bool(ev["hit"]) else "me_miss", lang)
	if String(ev["kind"]) != D.M_OWN or not bool(ev["paid"]):
		what = text("v_" + (String(ev["kind"]) if String(ev["kind"]) != D.M_OWN else "unpaid"), lang)
	var segs := text("segs", lang) % int(ev["segments"]) if int(ev["segments"]) > 1 else ""
	return text("me", lang) % [sec(int(ev["t"])), int(ev["weapon"]), what, segs]


## A receipt; [param settled]: the end was reached (the sample and the reason for a miss are shown only then)
static func receipt_line(r: Dictionary, settled: bool, lang: String = "zh") -> String:
	var ev: Dictionary = r["ev"]
	var res: Dictionary = r["res"]
	if String(ev["side"]) == "foe":
		if not settled:
			return text("r_foe", lang) % int(res["pct"])
		return text("r_foe_done", lang) % [int(res["pct"]), int(res["roll"]), D.text(String(res["src"]), lang), int(res["loss"]), int(res["layers_before"]), int(res["layers_after"])]
	if bool(res["rat_fired"]):
		return text("r_fired", lang) % [int(res["layers_before"]), int(res["layers_after"]), sec(int(r["cool"]))]
	var left := maxi(0, int(r["cool"]) - int(ev["t"]))
	var line := text("r_me", lang) % [int(r["count"]), int(res["layers_after"])]
	if left > 0:
		line += text("r_cool", lang) % sec(left)
	if settled and not bool(res["counted"]):
		var own_paid := String(ev["kind"]) == D.M_OWN and bool(ev["paid"])
		line += " · " + (text("why_cool", lang) % sec(int(r["cool"])) if own_paid else text("why_kind", lang))
	return line


static func hint_lines(v: Dictionary, lang: String = "zh") -> Array[String]:
	var out: Array[String] = []
	for g in v.get("gaps", []):
		match String(g):
			G_SECOND:
				for n in v["missed"]:
					out.append(text("h_missed", lang) % sec(int(String(n).substr(1))))
				if (v["missed"] as Array).is_empty():
					out.append(text("h_second", lang))
			G_LAST:
				out.append(text("h_last", lang))
			_:
				out.append(text("h_record", lang))
	return out


static func deep_lines(v: Dictionary, lang: String = "zh") -> Array[String]:
	return [text("h2_cool", lang) % sec(int(v.get("cool_end", 40))), text("h2_rate", lang)]
#endregion
