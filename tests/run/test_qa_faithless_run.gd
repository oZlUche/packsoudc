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
