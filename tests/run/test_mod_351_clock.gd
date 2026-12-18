## MOD-351：回放观看计时与暂停重叠。手算时间表逐项对照原 ViewingSession 与独立区间重算，读回再算一遍
extends RefCounted

const VS := preload("res://core/run/calibration/viewing_session.gd")
const C := preload("res://core/run/mod_351/mod351_clock.gd")


static func _near(t: TestCase, got: Variant, want: float, what: String) -> void:
	t.check(got != null and absf(float(got) - want) <= 0.000001, "%s：%s ≈ %s" % [what, str(got), str(want)])


## rows：[kind, ms] 或 [kind, ms, sim] 或 [kind, ms, sim, data]
static func _tl(rows: Array, playing: bool = true, t0: int = 0, sim: float = 10.0) -> Dictionary:
	var notes: Array = []
	for r in rows:
		notes.append({"kind": r[0], "ms": int(r[1]), "sim": float(r[2]) if r.size() > 2 else 0.0,
			"data": r[3] if r.size() > 3 else {}})
	return {"start": {"battle_id": "t", "sim": sim, "speed": 1.0, "ms": t0, "playing": playing, "before": {"coins": 3}}, "notes": notes}


## 原与独立两边都要等于手算值
static func _both(t: TestCase, l: Dictionary, field: String, want: Variant, what: String) -> void:
	if want == null:
		t.check(l["orig"][field] == null and l["mine"][field] == null, "%s：两边都是 null（原 %s / 重算 %s）" % [what, str(l["orig"][field]), str(l["mine"][field])])
	else:
		_near(t, l["orig"][field], float(want), what + "（原）")
		_near(t, l["mine"][field], float(want), what + "（重算）")


static func _clean(t: TestCase, l: Dictionary, what: String) -> void:
	t.eq(l["compare"]["diffs"], [], "%s：原与重算无差" % what)
	t.eq(l["readback"]["diffs"], [], "%s：读回再算无差" % what)
	t.check(String(l["readback"]["status"]) == "ok" and bool(l["readback"]["ms_exact"]), "%s：落盘秒数还原成整毫秒" % what)


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原记录照记；未知键留着；存读回一致")
	var tl := _tl([[VS.PAUSE, 1000], [VS.REVEAL, 2000], [VS.LEAVE, 3000]])
	var on := C.look(tl)
	t.check(String(on["why"]) == "" and on.has("mine") and bool(on["reference_only"]), "缺省开：有明细、只作参考")
	var off := C.look(tl, {Mod351Config.KEY: false})
	t.check(String(off["why"]) == "off" and not off.has("mine"), "关：只给原记录")
	var bad := C.look(tl, {Mod351Config.KEY: "yes"})
	t.check(String(bad["why"]) == "invalid" and not bad.has("mine"), "写成字符串：只停明细")
	t.eq(JSON.stringify(off["orig"]), JSON.stringify(on["orig"]), "关与开时原记录一样")
	var cfg := Mod351Config.from({Mod351Config.KEY: false, "other.key": 3})
	t.eq(cfg.unknown, {"other.key": 3}, "未知键原样留")
	var back := Mod351Run.restore(JSON.parse_string(JSON.stringify(Mod351Run.save(cfg))))
	t.eq(back.why(), "off", "存读回：仍是关")
	t.eq(Mod351Run.restore({}).why(), "", "没存过：缺省开")
	t.eq(Mod351Run.restore({"mod351": "x"}).why(), "", "存坏了：缺省开")


static func run_pause_and_focus(t: TestCase) -> void:
	t.begin("暂停叠失焦：失焦时段不再算暂停，重叠量单列，合计 = 墙上时长")
	# 0 放 → 1 秒停 → 2 秒失焦 → 3 秒（失焦中）按放 → 4 秒回焦 → 5 秒揭晓 → 6 秒离开
	var l := C.look(_tl([[VS.PAUSE, 1000], [VS.FOCUS_OUT, 2000], [VS.PLAY, 3000], [VS.FOCUS_IN, 4000], [VS.REVEAL, 5000], [VS.LEAVE, 6000]]))
	_both(t, l, "presentation_elapsed", 2.0, "实际观看 0~1 + 4~5")
	_both(t, l, "paused_sec", 1.0, "暂停只算 1~2")
	_both(t, l, "unfocused_sec", 2.0, "失焦 2~4")
	_both(t, l, "wall_to_reveal", 5.0, "到揭晓")
	_both(t, l, "linger_after_reveal", 1.0, "揭晓后")
	_both(t, l, "wall_total", 6.0, "合计")
	var b: Dictionary = l["mine"]["before_reveal"]
	_near(t, b["overlap_pause_out"], 1.0, "暂停与失焦重叠 2~3（只扣一次）")
	_near(t, float(b["active"]) + float(b["paused"]) + float(b["held"]) + float(b["unfocused"]), float(b["span"]), "揭晓前四格之和 = 揭晓前墙上时长")
	_clean(t, l, "暂停叠失焦")


static func run_hold_focus_in(t: TestCase) -> void:
	t.begin("教程停住期间失焦又回焦：回焦后仍记停住；界面同一刻发 HOLD 与 PAUSE，停住优先不重扣")
	var l := C.look(_tl([[VS.HOLD, 1000], [VS.PAUSE, 1000], [VS.HINT, 1000, 0.0, {"id": "coach:x"}], [VS.FOCUS_OUT, 1500],
		[VS.FOCUS_IN, 2000], [VS.RELEASE, 3000], [VS.HINT_END, 3000], [VS.PLAY, 3000], [VS.REVEAL, 4000], [VS.LEAVE, 4000]]))
	_both(t, l, "held_sec", 1.5, "停住 1~1.5 + 2~3")
	_both(t, l, "unfocused_sec", 0.5, "失焦 1.5~2")
	_both(t, l, "paused_sec", 0.0, "暂停被停住盖住：0")
	_both(t, l, "presentation_elapsed", 2.0, "实际观看 0~1 + 3~4")
	_both(t, l, "linger_after_reveal", 0.0, "揭晓即离开")
	var b: Dictionary = l["mine"]["before_reveal"]
	_near(t, b["overlap_hold_pause"], 2.0, "停住与没在放重叠 1~3")
	_near(t, b["overlap_hold_out"], 0.5, "停住与失焦重叠 1.5~2")
	_near(t, l["orig"]["hints"][0]["dwell"], 2.0, "提示停留 2 秒（原）")
	t.eq(String(l["mine"]["hints"][0]["status"]), "closed", "提示收了")
	_clean(t, l, "停住中回焦")


static func run_speed_and_seek(t: TestCase) -> void:
	t.begin("变速与回跳：墙上时长不随倍速变；回跳后停着到再按放；倍速与回跳次数照记")
	var l := C.look(_tl([[VS.SPEED, 1000, 1.0, {"speed": 2.0}], [VS.SEEK, 2000, 1.0, {"to": 1.0}], [VS.PAUSE, 2000, 1.0],
		[VS.PLAY, 2500, 1.0], [VS.SPEED, 3000, 2.0, {"speed": 0.5}], [VS.REVEAL, 4000, 6.0], [VS.LEAVE, 4500, 6.0]]))
	_both(t, l, "presentation_elapsed", 3.5, "实际观看 = 4 秒墙上 − 0.5 秒停")
	_both(t, l, "paused_sec", 0.5, "回跳后停 0.5")
	_both(t, l, "seeks", 1, "回跳一次")
	t.eq((l["orig"]["speeds"] as Array).size(), 3, "倍速：开场 + 两次切换（原）")
	t.eq((l["mine"]["speeds"] as Array).size(), 3, "倍速三条（重算）")
	t.check(float(l["orig"]["presentation_elapsed"]) != 6.0, "实际观看不是模拟秒数 6")
	_clean(t, l, "变速回跳")


static func run_repeat_reveal(t: TestCase) -> void:
	t.begin("重复揭晓：只认第一次；揭晓后回放自停的暂停记进原 paused_sec，揭晓前为 0，另列")
	var l := C.look(_tl([[VS.REVEAL, 3000, 10.0], [VS.PAUSE, 3000, 10.0], [VS.SEEK, 3500, 10.5], [VS.REVEAL, 4000, 10.5], [VS.LEAVE, 5000, 10.5]]))
	_both(t, l, "presentation_elapsed", 3.0, "第一次揭晓前 3 秒")
	_both(t, l, "wall_to_reveal", 3.0, "到第一次揭晓")
	_both(t, l, "paused_sec", 2.0, "原 paused_sec 含揭晓后 3~5")
	_near(t, l["mine"]["before_reveal"]["paused"], 0.0, "揭晓前暂停 0")
	_near(t, l["mine"]["after_reveal"]["paused"], 2.0, "揭晓后停着 2")
	t.eq(int(l["mine"]["reveal_notes"]), 2, "收到两次揭晓")
	t.eq((l["orig"]["events"] as Array).filter(func(e: Dictionary) -> bool: return e["kind"] == VS.REVEAL).size(), 1, "原记录只留一条揭晓")
	t.check((l["notes"] as Array).size() == 1 and String(l["notes"][0]).contains("揭晓后"), "注明原三项含揭晓后")
	_clean(t, l, "重复揭晓")


static func run_skip(t: TestCase) -> void:
	t.begin("跳过：揭晓同一刻；跳过点是模拟末尾 +0.001；之后停着到离开")
	var l := C.look(_tl([[VS.SKIP, 2000, 10.001], [VS.REVEAL, 2000, 10.001], [VS.PAUSE, 2000, 10.001], [VS.LEAVE, 2600, 10.001]]))
	_both(t, l, "presentation_elapsed", 2.0, "跳过前放了 2 秒")
	_both(t, l, "skip_at_sim", 10.001, "跳过点")
	t.check(bool(l["orig"]["skipped"]) and bool(l["mine"]["skipped"]), "两边都记跳过")
	_both(t, l, "linger_after_reveal", 0.6, "跳完待 0.6")
	_clean(t, l, "跳过")


static func run_leave_early_and_after(t: TestCase) -> void:
	t.begin("未揭晓就走：观看为 null、不按模拟推；离开后追加的事不记、不改数")
	var l := C.look(_tl([[VS.PAUSE, 1000], [VS.HINT, 1500, 0.0, {"id": "reaction:burn"}], [VS.LEAVE, 3000],
		[VS.PLAY, 4000], [VS.REVEAL, 5000], [VS.HINT_END, 5000], [VS.FOCUS_OUT, 6000]]))
	_both(t, l, "presentation_elapsed", null, "实际观看")
	_both(t, l, "wall_to_reveal", null, "到揭晓")
	_both(t, l, "linger_after_reveal", null, "揭晓后")
	_both(t, l, "wall_total", 3.0, "墙上 3 秒照记")
	_both(t, l, "paused_sec", 2.0, "暂停 1~3")
	t.check(not bool(l["orig"]["revealed"]) and bool(l["orig"]["left"]), "原：没揭晓、离开了")
	t.eq(int(l["mine"]["after_leave"]), 4, "离开后四件事被丢")
	t.eq((l["orig"]["events"] as Array).size(), 4, "原 events = 开始 + 三件")
	t.check(l["orig"]["hints"][0]["dwell"] == null and String(l["mine"]["hints"][0]["status"]) == "open_at_leave", "提示没收就走：停留留空")
	_clean(t, l, "提前离开")


static func run_ms_and_missing(t: TestCase) -> void:
	t.begin("毫秒与秒换算、缺失值：大起点、1 毫秒段、没开始、没离开、只有开始行、坏行")
	var l := C.look(_tl([[VS.PAUSE, 1234568], [VS.PLAY, 1234569], [VS.REVEAL, 1235566], [VS.LEAVE, 1235567]], true, 1234567))
	_both(t, l, "paused_sec", 0.001, "1 毫秒暂停")
	_both(t, l, "presentation_elapsed", 0.998, "实际观看 998 毫秒")
	_both(t, l, "wall_total", 1.0, "合计 1 秒")
	_clean(t, l, "大起点")
	var none := C.look({"notes": [{"kind": VS.PAUSE, "ms": 5, "sim": 0.0, "data": {}}]})
	t.eq(String(none["mine"]["status"]), "no_start", "没开始：重算标 no_start")
	t.check(none["orig"]["presentation_elapsed"] == null and none["orig"]["wall_total"] == null and (none["orig"]["events"] as Array).is_empty(), "原：全空")
	var open := C.look(_tl([[VS.PAUSE, 1000]]))
	_both(t, open, "wall_total", null, "没离开：合计 null")
	_both(t, open, "paused_sec", 0.0, "最后一件事就是暂停：之后没再计")
	_clean(t, open, "没离开")
	t.eq(String(C.from_saved({})["status"]), "no_events", "落盘没 events")
	t.eq(String(C.from_saved({"events": [{"kind": VS.PAUSE, "wall": 1.0}]})["status"]), "no_start_row", "首行不是开始")
	var fs := C.from_saved({"events": [{"kind": VS.START, "wall": 0.0, "speed": 1.0, "playing": true}, {"kind": VS.PAUSE}, {"wall": 1.0}, {"kind": VS.PLAY, "wall": 1.5}]})
	t.check(String(fs["status"]) == "ok" and int(fs["bad_rows"]) == 2 and (fs["timeline"]["notes"] as Array).size() == 1, "两条坏行计数、跳过")
	var odd := C.from_saved({"events": [{"kind": VS.START, "wall": 0.0}, {"kind": VS.PAUSE, "wall": 1.0005}]})
	t.check(not bool(odd["ms_exact"]), "不是整毫秒的秒数标出来")


static func run_hints(t: TestCase) -> void:
	t.begin("提示停留：未收又来一条、孤立的收、正常收")
	var l := C.look(_tl([[VS.HINT, 1000, 0.0, {"id": "a"}], [VS.HINT, 2000, 0.0, {"id": "b"}], [VS.HINT_END, 2500], [VS.HINT_END, 2600],
		[VS.REVEAL, 3000], [VS.LEAVE, 3000]]))
	var oh: Array = l["orig"]["hints"]
	t.check(oh.size() == 2 and oh[0]["dwell"] == null, "原：第一条被顶掉，停留留空")
	_near(t, oh[1]["dwell"], 0.5, "第二条停留 0.5")
	t.eq(String(l["mine"]["hints"][0]["status"]), "replaced", "重算：标 replaced")
	t.eq(int(l["mine"]["orphan_hint_end"]), 1, "多出一条收")
	t.check((l["notes"] as Array).any(func(s: Variant) -> bool: return String(s).contains("未收就来了下一条")), "注明顶掉")
	_clean(t, l, "提示")


static func run_clock_back(t: TestCase) -> void:
	t.begin("墙钟回退（防御；宿主用 ticks_msec 不会回退）：原把回退后的段重算，重算按最大时刻，差异列出不改")
	var l := C.look(_tl([[VS.PAUSE, 2000], [VS.PLAY, 1500], [VS.REVEAL, 3000], [VS.LEAVE, 3000]]))
	_near(t, l["orig"]["presentation_elapsed"], 3.5, "原：2 + 1.5 = 3.5（比墙上 3 秒多）")
	_near(t, l["mine"]["presentation_elapsed"], 3.0, "重算：0~2 放、回退那刻停 0、2~3 放 = 3")
	t.eq(int(l["mine"]["clock_back"]), 1, "回退一次")
	t.check((l["compare"]["diffs"] as Array).has("presentation_elapsed"), "差异列出")


static func run_host_untouched(t: TestCase) -> void:
	t.begin("看过不改：时间线与原记录看前看后一样，重复看结果一样")
	var tl := _tl([[VS.PAUSE, 1000], [VS.FOCUS_OUT, 1200], [VS.FOCUS_IN, 1800], [VS.PLAY, 2000], [VS.REVEAL, 3000], [VS.LEAVE, 3300]])
	var before := JSON.stringify(tl)
	var a := C.look(tl)
	var b := C.look(tl)
	t.eq(JSON.stringify(tl), before, "时间线没改")
	t.eq(JSON.stringify(a), JSON.stringify(b), "两次结果一样")
	t.eq(a["orig"]["before"], {"coins": 3}, "战前状态原样")
