## MOD-647：吃下时记的包倍率与食物翻倍分开核。真局里用实物在普通格、非对口包、对口包之间挪再吃，
## 每个阶段对照宿主的饱食（倍率、剩步）、战前明细和编译差与独立推导；翻倍人工造，单列来源。止于编译。
extends RefCounted

const T := preload("res://tools/mod_647_food_bag_factor.gd")

static var _c: TestSupport.Content = null


static func _content() -> TestSupport.Content:
	if _c == null:
		_c = T.content()
	return _c


static func _row(m: Mod647Run, prefix: String) -> Dictionary:
	for r in m.rows:
		if String(r["label"]).begins_with(prefix):
			return r
	return {}


static func _all_ok(t: TestCase, m: Mod647Run) -> void:
	for r in m.rows:
		t.check(bool(r.get("ok", false)), "%s：宿主 = 推导%s" % [r["label"], "" if bool(r.get("ok", false)) else "（" + "；".join(r["why"]) + "）"])


static func _near(t: TestCase, actual: float, expected: float, tol: float, msg: String) -> void:
	t.check(absf(actual - expected) <= tol, "%s（实得 %s）" % [msg, str(actual)])


static func _mult(r: Dictionary) -> float:
	return float((r["ate"] as Dictionary).get("mult_entry", -1.0))


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停核对；未知键留")
	t.eq(Mod647Config.from({}).why(), "", "缺省开")
	t.eq(Mod647Config.from(null).why(), "", "不是字典 = 缺省")
	t.eq(Mod647Config.from({Mod647Config.KEY: false}).why(), "off", "关")
	t.eq(Mod647Config.from({Mod647Config.KEY: 1}).why(), "invalid", "非布尔")
	t.eq(Mod647Config.from({Mod647Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod647Config.from({Mod647Config.KEY: false}).to_dict(), {Mod647Config.KEY: false}, "原样存")


static func run_calc(t: TestCase) -> void:
	t.begin("独立计算：基础 × 倍率 × 翻倍（急速不翻）；轴不乘")
	var d := ItemDef.new()
	d.combat = CombatProfile.new()
	d.combat.base_stats = {"max_stamina": 80.0, "haste": 0.1}
	d.eat_axes = {&"attack_speed": 3}
	var s := Mod647Calc.stats(d, 1.25, 2.0)
	_near(t, float(s["max_stamina"]), 200.0, 0.001, "80 × 1.25 × 2 = 200")
	_near(t, float(s["haste"]), 0.125, 0.001, "急速只乘包倍率")
	t.eq(Mod647Calc.axes(d), {"attack_speed": 3}, "轴按定义")
	var tot := Mod647Calc.total([[d, 1.25], [d, 1.0]], 2.0)
	_near(t, float(tot["stats"]["max_stamina"]), 360.0, 0.001, "两份 200 + 160")
	t.eq(tot["axes"], {"attack_speed": 6}, "两份轴相加、不乘")
	var bag := ItemDef.new()
	t.check(Mod647Calc.targets(bag, d), "对口标签空 = 全对口")
	bag.bag_target_tags = [&"remedy"] as Array[StringName]
	t.check(not Mod647Calc.targets(bag, d), "只对药剂的包不对食物")


static func run_bags(t: TestCase) -> void:
	t.begin("包对照：普通格 1、非对口包 1、对口包 1.25、移入再移出 1、吃后挪包不变")
	var m := T.open(_content(), "mod647_bags", 7)
	Mod647Scenes.bags(m)
	_all_ok(t, m)
	t.eq(String(_row(m, "A1")["src"]), Mod647Run.NATURAL, "A1 套装口粮 = 自然")
	_near(t, _mult(_row(m, "A1")), 1.0, 0.0001, "普通格 ×1")
	_near(t, _mult(_row(m, "A2")), 1.0, 0.0001, "药水带不对食物 ×1")
	t.eq(String(_row(m, "A2")["ate"]["fx_host"]), "无", "药水带：宿主包效果无")
	_near(t, _mult(_row(m, "A3")), 1.25, 0.0001, "药草囊 ×1.25")
	_near(t, _mult(_row(m, "A4")), 1.0, 0.0001, "移入再移出 ×1")
	_near(t, float(_row(m, "A5")["diff"]["max_hp"]), 25.0, 0.01, "行军军粮生命上限 20 × 1.25 进编译")
	var a5: Array = _row(m, "A5")["host"]
	var a6: Array = _row(m, "A6")["host"]
	t.eq(str(a6), str(a5), "吃下后挪药草囊：已记的份数、倍率、剩步一样")
	_near(t, _mult(_row(m, "A7")), 1.25, 0.0001, "挪过的药草囊照样 ×1.25")
	T.shut(m, "mod647_bags")


static func run_two_same(t: TestCase) -> void:
	t.begin("同类两份先后吃：各记各的倍率和剩步，明细并成一条（两份，剩步取短）")
	var m := T.open(_content(), "mod647_two", 7)
	Mod647Scenes.two_same(m)
	_all_ok(t, m)
	var b3: Dictionary = _row(m, "B3")
	t.eq((b3["host"] as Array).size(), 2, "两份")
	_near(t, float(b3["host"][0]["mult"]), 1.25, 0.0001, "第一份 ×1.25")
	_near(t, float(b3["host"][1]["mult"]), 1.0, 0.0001, "第二份 ×1")
	t.eq((b3["diff"]["notes"] as Array).size(), 1, "明细一条")
	t.eq(int(b3["diff"]["notes"][0]["stacks"]), 2, "明细两份")
	T.shut(m, "mod647_two")


static func run_double(t: TestCase) -> void:
	t.begin("翻倍取得前后：取得前吃的也跟着翻（宿主现读），去掉后都回到不翻")
	var m := T.open(_content(), "mod647_dbl", 7)
	Mod647Scenes.double(m)
	_all_ok(t, m)
	_near(t, float(_row(m, "C1")["diff"]["stats"]["max_stamina"]), 100.0, 0.01, "没翻倍 80 × 1.25")
	_near(t, float(_row(m, "C2")["diff"]["stats"]["max_stamina"]), 200.0, 0.01, "取得翻倍后同一份 200")
	_near(t, _mult(_row(m, "C3")), 1.0, 0.0001, "翻倍不进记下的倍率")
	_near(t, float(_row(m, "C5")["diff"]["stats"]["max_stamina"]), 505.0, 0.01, "去掉翻倍：100 + 80 + 325")
	T.shut(m, "mod647_dbl")


static func run_axes(t: TestCase) -> void:
	t.begin("轴层数不跟包倍率和翻倍放大")
	var m := T.open(_content(), "mod647_ax", 7)
	Mod647Scenes.axes(m)
	_all_ok(t, m)
	t.eq(_row(m, "D1")["diff"]["axes"], {"attack_speed": 3, "damage_taken": 1}, "药草囊 + 翻倍的麦酒仍 3 / 1")
	t.eq(_row(m, "D3")["diff"]["axes"], {"attack_speed": 6, "damage_taken": 2}, "两杯 6 / 2，口粮不动轴")
	_near(t, float(_row(m, "D3")["diff"]["stats"]["max_stamina"]), 200.0, 0.01, "同场口粮数值放大")
	T.shut(m, "mod647_ax")


static func run_expiry(t: TestCase) -> void:
	t.begin("到期：真走图每步各减 1，到 0 那份没了，编译差随之归零")
	var m := T.open(_content(), "mod647_exp", 7)
	Mod647Scenes.expiry(m)
	_all_ok(t, m)
	var last: Dictionary = m.rows[m.rows.size() - 1]
	t.eq((last["host"] as Array).size(), 0, "最后都过期")
	t.eq(last["diff"]["stats"], {}, "编译差归零")
	t.eq(last["diff"]["axes"], {}, "轴归零")
	t.eq(String(last["src"]), Mod647Run.NATURAL, "走步 = 自然")
	T.shut(m, "mod647_exp")


static func run_preview(t: TestCase) -> void:
	t.begin("预览不消耗：预览编译、开战编译、明细行看完宿主状态不变")
	var m := T.open(_content(), "mod647_pv", 7)
	var pv := Mod647Scenes.preview(m)
	for p in pv:
		t.eq(p[2], p[1], "%s：宿主状态不变" % p[0])
	_all_ok(t, m)
	T.shut(m, "mod647_pv")


static func run_refuse(t: TestCase) -> void:
	t.begin("拒绝不吞件：地上的、不能吃的、已吃掉的 —— 返回空，件在原处，份数与吃过几次不变")
	var m := T.open(_content(), "mod647_rf", 7)
	var rf := Mod647Scenes.refuse(m)
	for p in rf:
		t.check(bool(p[3]), "%s：返回空" % p[0])
		t.eq(p[2], p[1], "%s：件还在 %s" % [p[0], p[1]])
		t.eq(p[5], p[4], "%s：份数不变" % p[0])
		t.eq(p[7], p[6], "%s：吃过几次不变" % p[0])
	_all_ok(t, m)
	T.shut(m, "mod647_rf")


static func run_off(t: TestCase) -> void:
	t.begin("开关关 / 非布尔：只停核对，吃照样吃")
	for raw in [{Mod647Config.KEY: false}, {Mod647Config.KEY: "yes"}]:
		var m := T.open(_content(), "mod647_off", 7, raw)
		var pouch := m.put_bag(Mod647Scenes.POUCH)
		var a := m.put_food(Mod647Scenes.RATION, pouch)
		var r := m.eat(a, "关着吃", Mod647Run.MANUAL)
		t.eq(String(r.get("off", "")), "off" if raw[Mod647Config.KEY] is bool else "invalid", "核对停（%s）" % str(raw))
		t.eq(m.food.entries.size(), 1, "宿主照样吃下一份")
		_near(t, float(m.food.entries[0]["mult"]), 1.25, 0.0001, "宿主照样记 ×1.25")
		T.shut(m, "mod647_off")
