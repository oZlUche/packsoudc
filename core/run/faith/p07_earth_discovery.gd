## P07-1B: natural discovery of the earth "share the guard" trial. A player who lets a pillar shield
## really pass guard to another shield gets an optional trial at the next normal card pick; the trial
## is skippable; the first settled trial transfer that really helps another item is the discovery,
## kept through defeat; afterwards the player may turn a preference on or off.
##
## Pure step: P07EarthDiscovery.advance(state, event) -> {reason, next, new_discovery}.
## No saves, draws, settlement or random state are touched; the caller persists `next`.
##
## state (one save):
##   save_key: String (non-blank)   faith: String (active faith id, "" = none)
##   discovered, prefer, offerable: bool       (save level; prefer only after discovered)
##   run_key: String ("" = no run)  past_runs: Array[String] (ended runs, never restarted)
##   trial_run: String (run that accepted the trial, "" = none; equals run_key when set)
##   offer_window, skipped_window: String (pick windows of this run, "" = none)
##   seen: Array[String] (event keys already applied in this run)
## event: {save_key, run_key, event_key (non-blank), source, kind, ...kind fields}
##   transfer      source battle|preview|demo  mode normal|trial, faith, settled: bool,
##                 to_other: bool, borrowed: bool, gain: int (extra block the other item got)
##   pick_window   source pick    window_key
##   skip / accept source player  window_key
##   set_prefer    source player  value: bool     (run_key may be "" outside a run)
##   run_start / run_end  source run              (run_end: result win|lose)
##   faith_change  source run     faith
class_name P07EarthDiscovery
extends RefCounted

const EARTH := "earth"

const REASON_INVALID := "invalid"
const REASON_OTHER_SAVE := "other_save"
const REASON_OTHER_RUN := "other_run"
const REASON_STALE_RUN := "stale_run"
const REASON_DUPLICATE := "duplicate"
const REASON_RUN_STARTED := "run_started"
const REASON_RUN_ENDED := "run_ended"
const REASON_FAITH_CHANGED := "faith_changed"
const REASON_NOT_BATTLE := "not_battle"        # preview / hover / move / demo
const REASON_NOT_EARTH := "not_earth"
const REASON_NOT_SETTLED := "not_settled"
const REASON_SELF_ONLY := "self_only"
const REASON_BORROWED := "borrowed"
const REASON_NO_GAIN := "no_gain"
const REASON_OFFERABLE := "offerable"          # normal transfer seen: trial may be offered
const REASON_NOT_ACCEPTED := "not_accepted"    # trial transfer without an accepted trial this run
const REASON_DISCOVERED := "discovered"
const REASON_ALREADY_DISCOVERED := "already_discovered"
const REASON_OFFER := "offer"
const REASON_NO_OFFER := "no_offer"
const REASON_STALE_WINDOW := "stale_window"
const REASON_SKIPPED := "skipped"
const REASON_ACCEPTED := "accepted"
const REASON_ALREADY_ACCEPTED := "already_accepted"
const REASON_NOT_DISCOVERED := "not_discovered"
const REASON_PREFER_SET := "prefer_set"

const SOURCES := {
	"transfer": ["battle", "preview", "demo"],
	"pick_window": ["pick"],
	"skip": ["player"],
	"accept": ["player"],
	"set_prefer": ["player"],
	"run_start": ["run"],
	"run_end": ["run"],
	"faith_change": ["run"],
}


static func advance(state: Variant, event: Variant) -> Dictionary:
	if not _state_ok(state) or not _event_ok(event):
		return {"reason": REASON_INVALID, "next": null, "new_discovery": false}
	var s: Dictionary = state
	var e: Dictionary = event
	if String(e["save_key"]) != String(s["save_key"]):
		return _keep(s, REASON_OTHER_SAVE)
	var kind := String(e["kind"])
	var run := String(e["run_key"])
	var key := String(e["event_key"])
	if kind == "run_start":
		if String(s["run_key"]) == run:
			return _keep(s, REASON_DUPLICATE)
		if (s["past_runs"] as Array).has(run):
			return _keep(s, REASON_STALE_RUN)
		if String(s["run_key"]) != "":
			return _keep(s, REASON_OTHER_RUN)      # a run is still open: end it first
		var n := _copy(s)
		n["run_key"] = run
		n["seen"] = [key]
		return _done(n, REASON_RUN_STARTED)
	if run != String(s["run_key"]):
		return _keep(s, REASON_OTHER_RUN)
	if (s["seen"] as Array).has(key):
		return _keep(s, REASON_DUPLICATE)
	match kind:
		"run_end":
			var n := _seen(s, key)
			(n["past_runs"] as Array).append(run)
			n["run_key"] = ""
			n["trial_run"] = ""
			n["offer_window"] = ""
			n["skipped_window"] = ""
			n["seen"] = []
			return _done(n, REASON_RUN_ENDED)
		"faith_change":
			var n := _seen(s, key)
			n["faith"] = String(e["faith"])
			if String(e["faith"]) != EARTH:
				n["trial_run"] = ""          # an accepted but unused trial stops; its old confirm is void
				n["offer_window"] = ""
			return _done(n, REASON_FAITH_CHANGED)
		"transfer":
			return _transfer(s, e, key)
		"pick_window":
			var w := String(e["window_key"])
			if not bool(s["offerable"]) or bool(s["discovered"]) or String(s["trial_run"]) != "" \
					or String(s["faith"]) != EARTH or w == String(s["skipped_window"]):
				return _keep(s, REASON_NO_OFFER)
			var n := _seen(s, key)
			n["offer_window"] = w
			return _done(n, REASON_OFFER)
		"skip", "accept":
			var w := String(e["window_key"])
			if kind == "accept" and String(s["trial_run"]) != "":
				return _keep(s, REASON_ALREADY_ACCEPTED)
			if w != String(s["offer_window"]) or w == "":
				return _keep(s, REASON_STALE_WINDOW)
			var n := _seen(s, key)
			n["offer_window"] = ""
			if kind == "skip":
				n["skipped_window"] = w
				return _done(n, REASON_SKIPPED)
			if String(s["faith"]) != EARTH:
				return _keep(s, REASON_NOT_EARTH)
			n["trial_run"] = run
			return _done(n, REASON_ACCEPTED)
		_:   # set_prefer
			if not bool(s["discovered"]):
				return _keep(s, REASON_NOT_DISCOVERED)
			var n := _copy(s) if run == "" else _seen(s, key)
			n["prefer"] = bool(e["value"])
			return _done(n, REASON_PREFER_SET)


static func _transfer(s: Dictionary, e: Dictionary, key: String) -> Dictionary:
	if String(e["source"]) != "battle":
		return _keep(s, REASON_NOT_BATTLE)
	if String(e["faith"]) != EARTH:
		return _keep(s, REASON_NOT_EARTH)
	if not bool(e["settled"]):
		return _keep(s, REASON_NOT_SETTLED)
	if not bool(e["to_other"]):
		return _keep(s, REASON_SELF_ONLY)
	if bool(e["borrowed"]):
		return _keep(s, REASON_BORROWED)
	if int(e["gain"]) <= 0:
		return _keep(s, REASON_NO_GAIN)
	if String(e["mode"]) == "normal":
		if String(s["faith"]) != EARTH:
			return _keep(s, REASON_NOT_EARTH)     # QA-Earth-Discovery 1B: a report arriving after leaving earth is stale
		if bool(s["offerable"]):
			return _keep(s, REASON_OFFERABLE)
		var offered := _seen(s, key)
		offered["offerable"] = true
		return _done(offered, REASON_OFFERABLE)
	# trial transfer
	if String(s["trial_run"]) == "":
		return _keep(s, REASON_NOT_ACCEPTED)
	if bool(s["discovered"]):
		return _keep(s, REASON_ALREADY_DISCOVERED)
	var n := _seen(s, key)
	n["discovered"] = true
	return {"reason": REASON_DISCOVERED, "next": n, "new_discovery": true}


## QA-Earth-Discovery 1F: the same shape check advance() runs, for callers restoring a saved state
static func valid_state(v: Variant) -> bool:
	return _state_ok(v)


static func _copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func _seen(s: Dictionary, key: String) -> Dictionary:
	var n := s.duplicate(true)
	(n["seen"] as Array).append(key)
	return n


static func _keep(s: Dictionary, reason: String) -> Dictionary:
	return {"reason": reason, "next": s.duplicate(true), "new_discovery": false}


static func _done(n: Dictionary, reason: String) -> Dictionary:
	return {"reason": reason, "next": n, "new_discovery": false}


static func _str(v: Variant) -> bool:
	return v is String or v is StringName


static func _key(v: Variant) -> bool:
	return _str(v) and not String(v).strip_edges().is_empty()


static func _keys_ok(a: Variant) -> bool:
	if not (a is Array):
		return false
	var seen := {}
	for k in a:
		if not _key(k) or seen.has(String(k)):
			return false
		seen[String(k)] = true
	return true


static func _state_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var s: Dictionary = v
	if not _key(s.get("save_key")):
		return false
	for k in ["faith", "run_key", "trial_run", "offer_window", "skipped_window"]:
		if not _str(s.get(k)):
			return false
	for k in ["discovered", "prefer", "offerable"]:
		if typeof(s.get(k)) != TYPE_BOOL:
			return false
	if not _keys_ok(s.get("seen")) or not _keys_ok(s.get("past_runs")):
		return false
	var run := String(s["run_key"])
	if run != "" and run.strip_edges().is_empty():
		return false
	if (s["past_runs"] as Array).has(run):
		return false
	if bool(s["prefer"]) and not bool(s["discovered"]):
		return false
	if run == "":
		# outside a run nothing run-scoped may linger
		return String(s["trial_run"]) == "" and String(s["offer_window"]) == "" \
				and String(s["skipped_window"]) == "" and (s["seen"] as Array).is_empty()
	if String(s["trial_run"]) != "" and String(s["trial_run"]) != run:
		return false
	return true


static func _event_ok(v: Variant) -> bool:
	if not (v is Dictionary):
		return false
	var e: Dictionary = v
	if not _key(e.get("save_key")) or not _key(e.get("event_key")) or not _str(e.get("run_key")):
		return false
	if not _str(e.get("kind")) or not SOURCES.has(String(e["kind"])):
		return false
	var kind := String(e["kind"])
	if not _str(e.get("source")) or not (SOURCES[kind] as Array).has(String(e["source"])):
		return false
	if kind != "set_prefer" and not _key(e["run_key"]):
		return false
	if kind == "set_prefer" and String(e["run_key"]) != "" and not _key(e["run_key"]):
		return false
	match kind:
		"transfer":
			if not _str(e.get("mode")) or not ["normal", "trial"].has(String(e["mode"])) or not _str(e.get("faith")):
				return false
			for k in ["settled", "to_other", "borrowed"]:
				if typeof(e.get(k)) != TYPE_BOOL:
					return false
			return typeof(e.get("gain")) == TYPE_INT
		"pick_window", "skip", "accept":
			return _key(e.get("window_key"))
		"set_prefer":
			return typeof(e.get("value")) == TYPE_BOOL
		"run_end":
			return _str(e.get("result")) and ["win", "lose"].has(String(e["result"]))
		"faith_change":
			return _str(e.get("faith"))
	return true
