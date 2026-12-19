## MOD-376：原地等待的倒计时与危险提示（[Mod376WaitCheck]）。同一局上预览（存档文本不变），独立副本上走原等待入口，
## 逐项对倒计时、行动点、侵蚀推进、一定 / 可能的损失、看得见的猎手；零行动、跨档、一次与分段、倒计时关闭、无猎手与看不见的猎手、一局中途结束。
extends RefCounted

const AP := preload("res://tests/run/test_action_preview.gd")
const W := preload("res://core/run/calibration/mod_376/mod376_wait_check.gd")


static var _c = null


## 和 [code]test_action_preview._run[/code] 一样开局，另带上猎手定义（那边传的是空表，猎手出不来）
static func _start(s: int, asc: StringName = &"ascension_9") -> RunState:
	if _c == null:
		_c = TestSupport.load_content("free_mode", ["hunter_defs"])
	var d := AP.Asc._by_id(asc)
	var run := RunState.start(_c.chapter, s, _c.items, _c.enemies, _c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d,
		_c.hunter_defs) if d != null else null
	if run != null and run.phase == RunState.Phase.PICK_SPAWN:
		for id in run.map.node_ids():
			if run.map.get_node(id).type == &"spawn" and run.pick_spawn(id):
				break
	return run


static func _check(t: TestCase, run: RunState, actions: int, tag: String) -> Dictionary:
	var q := W.quote(run, actions)
	t.check(bool(q["untouched"]) and bool(q["same_twice"]), tag + "：预览前后存档逐字一样、两次预览一样")
	var real := W.wait_real(W.copy(run), actions)
	var c := W.compare(q, real)
	var bad: Array = (c["rows"] as Array).filter(func(r): return not bool(r["ok"])).map(func(r): return "%s 要 %s 得 %s" % [r["key"], r["want"], r["got"]])
	t.eq(bad, [], tag + "：逐项对上")
	t.check(bool(W.text_ok(q, real["before"])["ok"]), tag + "：浮窗分必然 / 可能、不说看不见的")
	return {"q": q, "real": real, "c": c}


static func run_zero(t: TestCase) -> void:
	t.begin("MOD-376 · 零行动：没有预览；原入口等 0 什么都不动")
	var run := _start(5)
	t.check(run != null, "开局")
	t.eq(ActionPreview.waiting(run, 0), {}, "等 0：没有预览")
	t.eq(ActionPreview.waiting(run, -2), {}, "负数：没有预览")
	var before := RunSave.to_text(run)
	run.travel.wait(0)
	t.eq(RunSave.to_text(run), before, "等 0：存档不变")


static func run_cross_band(t: TestCase) -> void:
	t.begin("MOD-376 · 跨档：进阶七 9 点等 1 扣 2（按累计取整）；离侵蚀推进差 1 时等 3 跨一档")
	var run := _start(5, &"ascension_7")
	run.travel.clock.total = 9
	var r := _check(t, run, 1, "9 点等 1")
	t.eq(int(r["q"]["p"][ActionPreview.COUNTDOWN]), 2, "倒计时扣 2（9×1.1=9 → 10×1.1=11）")
	var field: ErosionField = run.travel.erosion
	t.check(field != null and field.mechanic != null, "有侵蚀")
	run.travel.clock.total = field.next_at_action - 1
	var bands0 := field.eroded_bands
	r = _check(t, run, 3, "侵蚀前 1 点等 3")
	t.eq(int(r["real"]["after"]["bands"]), bands0 + 1, "实走推进一档")
	t.eq(int(r["q"]["bands"]), bands0 + 1, "预览算的也是这一档")


static func run_eroded_loss(t: TestCase) -> void:
	t.begin("MOD-376 · 全图侵蚀：站着等，一定扣的体力 / 金币和实扣一样，有概率的落在必然～必然 + 可能之间；道具层不算（待着不算走进）")
	var hit := 0
	for s in [3, 7, 11, 19]:
		var run := _start(s)
		if run.travel.erosion == null:
			continue
		run.travel.erosion.eroded_bands = run.travel.erosion.max_band
		if run.wallet != null:
			run.wallet.earn(50, &"test")
		var r := _check(t, run, 2, "种子 %d" % s)
		var p: Dictionary = r["q"]["p"]
		if int(p[ActionPreview.VITALITY]) + int(p[ActionPreview.VITALITY_MAYBE]) + int(p[ActionPreview.MONEY]) + int(p[ActionPreview.MONEY_MAYBE]) > 0:
			hit += 1
		t.eq(int(p[ActionPreview.ITEM_LAYER]), 0, "种子 %d：等待不报道具侵蚀" % s)
		var move := ActionPreview.of(run, [run.travel.available_moves()[0]] as Array[int])
		t.check(int(move[ActionPreview.DISTANCE]) > 0 and int(p[ActionPreview.DISTANCE]) == 0, "种子 %d：移动报价有距离，等待没有" % s)
	t.check(hit > 0, "至少一个种子有侵蚀损失（%d）" % hit)


static func run_split(t: TestCase) -> void:
	t.begin("MOD-376 · 一次等 3 与分 3 次各等 1：倒计时、行动点、侵蚀档合计一样；猎手每次等待走一步，分段多走两步")
	var run := _start(9, &"ascension_3")
	if run.hunters != null and not run.hunters.has_spawned:
		run.hunters.spawn()
	run.travel.clock.total = 9
	var one := W.copy(run)
	var moved_one := [0]
	one.hunters.changed.connect(func(): moved_one[0] += 1)
	var q1 := W.quote(one, 3)
	var r1 := W.wait_real(one, 3)
	var three := W.copy(run)
	var cd_sum := 0
	var act_sum := 0
	var moved_three := [0]
	three.hunters.changed.connect(func(): moved_three[0] += 1)
	for i in 3:
		var q := W.quote(three, 1)
		cd_sum += maxi(0, int(q["p"][ActionPreview.COUNTDOWN]))
		act_sum += int(q["p"][ActionPreview.ACTIONS])
		var r := W.wait_real(three, 1)
		t.check(bool(W.compare(q, r)["ok"]), "第 %d 段逐项对上" % (i + 1))
	t.eq([act_sum, cd_sum], [int(q1["p"][ActionPreview.ACTIONS]), maxi(0, int(q1["p"][ActionPreview.COUNTDOWN]))], "分段合计 = 一次（倒计时按累计取整，不会多扣）")
	t.eq(W.state(three)["bands"], r1["after"]["bands"], "侵蚀档一样")
	t.eq(W.state(three)["total"], r1["after"]["total"], "行动钟一样")
	t.eq(moved_three[0], 3, "分段：猎手动了 3 回")
	t.eq(moved_one[0], 1, "一次：猎手只动 1 回（等待按次数动，不按行动点数）")
	t.eq(int(q1["p"][ActionPreview.ACTIONS]), 3, "一次等 3：行动点 3")


static func run_countdown_off(t: TestCase) -> void:
	t.begin("MOD-376 · 倒计时关闭：预览不写倒计时，实走也不扣；行动钟照走")
	var run := _start(5, &"ascension_7")
	t.check(run.set_module_enabled(&"countdown", false), "关掉倒计时")
	var r := _check(t, run, 2, "倒计时关")
	t.eq(int(r["q"]["p"][ActionPreview.COUNTDOWN]), -1, "预览：没有倒计时")
	t.eq(int(r["q"]["p"][ActionPreview.ACTIONS]), 2, "行动点照算 2")
	t.check(not String(r["q"]["lines"]).contains(UiText.t("preview.countdown").get_slice("%", 0)) or UiText.t("preview.countdown").get_slice("%", 0) == "", "浮窗不写倒计时")


static func run_hunters(t: TestCase) -> void:
	t.begin("MOD-376 · 猎手：没出现时不说；出现后只说看得见的，看不见的贴到身边也不说名字")
	var run := _start(9, &"ascension_3")
	t.check(run.hunters != null and not run.hunters.has_spawned, "还没出现")
	var r := _check(t, run, 1, "没出现")
	t.eq(r["q"]["p"][ActionPreview.HUNTERS], [], "没出现：不说")
	run.hunters.spawn()
	t.check(not run.hunters.alive().is_empty(), "出现了 %d 个" % run.hunters.alive().size())
	var far := W.state(run)
	t.check((far["hunters"] as Array).any(func(h): return not bool(h["visible"])), "出现时在远处：看不见")
	r = _check(t, run, 1, "远处看不见")
	t.eq(r["q"]["p"][ActionPreview.HUNTERS], [], "看不见：不说")
	var here := run.travel.current_id
	var next: int = run.travel.available_moves()[0]
	for h in run.hunters.alive():
		h.node_id = next
	var s := W.state(run)
	var visible: Array = (s["hunters"] as Array).filter(func(h): return bool(h["visible"]))
	var hidden: Array = (s["hunters"] as Array).filter(func(h): return not bool(h["visible"]))
	r = _check(t, run, 1, "贴到隔壁")
	var named: Array = r["q"]["p"][ActionPreview.HUNTERS]
	t.check(not visible.is_empty(), "贴到隔壁：进了近距离，看得见 %d 个" % visible.size())
	t.eq(named.size(), visible.size(), "看得见的都说「可能遭遇」")
	for h in hidden:
		if not visible.any(func(v): return v["name"] == h["name"]):
			t.check(not named.has(h["name"]), "看不见的 %s 不说" % h["name"])
	t.eq(here, run.travel.current_id, "预览没挪人")


static func run_ended(t: TestCase) -> void:
	t.begin("MOD-376 · 一局中途结束：倒计时只剩 1 时等 3，等完倒计时归零当场失败；只核已经发生的（行动点、倒计时、侵蚀），猎手那项不核")
	var run := _start(5, &"ascension_7")
	var cd := CountdownModule.of(run)
	t.check(cd != null and cd.has_countdown(), "有倒计时")
	while cd.left() > 1:
		run.travel.clock.total += 1
	var q := W.quote(run, 3)
	var real := W.wait_real(W.copy(run), 3)
	var c := W.compare(q, real)
	t.check(bool(c["ended"]), "等完这一局结束了")
	t.check(bool(real["after"]["over"]), "失败结算")
	t.eq((c["rows"] as Array).map(func(x): return x["key"]).has("猎手"), false, "结束了不核猎手")
	t.check(bool(c["ok"]), "已经发生的逐项对上")
	t.check(int(q["p"][ActionPreview.COUNTDOWN]) >= 1, "预览写着倒计时要扣 %d（剩 1）" % int(q["p"][ActionPreview.COUNTDOWN]))
