## MOD-583：一次高耗时操作跨过侵蚀预警 / 推进点前的代价提示。真实游戏屏（自由模式、自然解锁进阶九、种子 7、关猎手），
## 自然：地图走一步、连走、休息营地「倒计时 −2」；人为：高价边、改效果副本、压体力 / 余额、放道具、直接原地等待（对照）
extends RefCounted

const T := preload("res://tools/mod_583_erosion_cost_preview.gd")


static func _op(r: Mod583Run, name: String) -> Dictionary:
	for o in r.ops:
		if String(o["name"]) == name:
			return o
	return {}


static func _row(o: Dictionary, item: String) -> Dictionary:
	for x: Dictionary in o["rows"]:
		if String(x["item"]) == item:
			return x
	return {}


static func _clean(t: TestCase, r: Mod583Run) -> void:
	for o in r.ops:
		var pre: Dictionary = o["pre"]
		if not pre.is_empty():
			t.check(bool(pre["repeat_same"]) and bool(pre["save_same"]) and bool(pre["rng_same"]), "%s：重复预览一致、存档与随机流没动" % o["name"])
	r.close()


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留")
	t.eq(String(Mod583Cost.look(Mod583Config.from({})).get("why", "")), "", "缺省开")
	t.eq(String(Mod583Cost.look(Mod583Config.from({"map.erosion_cost_detail": false})).get("why", "")), "off", "关")
	t.eq(String(Mod583Cost.look(Mod583Config.from({"map.erosion_cost_detail": "1"})).get("why", "")), "invalid", "非布尔")
	t.eq(Mod583Config.from({"map.erosion_cost_detail": true, "zz": 1}).unknown, {"zz": 1}, "未知键留")


static func frame_singles(t: TestCase, root: Window) -> void:
	t.begin("自然单步：差一步到预警不预警；刚到预警当步发预警；跨推进点先推进再结算，扣的体力与浮窗一致")
	var r := Mod583Run.singles(T.make_game(root))
	t.check(r.ok(), "进阶九有侵蚀场")
	var a := _op(r, "差一步到预警")
	t.eq(int(a["after"]["warned_for"]), -1, "差一步：没预警")
	var b := _op(r, "刚到预警")
	t.eq(int(b["after"]["warned_for"]), 0, "刚到预警：预警第 0 档")
	t.check(Mod583Cost.order(b["events"]).contains("预警0剩4"), "预警信号在到点之前")
	t.check(not String(b["visible"]).contains("侵蚀"), "浮窗不提预警")
	var c := _op(r, "跨过推进点")
	t.eq(Mod583Cost.order(c["events"]), "钟+1→推进0→结算@%d深0→到%d" % [int(c["path"][0]), int(c["path"][0])], "信号顺序：钟 → 推进 → 结算 → 到")
	t.eq(Mod583Cost.mismatches(c["rows"]).size(), 0, "预览与实际逐项对上")
	t.check(String(c["visible"]).contains("体力 −1"), "浮窗写了体力 −1")
	_clean(t, r)


static func frame_walk(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("连走：按整条路预览；途经能再进的店会停下，实际少走（预览不变）")
	var w := Mod583Run.walk(mk, false)
	var o := _op(w, "连走三步")
	t.check(not o.is_empty(), "连走了")
	t.check(int(o["pre"]["p"][ActionPreview.ACTIONS]) > int(o["after"]["clock"]) - int(o["before"]["clock"]), "实际耗时少于预览（中途停下）")
	_clean(t, w)
	t.begin("连走三步（只经普通点）与分三次各走一步：落点、结算点相同，终态一样")
	var p := Mod583Run.walk(mk, false, true)
	var s := Mod583Run.walk(mk, true, true)
	var a: Dictionary = _op(p, "连走三步")["after"]
	var b: Dictionary = s.ops[s.ops.size() - 1]["after"]
	for k in ["eclock", "bands", "vit", "money", "at", "countdown"]:
		t.eq(str(a[k]), str(b[k]), "终态 %s 一样" % k)
	t.eq(Mod583Cost.mismatches(_op(p, "连走三步")["rows"]).size(), 0, "连走预览对上")
	_clean(t, p)
	_clean(t, s)


static func frame_rest(t: TestCase, root: Window) -> void:
	t.begin("休息营地「倒计时 −2」：营地文字只写行动数，真实倒计时多扣（进阶七）；跨推进点；等待预览接口与实际对上但界面不用")
	var r := Mod583Run.rest(T.make_game(root), false)
	t.eq(r.ops.size(), 1, "选了原地耗时那项")
	var o: Dictionary = r.ops[0]
	t.check(String(o["visible"]).contains("倒计时 −2"), "营地文字：倒计时 −2")
	var cd := _row(o, "倒计时")
	t.check(int(cd["actual"]) > 2, "实际倒计时多于 2")
	t.eq(int(cd["pred"]), int(cd["actual"]), "等待预览算对了倒计时")
	t.eq(int(o["after"]["bands"]) - int(o["before"]["bands"]), 1, "跨过一个推进点")
	t.check(Mod583Cost.order(o["events"]).begins_with("钟+2→推进"), "先推进再记等待")
	_clean(t, r)


static func frame_costly(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("人为高价边：一步 25 跨三个推进点，中间不预警，只在终点结算一次；对照同 25 点分成来回步扣得多得多")
	var r := Mod583Run.costly(mk)
	var o := _op(r, "高价边一步 25")
	t.eq(int(o["after"]["bands"]) - int(o["before"]["bands"]), 3, "一步推进三档")
	t.check(not Mod583Cost.order(o["events"]).contains("预警"), "一次跨过没有预警")
	t.eq(int(_row(o, "结算次数")["actual"]), 1, "只结算一次")
	t.eq(int(_row(o, "体力")["pred"]), int(_row(o, "体力")["actual"]), "体力对上")
	t.check(String(_row(o, "道具侵蚀")["actual"]).contains("没有"), "预览说一定侵蚀道具，实际没有可侵蚀的")
	var e := _op(r, "高价边一步 60 到终局")
	t.check(bool(e["after"]["total"]), "到终局")
	t.eq(int(_op(r, "终局后再走一步")["after"]["bands"]), int(e["after"]["bands"]), "终局后不再推进")
	var split := Mod583Run.costly_split(mk)
	var so: Dictionary = split.ops[0]
	t.check(int(so["before"]["vit"]) - int(so["after"]["vit"]) > int(o["before"]["vit"]) - int(o["after"]["vit"]), "分成来回步扣的体力更多（每步都结算）")
	t.check(Mod583Cost.order(so["events"]).contains("预警1"), "分步时中间档有预警")
	_clean(t, r)
	_clean(t, split)


static func frame_edges(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("截断与概率：体力截到余量、金币可能截到余额，实际金币按随机")
	var r := Mod583Run.edge_cases(mk)
	var o: Dictionary = r.ops[0]
	t.eq(String(_row(o, "体力")["kind"]), "截断", "体力截断")
	t.eq(String(_row(o, "金币（可能）")["kind"]), "截断", "金币可能截到余额")
	t.check(String(o["visible"]).contains("可能"), "浮窗分「可能」一行")
	_clean(t, r)
	t.begin("随机命中：侵蚀哪件不预告；只剩一件且已 2 / 3 层时中了就毁，预览的「毁坏」仍是不会")
	var a := Mod583Run.items_hit(mk)
	t.check(not String(_row(a.ops[0], "侵蚀了哪件")["actual"]).is_empty(), "侵蚀了一件")
	_clean(t, a)
	var w := Mod583Run.items_hit(mk, true)
	var wo: Dictionary = w.ops[0]
	t.eq(String(_row(wo, "道具毁坏")["pred"]), "不会", "预览：毁坏不会")
	t.eq(int(_row(wo, "道具毁坏")["actual"]), 1, "实际：毁了一件")
	_clean(t, w)
