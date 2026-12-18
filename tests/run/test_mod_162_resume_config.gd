## MOD-162：正式续玩与历史回放的配置来源（真 RunState.start / to_dict / from_dict）。
extends RefCounted

const Q := preload("res://core/run/mod_162/mod162_resume_config.gd")
const W := preload("res://tests/run/test_mod_10_wiring.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")

const OFF := {"items.honor": false, "progress.xp": false, "hunters": false}


static func _save(c: TestSupport.Content, switches: Dictionary) -> Dictionary:
	var s := W._run(c, switches)
	if s == null:
		return {}
	s.mod09_ledger.claim("battle:x:1")
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))     # 盘上读回：数字都是浮点
	s.dispose()
	return d


static func _row(rows: Array, key: String) -> Dictionary:
	for r in rows:
		if String((r as Dictionary)["key"]) == key:
			return r
	return {}


static func _resume(c: TestSupport.Content, d: Dictionary, cur: Variant) -> Dictionary:
	return Q.resume(d, c.chapter, c.items, c.enemies, c.sets, cur)


static func _replay(c: TestSupport.Content, d: Dictionary) -> Dictionary:
	return Q.replay(d, c.chapter, c.items, c.enemies, c.sets)


static func _drop(r: Dictionary) -> void:
	if r.get("state") != null:
		(r["state"] as RunState).dispose()


static func run_resume_vs_replay(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var d := _save(c, OFF)
	if d.is_empty():
		t.check(false, "run started")
		return
	var keep: Dictionary = d.duplicate(true)
	var cur := {}
	var a := _resume(c, d, cur)
	t.check(bool(a["ok"]), "resume with an explicit empty table")
	var ra := Q.rows(a)
	t.check(bool(_row(ra, K.HONOR)["value"]) and String(_row(ra, K.HONOR)["source"]) == "current:default", "resume: honor back on, from current default")
	t.check(bool(_row(ra, "progress.xp")["value"]) and String(_row(ra, "progress.xp")["source"]) == "current:default", "resume: xp on")
	var back := Q.resuming(a, d)
	t.check((back["items"] as Array).has(K.HONOR), "resume: honor listed as reopened")
	t.check((a["state"] as RunState).mod09_ledger.has("battle:x:1"), "resume: event ledger kept")
	t.check(not (a["state"] as RunState).mod09_ledger.claim("battle:x:1"), "resume: same event not counted again")
	var b := _replay(c, d)
	var rb := Q.rows(b)
	t.check(not bool(_row(rb, K.HONOR)["value"]) and String(_row(rb, K.HONOR)["source"]) == "snapshot:cfg", "replay: honor off from snapshot")
	t.check(not bool(_row(rb, "progress.xp")["value"]) and String(_row(rb, "progress.xp")["source"]) == "snapshot:key", "replay: xp off from snapshot")
	t.check(not bool(_row(rb, "hunters")["value"]), "replay: hunters paused as saved")
	t.check((Q.resuming(b, d)["items"] as Array).is_empty() and (Q.resuming(b, d)["modules"] as Array).is_empty(), "replay reopens nothing")
	t.check((b["state"] as RunState).mod09_ledger.has("battle:x:1"), "replay: ledger kept")
	t.eq(cur, {}, "current settings not written by resume")
	t.eq(d, keep, "save dict untouched by both")
	var again := (b["state"] as RunState).to_dict()
	t.eq(again["module_switches"], d["module_switches"], "replay re-serializes the original snapshot")
	t.eq(typeof(again["mod08"]["version"]), TYPE_INT, "mod08 version read back as an integer")
	var sa := (a["state"] as RunState).to_dict()
	t.check(not (sa["module_switches"] as Dictionary).has("items.honor"), "resume re-serializes the current settings")
	_drop(a)
	_drop(b)


static func run_unset_vs_empty(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var d := _save(c, OFF)
	t.eq(String(_resume(c, d, null)["why"]), Q.X_NO_SETTINGS, "resume without settings: refused, no silent fallback")
	var e := _resume(c, d, {})
	t.check(bool(e["ok"]) and (e["state"] as RunState).item_on(K.HONOR), "explicit empty table = defaults")
	var off := _resume(c, d, {"items.honor": false})
	t.check(not (off["state"] as RunState).item_on(K.HONOR) and String(_row(Q.rows(off), K.HONOR)["source"]) == "current:cfg", "current off stays off")
	t.check(not (Q.resuming(off, d)["items"] as Array).has(K.HONOR), "still off: not listed as reopened")
	_drop(e)
	_drop(off)


static func run_old_save_missing_keys(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var d := _save(c, OFF)
	for k in ["mod08", "mod09", "mod09_ledger"]:
		d.erase(k)
	d["module_switches"] = {}
	var b := _replay(c, d)
	t.check(bool(b["ok"]), "old save replays")
	var rb := Q.rows(b)
	t.check(bool(_row(rb, K.HONOR)["value"]) and String(_row(rb, K.HONOR)["source"]) == "snapshot:default", "missing item key: default on")
	t.check(bool(_row(rb, "progress.xp")["value"]) and String(_row(rb, "progress.xp")["source"]) == "snapshot:default", "missing progress key: default on")
	t.eq((b["state"] as RunState).mod09_ledger.seen.size(), 0, "missing ledger: starts empty")
	_drop(b)


static func run_modules_and_archives(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var d := _save(c, OFF)
	var a := _resume(c, d, {"hunters": true})
	t.check((Q.resuming(a, d)["modules"] as Array).has("hunters"), "paused module reopened on resume")
	var row := _row(Q.rows(a), "hunters")
	t.check(bool(row["value"]) and String(row["source"]) == "current:key", "hunters from current")
	var rp := _replay(c, d)
	t.eq((a["state"] as RunState).to_dict()["module_skipped"], (rp["state"] as RunState).to_dict()["module_skipped"], "paused time carried the same both ways")
	var d2 := _save(c, {})
	var cur := {"items.honor": false}
	var x := _resume(c, d, cur)
	var y := _resume(c, d2, cur)
	t.check(not (x["state"] as RunState).item_on(K.HONOR) and not (y["state"] as RunState).item_on(K.HONOR), "same current settings on two archives")
	t.check(not (Q.resuming(y, d2)["items"] as Array).has(K.HONOR), "second archive was on, now off: nothing reopened")
	t.eq(cur, {"items.honor": false}, "settings unchanged after switching archives")
	var z := _replay(c, d2)
	t.check((z["state"] as RunState).item_on(K.HONOR), "replay of second archive keeps its own snapshot")
	for r in [a, rp, x, y, z]:
		_drop(r)
