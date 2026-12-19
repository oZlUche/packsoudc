extends RefCounted
## MOD-377：物品操作分行后的按钮与目标对应。单项后紧跟一对、相邻两对、半宽临界、长标签、尾部落单、带价按钮；
## 窄宽两种布局展开顺序、对象身份、币值与回调目标。回调只在替身仓库上叫，不碰真实交易或销毁。

const K := preload("res://core/run/mod_377/mod377_keys.gd")
const R := preload("res://core/run/mod_377/mod377_rows.gd")


static func _act(id: StringName, label: String = "锁定", pair: StringName = &"", coin: int = -1) -> ItemActions.Action:
	var a := ItemActions.make(id, label, Callable(), false, pair)
	a.coin = coin
	return a


static func _clean(t: TestCase, r: Dictionary, tag: String) -> void:
	t.check(r["same_order"] and (r["dup"] as Array).is_empty() and (r["missing"] as Array).is_empty() and (r["split_pairs"] as Array).is_empty(),
		"%s：展开后顺序与输入同、不漏不重、成对不拆（%s）" % [tag, str([r["same_order"], r["dup"], r["missing"], r["split_pairs"]])])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-377 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(R.detail([_act(&"a")], {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(bool(R.detail([_act(&"a")])["on"]), "缺键：给核查结果")


static func run_shapes(t: TestCase) -> void:
	t.begin("MOD-377 · 单项后紧跟一对、相邻两对、尾部落单：与原排行同")
	var carry := _act(&"carry", "带上")
	var lock := _act(&"lock", "锁定", &"lock")
	var lock_same := _act(&"lock_same", "锁定同类 ×2", &"lock")
	var sell := _act(&"sell", "出售", &"sell", 30)
	var sell_same := _act(&"sell_same", "出售同类 ×2", &"sell", 60)
	var bench := _act(&"bench", "不参战")
	var r1 := R.check([carry, lock, lock_same], R.NARROW, &"carry")
	t.eq(r1["rows"], [["carry"], ["lock", "lock_same"]], "单项后紧跟一对：单项独占一行")
	_clean(t, r1, "单项 + 一对")
	t.check(r1["default_first"], "默认动作在最前")
	var r2 := R.check([lock, lock_same, sell, sell_same], R.NARROW)
	t.eq(r2["rows"], [["lock", "lock_same"], ["sell", "sell_same"]], "相邻两对：各占一行")
	_clean(t, r2, "相邻两对")
	var r3 := R.check([carry, bench, lock], R.NARROW)
	t.eq(r3["rows"], [["carry", "bench"], ["lock"]], "尾部落单：两两并排后最后一颗独占")
	_clean(t, r3, "尾部落单")
	var r4 := R.check([lock, lock_same, bench], R.NARROW)
	t.eq(r4["rows"], [["lock", "lock_same"], ["bench"]], "一对后面单颗落在最后：独占")
	var r5 := R.check([carry, lock, lock_same, sell, sell_same, bench], R.NARROW, &"carry")
	t.eq(r5["rows"], [["carry"], ["lock", "lock_same"], ["sell", "sell_same"], ["bench"]], "仓库一件的全套：单、对、对、单")
	_clean(t, r5, "全套")
	t.check(not bool(R.check([lock, carry], R.NARROW, &"carry")["default_first"]), "默认动作不在最前：单列出来")
	var e := R.check([], R.NARROW)
	t.eq([e["rows"], e["same_order"], e["default_first"]], [[], true, true], "空列表：没有行")


static func run_widths(t: TestCase) -> void:
	t.begin("MOD-377 · 半宽临界、长标签：窄宽两种布局换宽再排，不漏不重")
	t.eq([R.half_of(R.NARROW), R.half_of(R.WIDE)], [177.0, 237.0], "两种半宽")
	var edge := "锁定锁定锁定锁定锁定锁x"     # 11 个汉字 + 1 个半格 = 161，加留白 16 = 177
	var over := edge + "x"
	t.eq(R.label_width(edge) + R.PAD, 177.0, "临界标签正好半宽")
	var a := _act(&"a", edge)
	var b := _act(&"b", "带上")
	t.eq(R.check([a, b], R.NARROW)["rows"], [["a", "b"]], "正好半宽：放得下，并排")
	var c := _act(&"c", over)
	t.eq(R.check([c, b], R.NARROW)["rows"], [["c"], ["b"]], "超出一个半格：这一行拆成两行")
	t.eq(R.check([c, b], R.WIDE)["rows"], [["c", "b"]], "宽布局：同一对并排")
	var long := _act(&"long", "锁定同类锁定同类锁定同类锁定同类锁定同类", &"lock")
	var mate := _act(&"mate", "锁定", &"lock")
	var w := R.rewrap([c, b, long, mate], &"c")
	t.eq([w["narrow"]["rows"], w["wide"]["rows"]], [[["c"], ["b"], ["long"], ["mate"]], [["c", "b"], ["long"], ["mate"]]],
		"窄：超宽那颗拆行；宽：并排。长标签成对两种宽都放不下半宽，拆成两行")
	t.eq([w["narrow"]["split_pairs"], w["wide"]["split_pairs"]], [["lock"], ["lock"]], "长标签让成对的拆到两行：两种宽都单列出来")
	t.check(w["same_sequence"] and w["changed"], "换宽：行变了，展开后的对象序列不变")
	t.check(w["narrow"]["same_order"] and (w["narrow"]["dup"] as Array).is_empty() and (w["wide"]["missing"] as Array).is_empty(), "换宽再排：不漏不重")


static func run_coin(t: TestCase) -> void:
	t.begin("MOD-377 · 带价按钮：币值跟着按钮走；原规则半宽只量字，金币不计入")
	var s := _act(&"sell", "出售", &"sell", 12345)
	var ss := _act(&"sell_same", "出售出售出售出售出售", &"sell", 99)
	t.eq([R.need_of(s), R.need_of(ss)], [102.0, 190.0], "要的宽：字 + 留白 + 金币")
	var r := R.check([s, ss], R.NARROW)
	t.eq(r["rows"], [["sell", "sell_same"]], "只量字时两颗并排")
	t.eq(r["overflow"], ["sell_same"], "算上金币后放不下半宽：单列（交检验线参考）")
	var x := R.expand([s, ss], R.NARROW)
	t.eq([(x[0][0] as Dictionary)["coin"], (x[0][1] as Dictionary)["coin"], (x[0][1] as Dictionary)["width"]], [12345, 99, 177.0], "展开后各颗的币值与给的宽")
	t.eq(R.check([s, ss], R.WIDE)["overflow"], [], "宽布局放得下")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-377 · 原操作提供者：替身仓库上点按钮，按 UID 核目标、回调身份、危险与灰的原因")
	var db := ItemDatabase.new()
	db.load_dir()
	var def := db.get_def(&"longsword")
	var meta := MetaState.new()
	var a := ItemInstance.create(def)
	var b := ItemInstance.create(def)
	t.check(meta.warehouse.try_add(a, true) and meta.warehouse.try_add(b, true), "两把长剑进替身仓库")
	var probe := {"hits": []}
	var do_sell := func(uid: int) -> int:
		(probe["hits"] as Array).append(uid)
		return 1
	var price_of := func(_i: ItemInstance) -> int: return 30
	var quick := ItemActions.make(&"quick", "带上", func(): (probe["hits"] as Array).append(-1))
	var acts: Array = [quick, ItemActions.lock(a, meta.warehouse), ItemActions.lock_same(a, meta.warehouse),
		ItemActions.sell(a, 30, do_sell), ItemActions.sell_same(a, meta.warehouse, price_of, do_sell), ItemActions.bench(a, meta.warehouse)]
	var d := R.rewrap(acts, &"quick")
	t.eq(d["narrow"]["rows"], [["quick"], ["lock", "lock_same"], ["sell", "sell_same"], ["bench"]], "原按钮：单、锁定对、出售对、不参战")
	_clean(t, d["narrow"], "窄")
	_clean(t, d["wide"], "宽")
	t.check(d["same_sequence"], "换宽：对象序列相同")
	var x := R.expand(acts, R.NARROW)
	t.eq([(x[2][0] as Dictionary)["coin"], (x[2][1] as Dictionary)["coin"], (x[2][0] as Dictionary)["danger"], (x[1][0] as Dictionary)["danger"]], [30, 60, true, false],
		"出售 30、出售同类 60（两把各 30）；出售危险、锁定不危险")
	var fired := R.fire(acts.slice(3, 5), R.NARROW, probe)
	var sold: Array = (fired[1] as Dictionary)["targets"]
	sold.sort()
	var want := [a.uid, b.uid]
	want.sort()
	t.eq([(fired[0] as Dictionary)["targets"], sold], [[a.uid], want], "出售对着这一件的 UID；出售同类对着两件")
	t.check(fired.all(func(f: Dictionary) -> bool: return f["fired"] and f["same_callable"]), "排行后的回调与排行前同一个")
	var q := R.fire([quick], R.WIDE, probe)
	t.eq((q[0] as Dictionary)["targets"], [-1], "默认动作的替身回调被叫一次")

	a.set_locked(true)
	var locked := [ItemActions.sell(a, 30, do_sell), ItemActions.sell_same(a, meta.warehouse, price_of, do_sell)]
	var lx := R.expand(locked, R.NARROW)
	t.eq([(lx[0][0] as Dictionary)["enabled"], (lx[0][0] as Dictionary)["reason"], (lx[0][1] as Dictionary)["coin"]], [false, UiText.t("act.locked"), 30],
		"锁着：单卖灰，原因「已锁定」；出售同类只算没锁的那把")
	var lf := R.fire(locked, R.NARROW, probe)
	t.eq([(lf[0] as Dictionary)["fired"], (lf[1] as Dictionary)["targets"]], [false, [b.uid]], "灰的不点；出售同类只对着没锁的 UID")
	b.set_locked(true)
	var all_locked := ItemActions.sell_same(a, meta.warehouse, price_of, do_sell)
	t.eq([all_locked.enabled, all_locked.reason], [false, UiText.t("act.locked")], "全锁：出售同类灰")
	t.eq([a.is_locked_by_player(), b.is_locked_by_player(), meta.warehouse.items().size()], [true, true, 2], "替身仓库里两件都在（没有真实交易）")


static func run_dup(t: TestCase) -> void:
	t.begin("MOD-377 · 同一颗按钮给了两次：排行照排，明细单列重复")
	var a := _act(&"a", "带上")
	var r := R.check([a, a], R.NARROW)
	t.eq([r["rows"], r["dup"]], [[["a", "a"]], ["a"]], "重复的对象：单列")
