## MOD-02 A1: the bag's plan for the faith tactics that take a pre-fight choice, as a pure decision. Two abilities:
## the Sun's "carry the light" (a weapon instance receives it) and the Hunt's "split the mark" (main and second mark
## preferences). The player keeps intents in the bag; when a fight shows up, each ability is resolved from what is
## visible then: an explicit override for this fight first, then a valid bag intent, then the original rule.
##
## Nothing here spends, submits or locks anything: the result says what the host may submit through the module's own
## entry ([method P07SunRun.submit] / [method P07HuntRun.submit]) and why not otherwise. No hidden information or later
## battle report is read: the facts are what [method facts_of] takes from [method P07SunRun.receivers],
## [method P07HuntRun.plan] and the pending battle's key. Without a pending battle only the intent is kept; no battle id
## is invented.
##
## facts: {"battle": key or "", "sun": {"on": unlocked this trip, "why": the fight's own refusal ("" = can),
##   "rows": [{uid, id, name, why}]}, "hunt": {"on", "reason", "rec", "mains": [mark], "options": {mark: [mark]}}}
## intents: {"sun": {"uid", "id", "name"} | {}, "hunt": {"mains": [mark by preference], "seconds": [mark by preference]} | {}}
## override (this fight only): {"battle": key, "sun": {"uid"} | {"off": true}, "hunt": {"main", "second"} | {"off": true}}
## A resolved row: {"ability", "use", "value", "why", "source", "battle", "cost"}; cost is always 0 (nothing is paid).
class_name P07BagPlan
extends RefCounted

const SUN := "sun"
const HUNT := "hunt"
const ABILITIES: Array[String] = [SUN, HUNT]

## Where a resolved value came from
const SRC_OVERRIDE := "override"   # set for this fight
const SRC_BAG := "bag"             # the bag's intent
const SRC_RULE := "rule"           # the original rule (no carry / the usual dismantle)

## Why an intent or override is not used (besides the modules' own reasons, passed through)
const W_OK := ""
const W_LOCKED := "locked"          # the ability is not active this trip (not accepted, faith changed)
const W_NO_BATTLE := "no_battle"    # no fight to resolve against: the intent is kept only
const W_NONE := "none"              # nothing chosen: the original rule
const W_GONE := "gone"              # the chosen weapon instance is not in the bag any more
const W_NO_MARK := "no_mark"        # none of the preferred marks is on this foe
const W_SAME := "same"              # the second mark is the main one
const W_OFF := "off"                # switched off for this fight
const W_STALE := "stale"            # an override for another fight


#region intents (the bag's editing: pure, every call returns a new dictionary)
static func empty_intents() -> Dictionary:
	return {SUN: {}, HUNT: {}}


static func set_sun(intents: Dictionary, uid: int, id: String = "", name: String = "") -> Dictionary:
	var out := intents.duplicate(true)
	out[SUN] = {"uid": uid, "id": id, "name": name} if uid > 0 else {}
	return out


## [param mains] / [param seconds]: marks by preference, duplicates and unknown marks dropped
static func set_hunt(intents: Dictionary, mains: Array, seconds: Array) -> Dictionary:
	var out := intents.duplicate(true)
	var m := _marks(mains)
	var s := _marks(seconds)
	out[HUNT] = {} if m.is_empty() and s.is_empty() else {"mains": m, "seconds": s}
	return out


static func clear(intents: Dictionary, ability: String = "") -> Dictionary:
	var out := intents.duplicate(true)
	for a in ABILITIES:
		if ability == "" or ability == a:
			out[a] = {}
	return out


static func _marks(list: Array) -> Array:
	var out: Array = []
	for m in list:
		var k := String(m)
		if StringName(k) in HuntDismantle.MARKS and k != String(HuntDismantle.EXPOSED) and not out.has(k):
			out.append(k)
	return out


## Read back from a saved form: only these keys and types; anything broken = no intent
static func intents_of(raw: Variant) -> Dictionary:
	var out := empty_intents()
	if not raw is Dictionary:
		return out
	var d := raw as Dictionary
	var sun: Variant = d.get(SUN, {})
	if sun is Dictionary and int((sun as Dictionary).get("uid", 0)) > 0:
		out = set_sun(out, int(sun["uid"]), String((sun as Dictionary).get("id", "")), String((sun as Dictionary).get("name", "")))
	var hunt: Variant = d.get(HUNT, {})
	if hunt is Dictionary and (hunt as Dictionary).get("mains", []) is Array and (hunt as Dictionary).get("seconds", []) is Array:
		out = set_hunt(out, (hunt as Dictionary).get("mains", []), (hunt as Dictionary).get("seconds", []))
	return out
#endregion


#region resolving
static func _row(ability: String, battle: String) -> Dictionary:
	return {"ability": ability, "use": false, "value": {}, "why": W_NONE, "source": SRC_RULE, "battle": battle, "cost": 0}


## A1: each ability's plan from the bag's intents alone (no override)
static func evaluate(facts: Dictionary, intents: Dictionary) -> Array:
	return resolve(facts, intents, {})


## A2: each ability resolved for the fight in [param facts]: this fight's override, then the bag's valid intent, then
## the original rule. An override bound to another fight is ignored (W_STALE noted on the row).
static func resolve(facts: Dictionary, intents: Dictionary, override: Dictionary) -> Array:
	var battle := String(facts.get("battle", ""))
	var ov := override if not override.is_empty() and String(override.get("battle", "")) == battle and battle != "" else {}
	var stale := not override.is_empty() and ov.is_empty()
	var out: Array = []
	for a in ABILITIES:
		var r := _resolve_one(a, facts, intents.get(a, {}), ov.get(a, {}), battle)
		if stale and (override.get(a, {}) as Dictionary).size() > 0:
			r["stale"] = true
		out.append(r)
	return out


static func row_of(rows: Array, ability: String) -> Dictionary:
	for r in rows:
		if String(r["ability"]) == ability:
			return r
	return {}


static func _resolve_one(a: String, facts: Dictionary, intent: Dictionary, ov: Dictionary, battle: String) -> Dictionary:
	var r := _row(a, battle)
	var f: Dictionary = facts.get(a, {})
	if not bool(f.get("on", false)):
		r["why"] = W_LOCKED
		r["kept"] = not intent.is_empty()
		return r
	if battle == "":
		r["why"] = W_NO_BATTLE
		r["kept"] = not intent.is_empty()
		return r
	if not ov.is_empty():
		if bool(ov.get("off", false)):
			r["why"] = W_OFF
			r["source"] = SRC_OVERRIDE
			return r
		var o := _check(a, f, ov)
		if String(o["why"]) == W_OK:
			r["use"] = true
			r["value"] = o["value"]
			r["why"] = W_OK
			r["source"] = SRC_OVERRIDE
			return r
		r["override_why"] = o["why"]     # an override that no longer holds falls to the bag, then the rule
	if intent.is_empty():
		return r
	var b := _check(a, f, intent)
	if String(b["why"]) == W_OK:
		r["use"] = true
		r["value"] = b["value"]
		r["why"] = W_OK
		r["source"] = SRC_BAG
	else:
		r["why"] = b["why"]
	return r


## {why, value} of one choice against the visible facts
static func _check(a: String, f: Dictionary, choice: Dictionary) -> Dictionary:
	if a == SUN:
		return _check_sun(f, choice)
	return _check_hunt(f, choice)


static func _check_sun(f: Dictionary, choice: Dictionary) -> Dictionary:
	var uid := int(choice.get("uid", 0))
	if uid <= 0:
		return {"why": W_NONE, "value": {}}
	if String(f.get("why", "")) != "":
		return {"why": String(f["why"]), "value": {}}
	for row in f.get("rows", []):
		if int(row["uid"]) == uid:
			if String(row["why"]) != "":
				return {"why": String(row["why"]), "value": {}}
			return {"why": W_OK, "value": {"uid": uid, "name": String(row.get("name", ""))}}
	return {"why": W_GONE, "value": {}}


## Hunt: the first preferred main the foe has (none preferred = the original recommendation), then the first preferred
## second mark the foe has besides that main. An override names one main and one second.
static func _check_hunt(f: Dictionary, choice: Dictionary) -> Dictionary:
	var reason := String(f.get("reason", ""))
	if reason != P07HuntRun.REASON_OK and reason != P07HuntRun.REASON_SAME:
		return {"why": reason if reason != "" else W_NO_MARK, "value": {}}
	var mains: Array = f.get("mains", [])
	var opts: Dictionary = f.get("options", {})
	var want_mains: Array = [String(choice["main"])] if choice.has("main") else choice.get("mains", [])
	var want_seconds: Array = [String(choice["second"])] if choice.has("second") else choice.get("seconds", [])
	if want_seconds.is_empty():
		return {"why": W_NONE, "value": {}}
	var main := String(f.get("rec", ""))
	if not want_mains.is_empty():
		main = ""
		for m in want_mains:
			if mains.has(String(m)):
				main = String(m)
				break
		if main == "":
			return {"why": W_NO_MARK, "value": {}}
	var free: Array = opts.get(main, [])
	for s in want_seconds:
		var k := String(s)
		if k == main:
			if choice.has("second"):
				return {"why": W_SAME, "value": {}}
			continue
		if free.has(k):
			return {"why": W_OK, "value": {"main": main, "second": k}}
	return {"why": W_NO_MARK, "value": {}}
#endregion


#region facts (read-only, from a run)
## The facts of [param run] now: the pending battle's key, the Sun's receivers and the Hunt's marks. Compiles previews
## only (no fight, no random draw); never writes the run.
static func facts_of(run: RunState) -> Dictionary:
	var out := {"battle": "", SUN: {"on": false, "why": "", "rows": []}, HUNT: {"on": false, "reason": "", "rec": "", "mains": [], "options": {}}}
	if run == null:
		return out
	out["battle"] = P07SunRun.pending_key(run)
	if P07SunRun.active(run):
		var r := P07SunRun.receivers(run)
		var rows: Array = []
		for row in r["rows"]:
			var it := run.board.get_item(int(row["uid"])) if run.board != null else null
			rows.append({"uid": int(row["uid"]), "id": String(it.def.id) if it != null and it.def != null else "", "name": String(row["name"]),
				"why": String(row["why"])})
		out[SUN] = {"on": true, "why": String(r["why"]), "rows": rows}
	if P07HuntRun.active(run):
		out[HUNT] = hunt_facts(P07HuntRun.foe_of(run))
		out[HUNT]["on"] = true
	return out


## The Hunt's part of the facts for [param foe] (null = no fight)
static func hunt_facts(foe: CombatantRuntime) -> Dictionary:
	var p := P07HuntRun.plan(foe)
	var opts := {}
	for m in p["mains"]:
		opts[String(m)] = P07HuntRun.plan(foe, "", 3, 6, String(m))["options"].duplicate()
	return {"on": true, "reason": String(p["reason"]), "rec": String(p["main"]), "mains": (p["mains"] as Array).duplicate(), "options": opts}


## What the host would submit for a resolved row (never called here): {"sun": uid} / {"hunt": [second, main]} / {}
static func submit_args(row: Dictionary) -> Dictionary:
	if not bool(row.get("use", false)):
		return {}
	var v: Dictionary = row["value"]
	if String(row["ability"]) == SUN:
		return {SUN: int(v["uid"])}
	return {HUNT: [String(v["second"]), String(v["main"])]}
#endregion


#region text
const TEXT := {
	"zh": {
		SUN: "日神 · 借明", HUNT: "狩猎 · 分标",
		SRC_OVERRIDE: "本场改过", SRC_BAG: "背包预设", SRC_RULE: "原规则",
		W_LOCKED: "本趟没有这项能力，预设先留着", W_NO_BATTLE: "还没遇敌：只记下预设", W_NONE: "没有指定，照原规则",
		W_GONE: "指定的那件武器不在背包里了，照原规则", W_NO_MARK: "这名对手没有偏好的本领，照原规则",
		W_SAME: "副目标不能和主目标相同，照原规则", W_OFF: "本场不用，照原规则", W_STALE: "上一场的改动不算这一场",
		"use_sun": "%s 接收借明", "use_hunt": "主目标%s，第二档改拆%s", "fallback": "%s：%s",
	},
	"en": {
		SUN: "Sun · Carry the Light", HUNT: "Hunt · Split the Mark",
		SRC_OVERRIDE: "Changed for this fight", SRC_BAG: "Bag plan", SRC_RULE: "Usual rule",
		W_LOCKED: "Not available this run; the plan is kept", W_NO_BATTLE: "No foe yet: the plan is only kept", W_NONE: "Nothing chosen; usual rule",
		W_GONE: "The chosen weapon is no longer in the bag; usual rule", W_NO_MARK: "This foe has none of the preferred abilities; usual rule",
		W_SAME: "The second mark can't be the main one; usual rule", W_OFF: "Off for this fight; usual rule", W_STALE: "A change for the last fight doesn't count here",
		"use_sun": "%s receives the light", "use_hunt": "Main mark %s; stage 2 takes apart %s", "fallback": "%s: %s",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, (TEXT["zh"] as Dictionary).get(key, key)))


static func mark_name(m: String) -> String:
	return UiText.t("hunt.mark_" + m)


## A row's line: what is used, or why the original rule stays (module reasons through their own words)
static func line(row: Dictionary, lang: String = "zh") -> String:
	var a := String(row["ability"])
	if bool(row["use"]):
		var v: Dictionary = row["value"]
		if a == SUN:
			return text("use_sun", lang) % String(v["name"])
		return text("use_hunt", lang) % [mark_name(String(v["main"])), mark_name(String(v["second"]))]
	var why := String(row["why"])
	if TEXT["zh"].has(why):
		return text(why, lang)
	# The modules' own reasons, in their own words (they follow UiText.lang)
	if a == SUN:
		return P07SunRunText.why_text(why)
	if why in [P07HuntRun.REASON_ONLY_ONE, P07HuntRun.REASON_EXPOSED_ONLY]:
		return P07HuntRun.tx(why)
	return text(W_NO_MARK, lang)
#endregion
