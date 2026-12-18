## MOD-351：真回放控件驱动。照战斗屏的做法（每次动作后比「停住」「在放」的变化发 HOLD·PAUSE，接回放的跳过 / 回跳 / 倍速 / 看完信号），
## 墙钟用手算的毫秒推进；原 ViewingSession 与独立重算都要等于手算值，读回再算一遍
extends RefCounted

const VS := preload("res://core/run/calibration/viewing_session.gd")
const C := preload("res://core/run/mod_351/mod351_clock.gd")
const BE := preload("res://tests/battle/test_battle_experience.gd")


static func _near(t: TestCase, got: Variant, want: float, what: String) -> void:
	t.check(got != null and absf(float(got) - want) <= 0.000001, "%s：%s ≈ %s" % [what, str(got), str(want)])


static func _long_result() -> BattleResult:
	var db := BE._items()
	var me := FeelScenarios.player(["longsword", "shortsword"], 100.0, db)
	var foe := FeelScenarios.player(["knife", "salve"], 120.0, db)
	var best: BattleResult = null
	for sd in [3, 7, 11, 21, 33, 45]:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var r := BattleSim.run(me, foe, rng, 30.0, null)
		if best == null or r.duration_sec() > best.duration_sec():
			best = r
	return best


static func frame_real_view(t: TestCase, root: Window) -> void:
	t.begin("真回放：教程停住中失焦回焦、切倍速、回跳、跳过、拖到头再看完、离开；原与重算都等于手算")
	var result := _long_result()
	t.check(result.duration_sec() >= 4.5, "挑到一场够长的（%.2f 秒）" % result.duration_sec())
	var view := BattleView.new()
	root.add_child(view)
	view.play(result, ["我", "敌"])
	var box := {"ms": 0, "notes": [], "held": view.is_held(), "playing": view.is_playing()}
	var note := func(kind: String, data: Dictionary = {}) -> void:
		(box["notes"] as Array).append({"kind": kind, "ms": int(box["ms"]), "sim": view.now(), "data": data})
	var watch := func() -> void:
		if view.is_held() != bool(box["held"]):
			box["held"] = view.is_held()
			note.call(VS.HOLD if view.is_held() else VS.RELEASE)
		if view.is_playing() != bool(box["playing"]):
			box["playing"] = view.is_playing()
			note.call(VS.PLAY if view.is_playing() else VS.PAUSE)
	var go := func(ms: int) -> void:
		view._process((ms - int(box["ms"])) / 1000.0)
		box["ms"] = ms
		watch.call()
	view.skipped.connect(func() -> void: note.call(VS.SKIP))
	view.seeked.connect(func(x: float) -> void: note.call(VS.SEEK, {"to": x}))
	view.speed_changed.connect(func(sp: float) -> void: note.call(VS.SPEED, {"speed": sp}))
	view.finished.connect(func() -> void: note.call(VS.REVEAL))
	var start := {"battle_id": "real", "sim": result.duration_sec(), "speed": view.speed(), "ms": 0, "playing": view.is_playing(), "before": {}}
	go.call(1000)
	view.hold()
	note.call(VS.HINT, {"id": "coach:replay"})
	watch.call()
	go.call(1500)
	note.call(VS.FOCUS_OUT)
	go.call(2000)
	note.call(VS.FOCUS_IN)
	go.call(3000)
	note.call(VS.HINT_END)
	view.release()
	watch.call()
	go.call(4000)
	view.cycle_speed()
	watch.call()
	go.call(5000)
	view.seek(1.0)
	watch.call()
	go.call(5500)
	view.toggle_play()
	watch.call()
	go.call(6500)
	view.skip_to_end()
	watch.call()
	go.call(7000)
	view.seek(result.duration_sec() + 1.0)
	watch.call()
	go.call(8000)
	note.call(VS.LEAVE)
	var tl := {"start": start, "notes": box["notes"]}
	var l := C.look(tl)
	var o: Dictionary = l["orig"]
	var m: Dictionary = l["mine"]
	var kinds: Array = (box["notes"] as Array).map(func(n: Dictionary) -> String: return String(n["kind"]))
	t.check(kinds.slice(0, 3) == [VS.HINT, VS.HOLD, VS.PAUSE], "教程停住：界面同一刻发停住与暂停（%s）" % str(kinds.slice(0, 3)))
	t.eq(kinds.count(VS.REVEAL), 2, "跳过与拖到头各「看完」一次（%s）" % str(kinds))
	for pair in [["presentation_elapsed", 4.0], ["held_sec", 1.5], ["unfocused_sec", 0.5], ["paused_sec", 2.0],
			["wall_to_reveal", 6.5], ["linger_after_reveal", 1.5], ["wall_total", 8.0], ["seeks", 2]]:
		_near(t, o[pair[0]], pair[1], "%s（原）" % pair[0])
		_near(t, m[pair[0]], pair[1], "%s（重算）" % pair[0])
	_near(t, m["before_reveal"]["paused"], 0.5, "揭晓前暂停只有回跳后那 0.5")
	_near(t, m["after_reveal"]["paused"], 1.5, "揭晓后停着 1.5（原并进 paused_sec）")
	_near(t, m["before_reveal"]["overlap_hold_pause"], 2.0, "停住与没在放重叠 2 秒，不重扣")
	t.check(bool(o["skipped"]) and absf(float(o["skip_at_sim"]) - (result.duration_sec() + 0.001)) < 0.000001, "跳过点 = 末尾 +0.001")
	t.eq((o["speeds"] as Array).size(), 2, "倍速：开场 + 切一次")
	t.eq(l["compare"]["diffs"], [], "原与重算无差")
	t.eq(l["readback"]["diffs"], [], "读回再算无差")
	t.check(bool(l["readback"]["ms_exact"]), "落盘秒数还原成整毫秒")
	view.free()
