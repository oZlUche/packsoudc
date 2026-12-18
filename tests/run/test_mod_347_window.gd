## MOD-347 集中受伤时段与回放实际观看范围（[Mod347Window] [Mod347Config] [Mod347Run]）：短日志测同刻连击、单击过半、取消伤害、
## 并列最短段、无胜方、无伤；观看记录测时段内换倍速、拖动缺段、跳过（按回放屏的记法：跳过记的是末尾）、没走到、没有记录、复现不符；
## 实战多种子独立枚举对照原 decisive_window，原 analyze、日志与观看记录不改。
extends RefCounted

const BE := preload("res://tests/battle/test_battle_experience.gd")


static func _near(t: TestCase, got: Variant, want: float, what: String, tol: float = 0.0005) -> void:
	t.check(got != null and absf(float(got) - want) <= tol, "%s：%s ≈ %s" % [what, str(got), str(want)])


## 短日志：winner 0，败方 1 按 [param rows] = [[时刻, 伤害, 取消?]] 挨打
static func _log(rows: Array, winner: int = 0, dur: float = 10.0) -> BattleResult:
	var r := BattleResult.new()
	r.winner = winner
	r.duration = StatMath.from_float(dur)
	var sorted := rows.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))     # 日志按时刻走
	for x in sorted:
		var extra := {"cancelled": true} if x.size() > 2 and bool(x[2]) else {}
		r.log.append(BE._hit(float(x[0]), int(x[3]) if x.size() > 3 else 1, float(x[1]), extra))
	return r


## 观看记录：[param steps] = [[kind, sim, wall_ms, data?]]，开头 1 倍速在 0 处开始
static func _view(steps: Array, dur: float = 10.0) -> Dictionary:
	var v := ViewingSession.new()
	v.start("t:1", dur, 1.0, 0)
	for s in steps:
		v.note(String(s[0]), float(s[1]), int(s[2]), s[3] if s.size() > 3 else {})
	return v.to_dict()


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关了 / 非布尔只停明细（原 analyze 照回）；未知键原样留；存读只存开关")
	t.eq(Mod347Config.from({}).why(), "", "缺省开")
	t.eq(Mod347Config.from({Mod347Config.KEY: false}).why(), "off", "关")
	t.eq(Mod347Config.from({Mod347Config.KEY: "yes"}).why(), "invalid", "非布尔：invalid")
	var c := Mod347Config.from({Mod347Config.KEY: false, "x.y": 3})
	t.eq(c.unknown, {"x.y": 3}, "未知键原样留")
	t.eq(Mod347Run.restore(Mod347Run.save(c)).to_dict(), c.to_dict(), "存读：开关原样")
	t.eq(Mod347Run.restore({}).why(), "", "没存过：缺省开")
	t.eq(Mod347Run.restore({"mod347": 5}).why(), "", "存坏了：缺省开")
	var r := _log([[1.0, 10.0], [5.0, 60.0]])
	for cfg in [{Mod347Config.KEY: false}, {Mod347Config.KEY: 1}]:
		var off := Mod347Window.look(r, [], 10.0, {}, null, Mod347Config.from(cfg))
		t.check(not off.has("compare") and off.has("orig"), "%s：只回原结果" % str(cfg))
		t.eq(JSON.stringify(off["orig"]), JSON.stringify(BattleExperience.analyze(r, [], 10.0)), "%s：原 analyze 一样" % str(cfg))
	for p in Mod347Run.HOST_POINTS:
		t.check(not String(p["at"]).contains("res://ui"), "接点只写文件路径：%s" % p["at"])


static func run_same_moment(t: TestCase) -> void:
	t.begin("同刻连击：同一时刻三下各 30（共 100）；起止一样，原占比只收够一半那两下（0.6），按时刻范围是 0.9")
	var r := _log([[1.0, 10.0], [5.0, 30.0], [5.0, 30.0], [5.0, 30.0]])
	var c := Mod347Window.compare(r)
	_near(t, c["orig"]["start"], 5.0, "原：从 5")
	_near(t, c["orig"]["end"], 5.0, "原：到 5")
	_near(t, c["orig"]["share"], 0.6, "原：占比 0.6")
	_near(t, c["mine"]["pick"]["share"], 0.9, "枚举：同刻三下全算 0.9")
	t.eq(int(c["mine"]["pick"]["n"]), 3, "枚举：3 下")
	t.eq(c["diffs"], ["share"] as Array[String], "只差占比")
	var l := Mod347Window.look(r, [], 10.0)
	t.check("\n".join(l["evidence"]).contains("不一致：share"), "证据里写出不一致")


static func run_single_and_cancel(t: TestCase) -> void:
	t.begin("单击过半：时段只有一个时刻；取消的伤害（再大）两边都不算，计数列出")
	var r := _log([[1.0, 10.0], [4.0, 60.0], [8.0, 30.0], [6.0, 500.0, true]])
	var c := Mod347Window.compare(r)
	t.check(bool(c["same"]), "和原结果一致（%s）" % str(c["diffs"]))
	_near(t, c["mine"]["pick"]["start"], 4.0, "从 4")
	_near(t, c["mine"]["pick"]["span"], 0.0, "长度 0")
	_near(t, c["mine"]["total"], 100.0, "总量 100（取消的 500 不算）")
	t.eq(int(c["mine"]["cancelled"]), 1, "取消 1 下")
	t.check("\n".join(Mod347Window.look(r, [], 10.0)["evidence"]).contains("取消的伤害 1 下"), "证据列出取消")
	var won := _log([[2.0, 99.0, false, 0], [3.0, 10.0]])
	_near(t, Mod347Window.enumerate(won)["total"], 10.0, "胜方挨的不算")


static func run_ties(t: TestCase) -> void:
	t.begin("并列最短：[1,2] 与 [5,6] 都是 1 秒、各装一半；原只报 [1,2]，枚举两段都列")
	var r := _log([[1.0, 30.0], [2.0, 30.0], [5.0, 30.0], [6.0, 30.0]])
	var c := Mod347Window.compare(r)
	t.eq((c["mine"]["ties"] as Array).size(), 2, "并列 2 段")
	t.check(bool(c["same"]), "取法一致：结束最早那段")
	_near(t, c["orig"]["start"], 1.0, "原从 1")
	t.check(String(c["tie_note"]).contains("并列最短 2 段"), "注明原结果只报一段")


static func run_no_winner_no_damage(t: TestCase) -> void:
	t.begin("无胜方 / 无伤：原返回空，枚举也空并写原因；明细进未知项")
	var draw := _log([[1.0, 10.0]], -1)
	var c := Mod347Window.compare(draw)
	t.check(c["orig"].is_empty() and c["mine"]["pick"].is_empty() and bool(c["same"]), "无胜方：两边都空")
	t.eq(c["mine"]["why"], "no_winner", "原因 no_winner")
	t.check("\n".join(Mod347Window.look(draw, [], 10.0)["unknowns"]).contains("没有胜方"), "未知项：没有胜方")
	var none := _log([[1.0, 0.0], [2.0, 20.0, true]])
	var n := Mod347Window.compare(none)
	t.check(n["orig"].is_empty() and n["mine"]["pick"].is_empty(), "无伤（0 和取消）：两边都空")
	t.eq(n["mine"]["why"], "no_damage", "原因 no_damage")
	t.eq(int(n["mine"]["zero"]), 1, "0 伤害 1 下")


static func run_speed_inside(t: TestCase) -> void:
	t.begin("时段内换倍速：[4,6]，5 处切 2 倍；逐段 1 + 0.5 = 1.5 秒；原 _shown 按开头 1 倍算 2 秒")
	var r := _log([[4.0, 30.0], [6.0, 30.0], [1.0, 10.0], [9.0, 10.0]])
	var w := Mod347Window.enumerate(r)["pick"] as Dictionary
	_near(t, w["start"], 4.0, "时段从 4")
	_near(t, w["end"], 6.0, "到 6")
	var v := _view([[ViewingSession.SPEED, 5.0, 5000, {"speed": 2.0}], [ViewingSession.REVEAL, 10.0, 7500], [ViewingSession.LEAVE, 10.0, 9000]])
	var cov := Mod347Window.coverage(w, v)
	_near(t, cov["shown_sim"], 2.0, "放过 2 秒模拟")
	_near(t, cov["display_sec"], 1.5, "屏上 1.5 秒")
	t.eq(int(cov["speed_changes"]), 1, "换过 1 次")
	var l := Mod347Window.look(r, [], 10.0, v)
	_near(t, l["orig_shown"]["display_sec"], 2.0, "原：按开头倍速 2 秒")
	t.check("\n".join(l["evidence"]).contains("换过倍速 1 次"), "证据写出换倍速")


static func run_seek_gap(t: TestCase) -> void:
	t.begin("拖动缺段：放到 3 时拖到 7（seek 记的是落点）；[4,6] 不知道放没放；原 _shown 不看拖动，照算 2 秒")
	var r := _log([[4.0, 30.0], [6.0, 30.0], [1.0, 10.0], [9.0, 10.0]])
	var w := Mod347Window.enumerate(r)["pick"] as Dictionary
	var v := _view([[ViewingSession.PAUSE, 3.0, 3000], [ViewingSession.SEEK, 7.0, 4000, {"to": 7.0}], [ViewingSession.PLAY, 7.0, 4500],
		[ViewingSession.REVEAL, 10.0, 7500]])
	var cov := Mod347Window.coverage(w, v)
	t.eq((cov["shown"] as Array).size(), 0, "时段里没有确定放过的")
	t.eq((cov["unknown"] as Array).size(), 1, "一段不知道")
	_near(t, cov["unknown"][0]["from"], 4.0, "从 4")
	t.eq(cov["unknown"][0]["kind"], ViewingSession.SEEK, "是拖动")
	var l := Mod347Window.look(r, [], 10.0, v)
	_near(t, l["orig_shown"]["display_sec"], 2.0, "原：照算 2 秒")
	t.check("\n".join(l["unknowns"]).contains("拖动 / 跳过"), "未知项写出")
	var back := _view([[ViewingSession.SEEK, 2.0, 9000, {"to": 2.0}], [ViewingSession.REVEAL, 10.0, 17000]])
	var cb := Mod347Window.coverage(w, back)
	t.check(not (cb["shown"] as Array).is_empty(), "往回拖再放过：确定放过的那段照列")


static func run_skip_as_ui(t: TestCase) -> void:
	t.begin("跳过：回放屏先把时刻设到末尾再记 SKIP，所以 skip_at_sim = 末尾；原 _shown 判成没跳过、整段照算；枚举记成缺段")
	var r := _log([[4.0, 30.0], [6.0, 30.0], [1.0, 10.0]])
	var w := Mod347Window.enumerate(r)["pick"] as Dictionary
	_near(t, w["start"], 4.0, "时段从 4")
	var v := _view([[ViewingSession.SKIP, 10.001, 2000], [ViewingSession.REVEAL, 10.001, 2000]])
	var l := Mod347Window.look(r, [], 10.0, v)
	t.check(not bool(l["orig_shown"]["skipped"]), "原：没跳过（skip_at 在时段之后）")
	_near(t, l["orig_shown"]["display_sec"], 2.0, "原：照算 2 秒")
	var cov: Dictionary = l["coverage"]
	t.eq((cov["shown"] as Array).size(), 0, "枚举：时段没有确定放过的")
	t.eq(cov["unknown"][0]["kind"], ViewingSession.SKIP, "缺段来自跳过")
	var mid := _view([[ViewingSession.SKIP, 5.0, 5000], [ViewingSession.REVEAL, 10.0, 5000]])
	var l2 := Mod347Window.look(r, [], 10.0, mid)
	t.check(bool(l2["orig_shown"]["skipped"]), "手写 skip_at=5（时段中间）：原记跳过")
	_near(t, l2["coverage"]["unknown"][0]["from"], 4.0, "枚举：4 起不知道（前一件在 0，起跳点没记）")


static func run_missing(t: TestCase) -> void:
	t.begin("没走到 / 没有记录 / 没有事件流 / 复现不符")
	var r := _log([[6.0, 30.0], [8.0, 30.0], [1.0, 10.0]])
	var w := Mod347Window.enumerate(r)["pick"] as Dictionary
	var early := _view([[ViewingSession.LEAVE, 7.0, 7000]])
	var cov := Mod347Window.coverage(w, early)
	t.not_null(cov["not_reached"], "看到 7 就走：没走到时段末")
	_near(t, cov["not_reached"]["from"], 7.0, "7 起没放")
	_near(t, cov["shown_sim"], 1.0, "放过 1 秒")
	t.eq(Mod347Window.coverage(w, {})["status"], "no_record", "没有记录")
	t.is_null(Mod347Window.coverage(w, {})["display_sec"], "没有记录：屏上秒数 null")
	t.eq(Mod347Window.coverage(w, {"speeds": [], "skip_at_sim": null})["status"], "no_events", "没有事件流")
	var bad := Mod347Window.look(r, [], 10.0, early, false)
	t.check(bool(bad["reference_only"]), "复现不符：只作参考")
	t.check("\n".join(bad["unknowns"]).contains("复现不符") and "\n".join(bad["orig"]["unknowns"]).contains("只作参考"), "两边都写只作参考")
	t.check("\n".join(Mod347Window.look(r, [], 10.0)["unknowns"]).contains("没有观看记录"), "没有记录：进未知项")
	t.check(not Mod347Window.look(r, [], 10.0).has("cause") and String(Mod347Window.look(r, [], 10.0)["claim"]).contains("不等于唯一败因"), "不写败因")


static func run_real_battles(t: TestCase) -> void:
	t.begin("实战：两份真配装多种子打，独立枚举的起止与总量对得上原结果；原 analyze、日志、观看记录不改")
	var db := BE._items()
	var me := FeelScenarios.player(["longsword", "shortsword"], 100.0, db)
	var foe := FeelScenarios.player(["knife", "salve"], 120.0, db)
	var decided := 0
	var share_diff := 0
	for sd in [3, 7, 11, 21, 33, 45]:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var result := BattleSim.run(me, foe, rng, 30.0, null)
		var before := JSON.stringify(result.to_dict())
		var v := ViewingSession.new()
		v.start("real:%d" % sd, result.duration_sec(), 1.0, 0)
		v.note(ViewingSession.SPEED, result.duration_sec() * 0.5, 3000, {"speed": 2.0})
		v.note(ViewingSession.REVEAL, result.duration_sec(), 6000)
		var vd := v.to_dict()
		var vbefore := JSON.stringify(vd)
		var l := Mod347Window.look(result, [me, foe], 30.0, vd, true)
		var cmp: Dictionary = l["compare"]
		var diffs: Array = (cmp["diffs"] as Array).filter(func(x: String) -> bool: return x != "share")
		t.eq(diffs, [], "种子 %d：起止、总量一致（%s）" % [sd, str(cmp["diffs"])])
		if (cmp["diffs"] as Array).has("share"):
			share_diff += 1
		if not cmp["orig"].is_empty():
			decided += 1
			t.check(String(l["coverage"]["status"]) == "ok" and float(l["coverage"]["shown_sim"]) >= 0.0, "种子 %d：覆盖算得出" % sd)
		t.eq(JSON.stringify(l["orig"]), JSON.stringify(BattleExperience.analyze(result, [me, foe], 30.0, vd, [], true)), "种子 %d：原 analyze 一样" % sd)
		t.eq(JSON.stringify(result.to_dict()), before, "种子 %d：日志没改" % sd)
		t.eq(JSON.stringify(vd), vbefore, "种子 %d：观看记录没改" % sd)
	t.check(decided > 0, "至少一场分出胜负（%d）" % decided)
	t.check(share_diff <= decided, "占比差 %d 场（同刻连击才会差）" % share_diff)
