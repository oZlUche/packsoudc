## P06-4B: recovery chances and the last trip out of a chapter (C6 / C7 / C10 rule part only).
## Pure state step over one loss record given by the main dev line: never reads the clock,
## random numbers, the map, inventories or saves; never changes the inputs. Persisting the
## returned snapshot, moving the real item and rolling back a failed save belong to the main line
## (on a failed save, simply keep using the old state: it was not touched).
##
## Call: P06RecoveryWindow.advance(state, event) -> {reason, next, charged}
##   state: {loss_key, chapter_id, origin_run: non-blank String, remaining: int >= 0,
##           status: "waiting" | "active" | "recovered" | "expired",
##           active_run: String ("" when none), charged_runs: Array of run keys already charged}
##   event: {loss_key, chapter_id, run_key: non-blank String, kind: "placed" | "picked" | "left" | "noop"}
##   next: an independent copy of the new state (the old state copied when nothing changes),
##         null only for "invalid". charged is true only for "activated".
class_name P06RecoveryWindow
extends RefCounted

const WAITING := "waiting"
const ACTIVE := "active"
const RECOVERED := "recovered"
const EXPIRED := "expired"

const PLACED := "placed"
const PICKED := "picked"
const LEFT := "left"
const NOOP := "noop"

## changed the state
const REASON_ACTIVATED := "activated"          # waiting + new run placed: one chance spent
const REASON_RECOVERED := "recovered"          # active run picked the pack up
const REASON_LEFT_WAITING := "left_waiting"    # active run left, chances remain
const REASON_EXPIRED := "expired"              # active run left on the last chance
## kept the state
const REASON_INVALID := "invalid"
const REASON_OTHER_LOSS := "other_loss"        # event for another (e.g. older) loss record
const REASON_OTHER_CHAPTER := "other_chapter"
const REASON_CLOSED := "closed"                # record already recovered or expired
const REASON_ORIGIN_RUN := "origin_run"        # the run that lost the item
const REASON_NOOP := "noop"
const REASON_ALREADY_ACTIVE := "already_active"    # same active run placed again (reload, re-entry)
const REASON_ALREADY_CHARGED := "already_charged"  # run was charged before and its window ended
const REASON_BUSY := "busy"                    # another run still holds the active window
const REASON_NOT_ACTIVE := "not_active"        # pick / leave from a run that holds no window

const STATUSES := [WAITING, ACTIVE, RECOVERED, EXPIRED]
const KINDS := [PLACED, PICKED, LEFT, NOOP]


static func advance(state: Variant, event: Variant) -> Dictionary:
	if not _state_ok(state) or not _event_ok(event):
		return {"reason": REASON_INVALID, "next": null, "charged": false}
	var s: Dictionary = state
	var e: Dictionary = event
	if String(e["loss_key"]) != String(s["loss_key"]):
		return _keep(s, REASON_OTHER_LOSS)
	if String(e["chapter_id"]) != String(s["chapter_id"]):
		return _keep(s, REASON_OTHER_CHAPTER)
	var status := String(s["status"])
	if status == RECOVERED or status == EXPIRED:
		return _keep(s, REASON_CLOSED)
	var run := String(e["run_key"])
	if run == String(s["origin_run"]):
		return _keep(s, REASON_ORIGIN_RUN)
	var kind := String(e["kind"])
	if kind == NOOP:
		return _keep(s, REASON_NOOP)
	var holds := status == ACTIVE and String(s["active_run"]) == run
	match kind:
		PLACED:
			if holds:
				return _keep(s, REASON_ALREADY_ACTIVE)
			if _charged_has(s, run):
				return _keep(s, REASON_ALREADY_CHARGED)
			if status == ACTIVE:
				return _keep(s, REASON_BUSY)
			var next := s.duplicate(true)
			next["status"] = ACTIVE
			next["active_run"] = run
			next["remaining"] = int(s["remaining"]) - 1
			(next["charged_runs"] as Array).append(run)
			return {"reason": REASON_ACTIVATED, "next": next, "charged": true}
		PICKED:
			if not holds:
				return _keep(s, REASON_NOT_ACTIVE)
			var next := s.duplicate(true)
			next["status"] = RECOVERED
			next["active_run"] = ""
			return {"reason": REASON_RECOVERED, "next": next, "charged": false}
		_:   # LEFT
			if not holds:
				return _keep(s, REASON_NOT_ACTIVE)
			var next := s.duplicate(true)
			next["active_run"] = ""
			var out_of_chances := int(s["remaining"]) == 0
			next["status"] = EXPIRED if out_of_chances else WAITING
			return {"reason": REASON_EXPIRED if out_of_chances else REASON_LEFT_WAITING, "next": next, "charged": false}


static func _keep(s: Dictionary, reason: String) -> Dictionary:
	return {"reason": reason, "next": s.duplicate(true), "charged": false}


static func _charged_has(s: Dictionary, run: String) -> bool:
	for k in s["charged_runs"]:
		if String(k) == run:
			return true
	return false


static func _key(v: Variant) -> bool:
	return (v is String or v is StringName) and not String(v).strip_edges().is_empty()


## Blank or missing keys, duplicates and contradictory status fields are rejected, never repaired.
static func _state_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var s: Dictionary = v
	for k in ["loss_key", "chapter_id", "origin_run"]:
		if not _key(s.get(k)):
			return false
	if typeof(s.get("remaining")) != TYPE_INT or int(s["remaining"]) < 0:
		return false
	if not (s.get("status") is String or s.get("status") is StringName) or not STATUSES.has(String(s["status"])):
		return false
	var active: Variant = s.get("active_run")
	if not (active is String or active is StringName):
		return false
	if not (s.get("charged_runs") is Array):
		return false
	var origin := String(s["origin_run"])
	var seen := {}
	for k in s["charged_runs"]:
		if not _key(k) or seen.has(String(k)) or String(k) == origin:
			return false
		seen[String(k)] = true
	var status := String(s["status"])
	if status == ACTIVE:
		# the run holding the window is a real, already charged run
		return _key(active) and seen.has(String(active))
	if String(active) != "":
		return false
	# a waiting record with no chance left should have expired when its last run left
	if status == WAITING:
		return int(s["remaining"]) > 0
	# QA-Window-State: a closed record went through an active window (one charge at least);
	# it only expires when its last chance left, so an expired record has none remaining
	if seen.is_empty():
		return false
	return status == RECOVERED or int(s["remaining"]) == 0


static func _event_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var e: Dictionary = v
	for k in ["loss_key", "chapter_id", "run_key"]:
		if not _key(e.get(k)):
			return false
	return (e.get("kind") is String or e.get("kind") is StringName) and KINDS.has(String(e["kind"]))
