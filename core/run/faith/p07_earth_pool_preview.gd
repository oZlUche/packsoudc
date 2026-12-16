## P07-1H: practice preview of banning ONE earth normal card. Read-only: it answers which drawable
## candidates would change and which stay protected; it never promises a draw.
##
## - [method survey]: the default drawable pools of a run's [LevelModule] (normal pick and qual slot,
##   straight from [method LevelModule.eligible] / [method LevelModule.has_qual_pool]) and one row per
##   earth card: unavailable now (the [method EarthPool.why_not] reason), protected (why) or an option.
## - [method preview]: the same pools on an independent copy of the module with the one card added to
##   its run-removed list, and the set difference. No drawer, weights or guarantees are rewritten.
## - [class Draft]: the window's draft (one card at most): pick / pick again to cancel / replace,
##   restore default, rebind to another sample with re-validation (a stale id is dropped, never moved
##   to another card).
##
## The real module is never written: no draw counter, no removed list, no reroll / ban counts, no
## god state, no share-guard trial slot. The pre-run BAN scope stays [constant EarthPool.BAN_SCOPE].
class_name P07EarthPoolPreview
extends RefCounted

## How many cards one draft may exclude this round (a comparison parameter, not a decided rule)
const LIMIT := 1

#region row states and reasons
const OPTION := "option"            # legal, not needed: may be excluded in the draft
const PROTECTED := "protected"
const UNAVAILABLE := "unavailable"  # not drawable now; reason = EarthPool.why_not

const P_QUAL := "qual"              # key qual card
const P_UPGRADE := "upgrade"        # qual upgrade
const P_PREREQ := "prereq"          # another card still needs it first (needed_by)
const P_GUARANTEED := "guaranteed"  # a taken card guarantees it in every normal pick
const P_FORCED := "forced"          # the next qual is forced to it
const P_REPICK := "repick"          # faith-change repicks still owed
const P_LAST := "last_earth"        # the only earth normal candidate left
const P_SHORT := "short_pool"       # excluding it would show fewer normal choices
#endregion

#region whole-sample notes (why nothing can be excluded)
const N_NOT_EARTH := "not_earth"    # the run does not follow the earth god
const N_NONE := "none_safe"         # every earth card is protected or unavailable
#endregion

#region preview answers
const R_DEFAULT := "default"
const R_PREVIEW := "preview"
const R_UNKNOWN := "unknown"        # no such card in the table (old or mistyped id)
const R_NOT_EARTH_CARD := "not_earth_card"
const R_PROTECTED := "protected"
const R_UNAVAILABLE := "unavailable"
#endregion


## Default pools and one row per earth card. {god, earth, repick, choices, normal, qual, generic,
## rows, options, note}: normal / qual = drawable ids of the next normal pick / qual slot (table
## order); choices = cards shown per normal pick; rows = [{id, group, pool, state, reason, needed_by}].
static func survey(lv: LevelModule) -> Dictionary:
	var r := lv.rules()
	var pools := pools_of(lv)
	var normal: Array[StringName] = pools["normal"]
	var earth_normal: Array[StringName] = []
	for cid in normal:
		if r.god_of(cid) == EarthPool.GOD:
			earth_normal.append(cid)
	var earth := lv.god() == EarthPool.GOD
	var rows: Array[Dictionary] = []
	var options: Array[StringName] = []
	for cid in EarthPool.ids(r):
		var row := {"id": cid, "group": EarthPool.group_of(r, cid), "pool": EarthPool.pool_of(r, cid),
			"state": UNAVAILABLE, "reason": EarthPool.why_not(lv, cid), "needed_by": [] as Array[StringName]}
		if lv.eligible(cid):
			row["state"] = PROTECTED
			row["reason"] = ""
			var why := _protect(lv, cid, normal.size(), earth_normal.size(), row["needed_by"])
			if why == "":
				row["state"] = OPTION
				options.append(cid)
			else:
				row["reason"] = why
		rows.append(row)
	var note := ""
	if not earth:
		note = N_NOT_EARTH
	elif options.is_empty():
		note = N_NONE
	return {"god": lv.god(), "earth": earth, "repick": lv.repicks_left(), "choices": r.choices,
		"normal": normal, "qual": pools["qual"], "generic": pools["generic"], "rows": rows,
		"options": options, "note": note}


## Drawable ids right now: {normal, qual, generic}. normal = the next normal pick's pool (generic +
## this god's base cards); qual = the qual slot's pool (the god's quals, or generic cards when it has
## none). Same filters as [method LevelModule._draw], ids in table order.
static func pools_of(lv: LevelModule) -> Dictionary:
	var r := lv.rules()
	var normal: Array[StringName] = []
	var quals: Array[StringName] = []
	var generic: Array[StringName] = []
	for cid in r.card_ids():
		if not lv.eligible(cid):
			continue
		if r.is_qual(cid):
			quals.append(cid)
			continue
		normal.append(cid)
		if r.god_of(cid) == &"":
			generic.append(cid)
	return {"normal": normal, "qual": quals if lv.has_qual_pool() else generic.duplicate(), "generic": generic}


## The pools with [param ban] excluded, on an independent copy. {reason (R_*), ban, before, after,
## gone, added, qual_before, qual_after, shown_before, shown_after, why}: shown = cards one normal
## pick shows (min of choices and pool size). Rejected or empty ban: after == before.
static func preview(lv: LevelModule, ban: StringName) -> Dictionary:
	var s := survey(lv)
	var before: Array[StringName] = s["normal"]
	var out := {"reason": R_DEFAULT, "ban": ban, "why": "", "before": before, "after": before.duplicate(),
		"gone": [] as Array[StringName], "added": [] as Array[StringName],
		"qual_before": s["qual"], "qual_after": (s["qual"] as Array).duplicate(),
		"shown_before": mini(int(s["choices"]), before.size()), "shown_after": mini(int(s["choices"]), before.size())}
	if ban == &"":
		return out
	var check := validate(s, lv.rules(), ban)
	if String(check["reason"]) != R_PREVIEW:
		out["reason"] = check["reason"]
		out["why"] = check["why"]
		return out
	var copy := clone(lv)
	copy.removed.append(String(ban))
	var after: Dictionary = pools_of(copy)
	var normal_after: Array[StringName] = after["normal"]
	out["reason"] = R_PREVIEW
	out["after"] = normal_after
	out["gone"] = _minus(before, normal_after)
	out["added"] = _minus(normal_after, before)
	out["qual_after"] = after["qual"]
	out["shown_after"] = mini(int(s["choices"]), normal_after.size())
	copy.dispose()
	return out


## Can [param ban] be excluded in [param s] (a [method survey])? {reason: R_PREVIEW or why not, why}
static func validate(s: Dictionary, r: LevelRules, ban: StringName) -> Dictionary:
	if r.card(ban).is_empty():
		return {"reason": R_UNKNOWN, "why": ""}
	for row in s["rows"]:
		if StringName(row["id"]) != ban:
			continue
		match String(row["state"]):
			OPTION:
				return {"reason": R_PREVIEW, "why": ""}
			PROTECTED:
				return {"reason": R_PROTECTED, "why": row["reason"]}
			_:
				return {"reason": R_UNAVAILABLE, "why": row["reason"]}
	return {"reason": R_NOT_EARTH_CARD, "why": ""}


## An independent copy of [param lv]: same saved state, same run read for faith / content / board,
## nothing installed or connected. Change it freely; dispose it after.
static func clone(lv: LevelModule) -> LevelModule:
	var copy := LevelModule.new()
	copy._run = lv._run
	copy._when = lv._when
	copy.restore(lv.to_dict().duplicate(true))
	return copy


## Why an eligible earth card may not be excluded ("" = it may). [param needed_by] gets the cards
## that still need it first.
static func _protect(lv: LevelModule, cid: StringName, normal_n: int, earth_n: int, needed_by: Array[StringName]) -> String:
	var r := lv.rules()
	if lv.repicks_left() > 0:
		return P_REPICK
	if lv.forced_next() == cid:
		return P_FORCED
	var by := String(r.card(cid).get("guaranteed_by", ""))
	if by != "" and lv.count_of(StringName(by)) > 0:
		return P_GUARANTEED
	if String(r.card(cid).get("upgrade_of", "")) != "":
		return P_UPGRADE
	if r.is_qual(cid):
		return P_QUAL
	if lv.count_of(cid) <= 0:
		for other in r.card_ids():
			var row := r.card(other)
			if String(row.get("after", "")) != String(cid) and String(row.get("upgrade_of", "")) != String(cid):
				continue
			if lv.count_of(other) <= 0 and not lv.removed.has(String(other)) and (r.god_of(other) == &"" or r.god_of(other) == lv.god()):
				needed_by.append(other)
	if not needed_by.is_empty():
		return P_PREREQ
	if earth_n <= 1:
		return P_LAST
	if normal_n <= r.choices:
		return P_SHORT
	return ""


static func _minus(a: Array[StringName], b: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in a:
		if not b.has(x):
			out.append(x)
	return out


## The window's draft: at most [constant LIMIT] card, on one sample module (read-only).
class Draft:
	extends RefCounted
	## The sample module the draft is checked against
	var lv: LevelModule = null
	## The excluded card (&"" = default)
	var ban: StringName = &""
	## Survey of [member lv], refreshed on [method rebind]
	var info: Dictionary = {}
	var _closed := false

	func _init(p_lv: LevelModule) -> void:
		rebind(p_lv)

	## Click a card: the same card again cancels, another option replaces the draft. Returns
	## {reason, why}: R_PREVIEW / R_DEFAULT (cancelled) or why it was refused (draft unchanged)
	func pick(cid: StringName) -> Dictionary:
		if _closed or lv == null:
			return {"reason": R_UNAVAILABLE, "why": ""}
		if cid == ban:
			ban = &""
			return {"reason": R_DEFAULT, "why": ""}
		var check := P07EarthPoolPreview.validate(info, lv.rules(), cid)
		if String(check["reason"]) == R_PREVIEW:
			ban = cid
		return check

	## Back to the default pool
	func clear() -> void:
		ban = &""

	## Switch to another sample; the draft is re-validated there. Returns the dropped id (&"" = kept)
	func rebind(p_lv: LevelModule) -> StringName:
		lv = p_lv
		info = P07EarthPoolPreview.survey(lv) if lv != null else {}
		if ban == &"" or lv == null:
			return &""
		if String(P07EarthPoolPreview.validate(info, lv.rules(), ban)["reason"]) == R_PREVIEW:
			return &""
		var gone := ban
		ban = &""
		return gone

	## What the draft changes now
	func result() -> Dictionary:
		return P07EarthPoolPreview.preview(lv, ban) if lv != null and not _closed else {}

	func close() -> void:
		_closed = true
		ban = &""
		info = {}
		lv = null

	func is_closed() -> bool:
		return _closed
