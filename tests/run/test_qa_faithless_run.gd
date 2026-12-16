## QA-Faithless-Choice（L1-04 实局接入增量，修复线）：无信者的专属牌和 P07 其余候选挂同一个试验开关（[member GameSettings.earth_trial]），默认关。
## 同槽同种子开关两路：关着时选「无信者」不记旗标，出发不写本趟记录，6 级质变位照原样（不摆专属牌），求饶照原；
## 关之前留下的旗标也不生效。开着照 L1-04 原样：明确选了才生效。
extends RefCounted

const T := preload("res://tests/run/test_p07_faithless_run.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _flow(c: TestSupport.Content, on: bool) -> GameFlow:
	var f := T._flow(c)
	f.settings.earth_trial = on
	return f


static func run_default_off(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 默认关闭：开关关着选「无信者」不记旗标、不写本趟记录、6 级位照原样；关前留下的旗标不生效；开着照原")
	var c := T._content()
	t.check(not GameSettings.new().earth_trial, "试验开关默认关")
	var rows := {}
	for on in [false, true]:
		var f := _flow(c, on)
		t.check(f.choose_god(&""), "%s：万神院里点「无信者」照样选得上" % ("开" if on else "关"))
		var flag := f.meta.flag(P07FaithlessRun.FLAG)
		var run := T._begin(c, f)
		if run == null:
			t.check(false, "开局")
			return
		var lv := LevelModule.of(run)
		T._walk(run)
		T._to_level(lv, 6)
		T._walk(run)
		var st := P07FaithlessRun.slot(run)
		rows[on] = [flag, run.faithless_run.is_empty(), P07FaithlessRun.why(run), P07FaithlessRun.shown(run), bool(st["open"]), run.run_seed]
		Support.cleanup(T.PREFIX)
	t.eq(rows[false].slice(0, 5), [0, true, P07FaithlessRun.R_OLD, [] as Array[String], false], "关：旗标不记、没有本趟记录（不猜无信）、6 级位不摆专属牌")
	t.eq(rows[true].slice(0, 5), [1, false, "", ["01P2", "01S2"] as Array[String], true], "开：明确无信，6 级位摆两张专属牌")
	t.eq(rows[false][5], rows[true][5], "两路同一个种子（%d）" % int(rows[true][5]))
	# 开着时记下的旗标，之后关了开关：出发也不写记录
	var g := _flow(c, true)
	g.choose_god(&"")
	g.settings.earth_trial = false
	var late := T._begin(c, g)
	t.eq([g.meta.flag(P07FaithlessRun.FLAG), late.faithless_run, P07FaithlessRun.why(late)], [1, {}, P07FaithlessRun.R_OLD], "旗标还在但开关关了：不写记录，照原路")
	# 关着时改选神也不动旗标（不新增写入）
	var h := T._flow(c, &"brute")
	h.settings.earth_trial = false
	h.meta.set_flag(P07FaithlessRun.FLAG, 1)
	t.check(h.choose_god(&"brute"), "关着时选蛮神")
	t.eq(h.meta.flag(P07FaithlessRun.FLAG), 1, "关着时选神：旗标原样，不写")
	Support.cleanup(T.PREFIX)


static func run_coin_steps(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 补金步进（sun-preview）：两牌天平每步 10，最后一步只补缺口；减回下一格；应付变少金币跟着降、变多不加；普通天平照旧")
	var q := {"due": 14, "over": 0}
	var ups: Array = []
	var c := 0
	for _i in 4:
		c = P07FaithlessRun.step_up(c, q, 1000, 10)
		ups.append(c)
	t.eq(ups, [10, 14, 14, 14], "应付 14：0 → 10 → 14，再按不动")
	var downs: Array = []
	for _i in 3:
		c = P07FaithlessRun.step_down(c, q, 10)
		downs.append(c)
	t.eq(downs, [10, 0, 0], "减：14 → 10 → 0")
	var exact: Array = []
	for due in [0, 1, 9, 10, 11, 26]:
		var to := 0
		for _i in 6:
			to = P07FaithlessRun.step_up(to, {"due": due, "over": 0}, 1000, 10)
		exact.append(to)
	t.eq(exact, [0, 1, 9, 10, 11, 26], "应付 0 / 1 / 9 / 10 / 11 / 26：按到底正好补足，不多放")
	t.eq(P07FaithlessRun.step_up(0, {"due": 26, "over": 0}, 7, 10), 7, "钱包只有 7：只放 7")
	t.eq([P07FaithlessRun.fit_coins(26, {"due": 14, "over": 0}), P07FaithlessRun.fit_coins(14, {"due": 26, "over": 0})], [14, 14], "应付 26 → 14：已放 26 降到 14；14 → 26：不自动加")
	t.eq([P07FaithlessRun.step_up(20, {}, 1000, 10), P07FaithlessRun.step_down(20, {}, 10), P07FaithlessRun.fit_coins(30, {})], [30, 10, 30], "普通天平（没有两牌）：每次 10，不夹")
	var was := UiText.lang
	UiText.lang = "zh"
	t.eq(P07FaithlessRun.due_lines({"due": 14, "over": 0}, 10), ["还需补 4 金"] as Array[String], "已放 10：还需补 4")
	t.eq(P07FaithlessRun.due_lines({"due": 14, "over": 0}, 14), ["成交扣 14 金"] as Array[String], "补足：写成交扣多少")
	t.eq(P07FaithlessRun.due_lines({"due": 0, "over": 3}, 0), ["成交扣 0 金", "多出 3，不找零"] as Array[String], "实物超额：扣 0 金、多出不找零")
	UiText.lang = was


static func run_old_save_hint(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 旧档轻提示（sun-and-faithless 第 1 条）：开关开、信仰已开、现在无信也没拜访、没有选择记录才提示；选过即消失；不立旗")
	var m := MetaState.new()
	t.check(P07FaithlessRun.old_save_hint(m, true, true), "旧档：提示")
	t.eq(m.flag(P07FaithlessRun.FLAG), 0, "提示本身不立旗")
	t.eq([P07FaithlessRun.old_save_hint(m, false, true), P07FaithlessRun.old_save_hint(m, true, false)], [false, false], "开关关、信仰没开：不提示")
	m.visiting = &"brute"
	t.check(not P07FaithlessRun.old_save_hint(m, true, true), "拜访着：不提示")
	m.visiting = &""
	P07FaithlessRun.note_choice(m, &"")
	t.check(not P07FaithlessRun.old_save_hint(m, true, true), "点过无信者：不再提示")
	var fac := Pantheon.faction()
	if fac != null:
		m.commissions.arrived[String(fac.id)] = 1
	m.temples.append(&"brute")
	P07FaithlessRun.note_choice(m, &"brute")
	m.pantheon_choice = &"brute"
	t.eq([Pantheon.choice(m), P07FaithlessRun.old_save_hint(m, true, true)], [&"brute", false], "奉着神：不提示")
