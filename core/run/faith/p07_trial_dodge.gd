## P07-T22 trial "which two attacks set off the sure dodge": Andreus with 01S4 (feint back), one copy of 借势 (lean),
## 1 dodge stack, stamina 4/10, no hide / see-through / restack cards. Four fixed practice events (input losses are
## after the original defence; three segments make one attack). The player reads the four, may guess which two are
## dodged (only compared, never judged), picks a plain fight or the feint, then reveals step by step or all at once.
## Two copies are built with [method P07AndreusCombosDodge.fresh] (the plain fight as is, and the player's plan) and
## every event goes through [method P07AndreusCombosDodge.foe] on both, with the same id and fixed sample roll.
## The judge reads the receipts only: every qualifying attack ("hit") dodged by the sure dodge, the lean really gave 6
## stamina, 1 stack still left, every event id once with one receipt. Not by key names or total loss.
## Nothing outside the copies changes.
class_name P07TrialDodge
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const PLAN_PLAIN := "plain"
const PLAN_FEINT := "feint"
const START := {"lean": 1, "light": 0, "stamina": 4, "stamina_max": 10}
const GOAL_REGAIN := 6
const GOAL_LAYERS := 1
const ROLL := 99

## The samples: [id, kind, segments, loss, roll]
const BASE: Array = [["A", D.F_DOT, 1, 2, ROLL], ["B", D.F_HIT, 3, 9, ROLL], ["C", D.F_UNDODGEABLE, 1, 4, ROLL], ["D", D.F_HIT, 1, 6, ROLL]]
const SAMPLES: Array[String] = ["base", "swap_ab", "c_last", "split_b", "third_4", "third_5", "low_stamina"]
## Samples that are only compared (no pass / fail of the four-step puzzle)
const COMPARE_ONLY: Array[String] = ["split_b", "third_4", "third_5"]
const E_LOSS := 5

## Gaps
const G_NOT_SURE := "not_sure"
const G_REGAIN := "regain"
const G_LAYERS := "layers"
const G_RECORD := "record"

const X_DONE := "done"
const X_NONE := "none"
const X_SAMPLE := "sample"
const X_PLAN := "plan"
const X_GUESS := "guess"

var sample := "base"
var plan := ""
var events: Array = []
var start: Dictionary = {}
var cursor := 0
var plain: Dictionary = {}
var mine: Dictionary = {}
var receipts: Array = []      # [{id, plain, mine}] in order
var guess: Array = []
var verdict: Dictionary = {}
var hint_level := 0
var resends := 0


static func open(which: String = "base") -> P07TrialDodge:
	var t := P07TrialDodge.new()
	t._load(which)
	return t


static func events_of(which: String) -> Array:
	var ev: Array = []
	for row in BASE:
		ev.append(_ev(row))
	match which:
		"swap_ab":
			ev = [ev[1], ev[0], ev[2], ev[3]]
		"c_last":
			ev = [ev[0], ev[1], ev[3], ev[2]]
		"split_b":
			ev = [ev[0], _ev(["B1", D.F_HIT, 1, 3, ROLL]), _ev(["B2", D.F_HIT, 1, 3, ROLL]), _ev(["B3", D.F_HIT, 1, 3, ROLL]), ev[2], ev[3]]
		"third_4":
			ev.append(_ev(["E", D.F_HIT, 1, E_LOSS, 4]))
		"third_5":
			ev.append(_ev(["E", D.F_HIT, 1, E_LOSS, 5]))
	return ev


static func _ev(row: Array) -> Dictionary:
	return {"id": "T22-" + String(row[0]), "name": String(row[0]), "kind": String(row[1]), "segments": int(row[2]), "loss": int(row[3]), "roll": int(row[4])}


static func start_of(which: String) -> Dictionary:
	var o := START.duplicate()
	if which == "low_stamina":
		o["stamina"] = 6
	return o


func _load(which: String) -> void:
	sample = which
	events = events_of(which)
	start = start_of(which)
	guess = []
	plan = ""
	_reset()


func _reset() -> void:
	cursor = 0
	receipts = []
	verdict = {}
	hint_level = 0
	resends = 0
	plain = D.fresh(_opts(PLAN_PLAIN))
	mine = D.fresh(_opts(plan)) if plan != "" else {}


func _opts(p: String) -> Dictionary:
	var o := start.duplicate()
	o["feint"] = p == PLAN_FEINT
	return o


func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "res": {}}


func compare_only() -> bool:
	return sample in COMPARE_ONLY


func done() -> bool:
	return plan != "" and cursor >= events.size()


#region actions
func switch_to(which: String) -> Dictionary:
	if not which in SAMPLES:
		return _no(X_SAMPLE)
	_load(which)
	return {"ok": true, "why": "", "res": {}}


## Pick the plan (a plain fight or the feint). Changing it starts the reveal over; the old conclusion is gone
func choose(p: String) -> Dictionary:
	if not p in [PLAN_PLAIN, PLAN_FEINT]:
		return _no(X_PLAN)
	plan = p
	_reset()
	return {"ok": true, "why": "", "res": {}}


## Guess an event as dodged (at most two); again to take the guess back. Only compared afterwards
func toggle_guess(name: String) -> Dictionary:
	if cursor > 0:
		return _no(X_GUESS)
	if name in guess:
		guess.erase(name)
	elif guess.size() >= 2 or not events.any(func(e): return String(e["name"]) == name):
		return _no(X_GUESS)
	else:
		guess.append(name)
	return {"ok": true, "why": "", "res": {}}


## Reveal the next event on both copies
func step() -> Dictionary:
	if plan == "":
		return _no(X_PLAN)
	if done():
		return _no(X_DONE)
	var ev: Dictionary = events[cursor]
	var q := {"id": String(ev["id"]), "t": cursor + 1, "kind": String(ev["kind"]), "segments": int(ev["segments"]), "loss": int(ev["loss"]), "roll": int(ev["roll"])}
	var a := D.foe(plain, q)
	var b := D.foe(mine, q)
	if not bool(a["ok"]) or not bool(b["ok"]):
		return _no(String(b["why"]) if not bool(b["ok"]) else String(a["why"]))
	plain = a["state"]
	mine = b["state"]
	receipts.append({"id": String(ev["id"]), "name": String(ev["name"]), "plain": a["res"], "mine": b["res"]})
	cursor += 1
	if done():
		verdict = judge()
	return {"ok": true, "why": "", "res": b["res"]}


func run_all() -> Dictionary:
	var last := _no(X_DONE)
	while not done():
		last = step()
		if not bool(last["ok"]):
			break
	return last


## The last event sent again with the same id: the first receipt back, nothing taken or given twice
func resend() -> Dictionary:
	if cursor == 0:
		return _no(X_NONE)
	var ev: Dictionary = events[cursor - 1]
	var q := {"id": String(ev["id"]), "t": cursor, "kind": String(ev["kind"]), "segments": int(ev["segments"]), "loss": int(ev["loss"]), "roll": int(ev["roll"])}
	var b := D.foe(mine, q)
	if bool(b["ok"]):
		mine = b["state"]
		resends += 1
	return b


## One step back: both copies rebuilt from the same start and the prefix replayed (same ids, same rolls)
func back() -> Dictionary:
	if cursor == 0:
		return _no(X_NONE)
	var to := cursor - 1
	_reset()
	while cursor < to:
		step()
	return {"ok": true, "why": "", "res": {}}


func restart() -> void:
	_load(sample)


func next_hint() -> int:
	if done() and not compare_only() and not bool(verdict.get("ok", false)):
		hint_level = mini(2, hint_level + 1)
	return hint_level
#endregion


#region judge
## Judge the player's copy from its receipts
func judge() -> Dictionary:
	var log_v: Array = D.snapshot(mine)
	var gaps: Array = []
	var missed: Array = []
	var ok_rec := log_v.size() == events.size() and receipts.size() == events.size()
	var ids := {}
	var regain := 0
	var sure_n := int(mine["sure"])
	for i in log_v.size():
		var rec: Dictionary = log_v[i]
		var ev: Dictionary = events[i] if i < events.size() else {}
		ok_rec = ok_rec and not ids.has(String(rec["id"])) and not ev.is_empty() and String(rec["id"]) == String(ev["id"])
		ids[String(rec["id"])] = true
		regain += int(rec.get("stamina", 0))
		var src := String(rec["src"])
		if String(rec["kind"]) == D.F_HIT:
			if src != D.SRC_SURE:
				missed.append(String(ev.get("name", rec["id"])))
		elif src != D.SRC_SKIP:
			ok_rec = false
		if src == D.SRC_SURE:
			ok_rec = ok_rec and int(rec["sure_after"]) == int(rec["sure_before"]) - 1
	ok_rec = ok_rec and regain == int(mine["stamina"]) - int(start["stamina"])
	if not ok_rec:
		gaps.append(G_RECORD)
	if not missed.is_empty():
		gaps.append(G_NOT_SURE)
	if regain != GOAL_REGAIN:
		gaps.append(G_REGAIN)
	if int(mine["layers"]) != GOAL_LAYERS:
		gaps.append(G_LAYERS)
	var dodged: Array = receipts.filter(func(r): return bool(r["mine"].get("dodged", false))).map(func(r): return String(r["name"]))
	return {"ok": gaps.is_empty() and not compare_only(), "compare": compare_only(), "gaps": gaps, "missed": missed, "regain": regain,
		"short": GOAL_REGAIN - regain, "layers": int(mine["layers"]), "sure_left": sure_n, "lost": int(mine["lost"]), "lost_plain": int(plain["lost"]),
		"dodged": dodged, "guess": guess.duplicate(), "guess_hit": guess.filter(func(g): return g in dodged).size(), "diff": diff()}


## Where the player's copy and the plain fight differ, event by event
func diff() -> Array:
	var out: Array = []
	for r in receipts:
		var a: Dictionary = r["plain"]
		var b: Dictionary = r["mine"]
		if String(a["src"]) != String(b["src"]) or int(a["loss"]) != int(b["loss"]) or int(a["stamina"]) != int(b["stamina"]) or int(a["layers_after"]) != int(b["layers_after"]):
			out.append({"name": String(r["name"]), "src": [String(a["src"]), String(b["src"])], "loss": [int(a["loss"]), int(b["loss"])],
				"stamina": [int(a["stamina"]), int(b["stamina"])], "layers": [int(a["layers_after"]), int(b["layers_after"])]})
	return out
#endregion


#region text
const TEXT := {
	"title": {"zh": "试闪：哪两次来袭能触发必闪", "en": "Trial: which two attacks set off the sure dodge"},
	"goal": {"zh": "两次合格来袭都靠必闪避开，借势实回 6 耐力，仍有 1 层闪避", "en": "Dodge both qualifying attacks with the sure dodge, really regain 6 stamina from Lean, still keep 1 dodge stack"},
	"start": {"zh": "安德烈乌斯 · 借势 1 份 · 闪避 1 层 · 耐力 %d/%d", "en": "Andreus · Lean x1 · 1 dodge stack · stamina %d/%d"},
	"k_" + D.F_HIT: {"zh": "可闪", "en": "dodgeable"},
	"k_" + D.F_UNDODGEABLE: {"zh": "明确不可闪", "en": "cannot be dodged"},
	"k_" + D.F_DOT: {"zh": "独立持续", "en": "separate over-time"},
	"ev": {"zh": "%s · %s · %d 段 · 可能损失 %d", "en": "%s · %s · %d segment(s) · may lose %d"},
	"plain": {"zh": "普通开战", "en": "Plain fight"},
	"feint": {"zh": "佯退", "en": "Feint back"},
	"rcpt": {"zh": "%s：%s，扣 %d，回耐力 %d，层数 %d → %d，必闪余 %d", "en": "%s: %s, lost %d, stamina +%d, stacks %d → %d, sure dodges left %d"},
	"pass": {"zh": "达成", "en": "Done"},
	"fail": {"zh": "未达成", "en": "Not yet"},
	"compare": {"zh": "对照样本（不判达成）", "en": "Comparison sample (not judged)"},
	"sum": {"zh": "本方案扣 %d，普通开战扣 %d；借势实回 %d；剩 %d 层", "en": "This plan lost %d, the plain fight %d; Lean regained %d; %d stack(s) left"},
	"guess": {"zh": "你猜中 %d / %d", "en": "Your guess: %d of %d right"},
	"h_not_sure": {"zh": "%s 没有靠必闪避开", "en": "%s was not dodged by the sure dodge"},
	"h_regain": {"zh": "借势实回 %d，比 6 少 %d", "en": "Lean regained %d, %d short of 6"},
	"h_layers": {"zh": "最后剩 %d 层，要留 1 层", "en": "%d stack(s) left at the end; 1 should be left"},
	"h_record": {"zh": "回执对不上，这次不算", "en": "The receipts do not add up; this one does not count"},
	"h2_one": {"zh": "必闪按独立出手算：三段合成的一次出手只耗一次必闪", "en": "The sure dodge counts separate attacks: three segments of one attack use one sure dodge"},
	"h2_skip": {"zh": "独立持续和明确不可闪的不判定、不耗必闪", "en": "Separate over-time damage and attacks that cannot be dodged are not judged and use no sure dodge"},
	"h2_cap": {"zh": "借势每次闪过回 3，回到耐力上限为止，超出不算", "en": "Lean gives 3 per dodge, up to the stamina cap; anything over is lost"},
	"x_done": {"zh": "已经走完，退一步或重开", "en": "All revealed: step back or start over"},
	"x_none": {"zh": "还没有可退或重发的一步", "en": "No step to undo or resend yet"},
	"x_plan": {"zh": "先选普通开战或佯退", "en": "Pick a plain fight or the feint first"},
	"x_guess": {"zh": "最多猜两条，揭晓后不能改", "en": "Guess at most two, and not after the reveal starts"},
	"s_base": {"zh": "原题", "en": "Puzzle"},
	"s_swap_ab": {"zh": "A、B 对调", "en": "A and B swapped"},
	"s_c_last": {"zh": "C 放最后", "en": "C last"},
	"s_split_b": {"zh": "B 拆成三次", "en": "B split in three"},
	"s_third_4": {"zh": "追加 E（取样 4）", "en": "Add E (sample 4)"},
	"s_third_5": {"zh": "追加 E（取样 5）", "en": "Add E (sample 5)"},
	"s_low_stamina": {"zh": "起手耐力 6/10", "en": "Start at 6/10 stamina"},
}


static func text(key: String, lang: String = "zh") -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(lang, row.get("zh", key)))


static func event_line(ev: Dictionary, lang: String = "zh") -> String:
	return text("ev", lang) % [String(ev["name"]), text("k_" + String(ev["kind"]), lang), int(ev["segments"]), int(ev["loss"])]


static func receipt_line(r: Dictionary, lang: String = "zh") -> String:
	var b: Dictionary = r["mine"]
	return text("rcpt", lang) % [String(r["name"]), D.text(String(b["src"]), lang), int(b["loss"]), int(b["stamina"]), int(b["layers_before"]),
		int(b["layers_after"]), int(b["sure_after"])]


static func hint_lines(v: Dictionary, lang: String = "zh") -> Array[String]:
	var out: Array[String] = []
	for g in v.get("gaps", []):
		match String(g):
			G_NOT_SURE:
				for n in v["missed"]:
					out.append(text("h_not_sure", lang) % String(n))
			G_REGAIN:
				out.append(text("h_regain", lang) % [int(v["regain"]), int(v["short"])])
			G_LAYERS:
				out.append(text("h_layers", lang) % int(v["layers"]))
			_:
				out.append(text("h_record", lang))
	return out


static func deep_lines(_v: Dictionary, lang: String = "zh") -> Array[String]:
	return [text("h2_one", lang), text("h2_skip", lang), text("h2_cap", lang)]
#endregion
