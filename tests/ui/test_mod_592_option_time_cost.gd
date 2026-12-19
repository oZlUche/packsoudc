## MOD-592：休息营地物件与普通事件选项在确认前写的扣时，对照实际行动账、倒计时差、事件结算次数。真实游戏屏（自由模式、种子 7、关猎手）。
## 自然：营地（篝火 / 帐篷 / 路标）、搜索点；布置：来回走到取整边界；构造：事件挂到事件点、帐篷两个原地耗时、暂停倒计时。
extends RefCounted

const T := preload("res://tools/mod_592_option_time_cost.gd")
const A9 := &"ascension_9"


static func _op(r: Mod592Run, prefix: String) -> Dictionary:
	for o in r.ops:
		if String(o["name"]).begins_with(prefix):
			return o
	return {}


static func _ok_all(t: TestCase, op: Dictionary) -> void:
	var j: Dictionary = op["judge"]
	t.check(bool(j["actions_ok"]), "%s：行动 = 原始耗时" % op["name"])
	t.check(bool(j["countdown_ok"]), "%s：倒计时 = 同一起点期望" % op["name"])
	t.check(bool(j["preview_ok"]), "%s：ActionPreview.waiting = 实际" % op["name"])
	t.check(bool(op["preview_repeat"]), "%s：确认前重复读一致" % op["name"])


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	t.eq(String(Mod592Run.look(Mod592Config.from({}), null, null, 0, "", true, "").get("why", "")), "", "缺省开")
	t.eq(String(Mod592Run.look(Mod592Config.from({Mod592Config.KEY: false}), null, null, 0, "", true, "").get("why", "")), "off", "关")
	t.eq(String(Mod592Run.look(Mod592Config.from({Mod592Config.KEY: 1}), null, null, 0, "", true, "").get("why", "")), "invalid", "非布尔")
	t.eq(Mod592Config.from({Mod592Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod592Run.restore(Mod592Run.save(Mod592Config.from({Mod592Config.KEY: false}))).why(), "off", "存读后仍关")
	t.eq(Mod592Run.restore({}).why(), "", "旧档缺省开")


static func run_parse(t: TestCase) -> void:
	t.begin("可见文字里「倒计时 −N」：全角负号、BBCode、多处、没有")
	t.eq(Mod592Cost.visible_numbers("倒计时 −2，回 2 点体力"), [2] as Array[int], "全角负号")
	t.eq(Mod592Cost.visible_numbers("[color=#fff]倒计时 -3[/color]"), [3] as Array[int], "BBCode + 半角")
	t.eq(Mod592Cost.visible_numbers("倒计时 −1 再 倒计时 −4"), [1, 4] as Array[int], "两处")
	t.eq(Mod592Cost.visible_numbers("离开"), [] as Array[int], "没有")
	var opt := EventOption.new()
	var a := PassTime.new()
	a.actions = 2
	var b := PassTime.new()
	b.actions = 3
	opt.outcomes = [a, b, OpenSearch.new()] as Array[EventOutcome]
	var p := Mod592Cost.parts(opt)
	t.eq([int(p["base"]), int(p["first"]), int(p["count"])], [5, 2, 2], "两个原地耗时：合计 5、第一个 2")
	t.eq(p["follow"], ["开搜索"] as Array[String], "之后另算：开搜索")


static func frame_camp(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("营地（自然，普通 / 进阶九）：篝火对上；回营地后帐篷灰、点了不动；路标取消不耗时也不算结算")
	for diff in [&"normal", A9]:
		var r := Mod592Run.camp(mk, diff)
		t.check(r.ok(), "%s：在图上" % diff)
		var fire := _op(r, "篝火")
		t.check(not fire.is_empty() and bool(fire["took"]), "%s：点了篝火" % diff)
		if not fire.is_empty():
			_ok_all(t, fire)
			t.eq(int(fire["row"]["shown"]), 1, "篝火写倒计时 −1")
			t.eq(int(fire["diff"]["resolved"]), 1, "结算一次")
			t.eq(int(fire["diff"]["rest_used"]), 1, "用掉休息那一份")
		var tent := _op(r, "帐篷")
		t.check(not tent.is_empty() and not bool(tent["row"]["ok"]) and not bool(tent["took"]), "%s：帐篷灰，点了不接" % diff)
		if not tent.is_empty():
			t.check(bool(tent["judge"]["actions_ok"]), "灰的点了什么都没动")
		var post := _op(r, "路标")
		t.check(not post.is_empty() and bool(post["took"]), "%s：点了路标" % diff)
		if not post.is_empty():
			t.eq([int(post["diff"]["clock"]), int(post["diff"]["resolved"])], [0, 0], "路标：不耗时、不发结算")
			t.eq(int(post["after"]["screen"]), int(GameFlow.Screen.MAP), "回地图")
		r.close()


static func frame_round(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("进阶九取整边界（布置起点）：帐篷都写「倒计时 −2」，实际 −2 / −3；预览与期望都跟实际")
	var a := Mod592Run.camp(mk, A9, 0)
	var b := Mod592Run.camp(mk, A9, 1)
	var oa := _op(a, "帐篷")
	var ob := _op(b, "帐篷")
	t.check(not oa.is_empty() and not ob.is_empty(), "两边都点了帐篷")
	if not oa.is_empty() and not ob.is_empty():
		_ok_all(t, oa)
		_ok_all(t, ob)
		t.eq([int(oa["row"]["shown"]), int(ob["row"]["shown"])], [2, 2], "文字都写 2")
		t.eq([int(oa["diff"]["clock"]), int(ob["diff"]["clock"])], [2, 2], "行动都 +2")
		t.eq([int(oa["diff"]["countdown"]), int(ob["diff"]["countdown"])], [2, 3], "倒计时 −2 / −3")
		t.check(bool(oa["judge"]["text_ok"]) and not bool(ob["judge"]["text_ok"]), "首个偏差：多扣边界上文字少报 1")
	a.close()
	b.close()


static func frame_search(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("搜索点（自然）：「搜索（倒计时 −1）」对上、之后另算开搜索；「离开」不耗时、结算一次")
	var s := Mod592Run.search(mk, A9, false)
	var o := _op(s, "搜索点")
	t.check(not o.is_empty(), "点了搜索")
	if not o.is_empty():
		_ok_all(t, o)
		t.check(bool(o["row"]["conditional"]), "标了之后另算")
		t.eq(int(o["after"]["screen"]), int(GameFlow.Screen.SEARCH), "开搜索屏")
	s.close()
	var l := Mod592Run.search(mk, A9, true)
	var ol := _op(l, "搜索点")
	t.check(not ol.is_empty(), "点了离开")
	if not ol.is_empty():
		t.eq([int(ol["diff"]["clock"]), int(ol["diff"]["resolved"])], [0, 1], "离开：不耗时，结算一次")
	l.close()


static func frame_event(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("普通事件（构造挂点）：耗时项对上；体力满时耗时项灰、点了不动；取消项不耗时")
	var e := Mod592Run.event(mk, A9, &"event_clock_oiler", "wait")
	var o := _op(e, "event_clock_oiler")
	t.check(not o.is_empty() and String(o["tag"]) == "构造", "构造：挂到事件点")
	if not o.is_empty():
		_ok_all(t, o)
		t.eq(int(o["diff"]["resolved"]), 1, "结算一次")
	e.close()
	var f := Mod592Run.event(mk, A9, &"event_field_stretcher", "wait", 30)
	var of := _op(f, "event_field_stretcher")
	t.check(not of.is_empty() and bool(of["took"]), "体力没满：能选")
	if not of.is_empty():
		_ok_all(t, of)
		t.check(int(of["diff"]["vit"]) > 0, "回了体力")
	f.close()
	var g := Mod592Run.event(mk, A9, &"event_field_stretcher", "wait")
	var og := _op(g, "event_field_stretcher")
	t.check(not og.is_empty() and not bool(og["row"]["ok"]) and not bool(og["took"]), "体力满：灰，点了不接")
	if not og.is_empty():
		t.check(bool(og["judge"]["actions_ok"]), "什么都没动")
		t.check(String(og["row"]["why"]) != "", "有原因")
	g.close()
	var c := Mod592Run.event(mk, A9, &"event_clock_oiler", "free")
	var oc := _op(c, "event_clock_oiler")
	t.check(not oc.is_empty(), "点了不碰机关")
	if not oc.is_empty():
		t.eq([int(oc["diff"]["clock"]), int(oc["diff"]["countdown"])], [0, 0], "取消：不耗时")
	c.close()


static func frame_built(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("构造：帐篷两个原地耗时（文字只报第一个）；暂停倒计时（文字仍写倒计时）")
	var d := Mod592Run.double_wait(mk, A9)
	var od := _op(d, "帐篷")
	t.check(not od.is_empty(), "点了帐篷")
	if not od.is_empty():
		_ok_all(t, od)
		t.eq([int(od["row"]["shown"]), int(od["diff"]["clock"])], [2, 5], "文字 2、实际行动 5")
		t.check(not bool(od["judge"]["text_ok"]), "文字少报")
	d.close()
	var n := Mod592Run.no_countdown(mk)
	var on := _op(n, "帐篷")
	t.check(not on.is_empty(), "点了帐篷")
	if not on.is_empty():
		t.eq(int(on["diff"]["clock"]), 2, "行动照走 2")
		t.eq(int(on["diff"]["countdown"]), -1, "没有倒计时可扣")
		t.eq(int(on["row"]["shown"]), 2, "文字仍写倒计时 −2")
	n.close()


static func frame_catalog(t: TestCase, root: Window) -> void:
	t.begin("原始效果表：带原地耗时的选项都只有一个耗时项；只有搜索接后续")
	var r := Mod592Run.open(T.make_game(root), "m592_cat_t", &"")
	var rows := Mod592Cost.catalog(r.run.events.event_defs)
	t.check(rows.size() >= 10, "列出来了")
	var multi := rows.filter(func(x: Dictionary) -> bool: return int(x["count"]) > 1)
	t.eq(multi.size(), 0, "现有数据没有两个原地耗时的选项")
	var follow := rows.filter(func(x: Dictionary) -> bool: return not (x["follow"] as Array).is_empty())
	t.check(follow.all(func(x: Dictionary) -> bool: return String(x["event"]).begins_with("search")), "接后续的只有搜索")
	r.close()
