## MOD-384：整锅属性抽样与不同锅尺寸的对照。真物品库与真食堂表；改表的情形用复制出来的一份规则（不动正式配方）
extends RefCounted

const X := preload("res://core/run/mod_384/mod384_meal.gd")

static var _db: ItemDatabase = null


static func _items() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


static func _rules() -> CanteenRules:
	return Canteen.load_rules()


## 复制一份规则（表是深拷贝）
static func _copy(entries: Dictionary) -> CanteenRules:
	var r := CanteenRules.new()
	r.entries = entries
	return r


static func _entries() -> Dictionary:
	return _rules().entries.duplicate(true)


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	var off := X.look(_items(), _rules(), {Mod384Config.KEY: false})
	t.check(String(off["why"]) == "off" and int(off["lines"]) > 0, "关：原 lines 照算 %d 行" % int(off["lines"]))
	t.eq(String(X.look(_items(), _rules(), {Mod384Config.KEY: "on"})["why"]), "invalid", "写成字符串：只停明细")
	var cfg := Mod384Config.from({Mod384Config.KEY: false, "a": 1})
	t.eq(cfg.unknown, {"a": 1}, "未知键原样留")
	t.eq(Mod384Run.restore(JSON.parse_string(JSON.stringify(Mod384Run.save(cfg)))).why(), "off", "存读回：关")


static func run_lines(t: TestCase) -> void:
	t.begin("真表：每条线每种边长 —— 原 lines 按 6×6 选优回填小锅 vs 每种尺寸各自选优；6×6 一致，小锅差值分列")
	var rows := X.compare_lines(_items(), _rules())
	t.check(rows.size() == Canteen.STATS.size() * 2, "四种属性 × 两条线 = %d 行" % rows.size())
	var six_ok := true
	var gaps := 0
	var neg := false
	for r in rows:
		if (r["host"] as Dictionary).is_empty():
			continue
		six_ok = six_ok and bool(r["host_in_tie6"]) and float(r["sides"][6]["pick_gap"]) == 0.0
		for side in [4, 5]:
			var g := float(r["sides"][side]["pick_gap"])
			neg = neg or g < 0.0
			if g > 0.0:
				gaps += 1
	t.check(six_ok, "6×6：原选的就是独立选优（并列时在并列里）")
	t.check(not neg, "小锅：各自选优不会比回填差")
	t.check(gaps >= 0, "小锅里 6×6 优胜者不是最优的：%d 处" % gaps)


static func run_fill_layout(t: TestCase) -> void:
	t.begin("每件整锅放：4 / 5 / 6 边长摆位不重叠不越界、塞满（再无空位放得下），原 meal_of 与独立合计逐项相同")
	var bad: Array = []
	var holes := 0
	var n := 0
	for id in _rules().entries:
		var def := _items().get_def(StringName(String(id)))
		var e := Canteen.entry_of(def, _rules())
		if e.is_empty():
			continue
		var first: Array[StringName] = []
		if StringName(e["stat"]) != Canteen.CARRY:
			first = CanteenAudit.BASE_STAPLES
		var s := X.single(def, _items(), _rules(), first)
		for side in CanteenAudit.SIDES:
			var x: Dictionary = s["sides"][side]
			var lay: Dictionary = x["layout"]
			n += 1
			if not bool(x["same"]) or bool(lay["overlap"]) or bool(lay["outside"]) or bool(lay["room_left"]):
				bad.append("%s@%d" % [id, side])
			if int(lay["holes"]) > 0:
				holes += 1
	t.check(n > 0, "共 %d 锅" % n)
	t.eq(bad, [], "全部摆得对、塞满、合计相同")
	t.check(holes >= 0, "其中 %d 锅有塞不进的空格（异形 / 尺寸不整除）" % holes)


static func _odd() -> ItemDef:
	var ids: Array = _rules().entries.keys()
	ids.sort()
	for id in ids:
		var d := _items().get_def(StringName(String(id)))
		if d == null or d.shape == null:
			continue
		var mx := Vector2i.ZERO
		for c in d.cells_rotated(0):
			mx = Vector2i(maxi(mx.x, c.x + 1), maxi(mx.y, c.y + 1))
		if mx.x * mx.y > d.cell_count():
			return d
	return null


static func run_odd_shape(t: TestCase) -> void:
	t.begin("异形食材：空格留着但没有位置还能放；份数与公式")
	var d := _odd()
	if d == null:
		t.skip("表里没有异形食材")
		return
	var s := X.single(d, _items(), _rules(), [])
	for side in CanteenAudit.SIDES:
		var x: Dictionary = s["sides"][side]
		t.check(not bool(x["layout"]["room_left"]), "%s@%d：%d 份、空 %d 格，再放不下" % [d.id, side, int(x["count"]), int(x["layout"]["holes"])])


static func run_cannot_fit(t: TestCase) -> void:
	t.begin("无法放入：1×1 锅先摆主食，这一件 0 份、加 0；2×2 锅放 2×1 以上的")
	var d := _items().get_def(&"sour_wheat")
	var meat: ItemDef = null
	for id in _rules().entries:
		var x := _items().get_def(StringName(String(id)))
		var e := Canteen.entry_of(x, _rules())
		if not e.is_empty() and StringName(e["stat"]) == BattleStats.MAX_STAMINA:
			meat = x
			break
	var pot := CanteenAudit.fill(meat, 1, _items(), [d.id] as Array[StringName])
	var m := Canteen.meal_of(pot, _rules())
	t.eq(int((m["ids"] as Dictionary).get(String(meat.id), 0)), 0, "0 份")
	t.eq(float((m["flat"] as Dictionary).get(String(BattleStats.MAX_STAMINA), 0.0)) + float((m["pct"] as Dictionary).get(String(BattleStats.MAX_STAMINA), 0.0)), 0.0, "加 0")
	t.check(X.meal_same(m, X.my_meal(pot, _rules())), "独立合计相同")


## 两件同形状、同类别的食材（做并列用）
static func _twins() -> Array:
	var ids: Array = _rules().entries.keys()
	ids.sort()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a := _items().get_def(StringName(String(ids[i])))
			var b := _items().get_def(StringName(String(ids[j])))
			if a == null or b == null or a.is_blessed() or b.is_blessed() or OrganTraits.is_organ(a) or OrganTraits.is_organ(b):
				continue
			var ea := _rules().entry(a.id)
			var eb := _rules().entry(b.id)
			if ea.get("category") == eb.get("category") and ea.has("flat") and eb.has("flat") and a.cells_rotated(0) == b.cells_rotated(0):
				return [String(a.id), String(b.id)]
	return []


static func run_tie(t: TestCase) -> void:
	t.begin("并列（复制的表里把两件同形同类的设成一样的值）：原 lines 取表里靠前那件；换表的先后，原选的跟着换")
	var tw := _twins()
	if tw.is_empty():
		t.skip("找不到同形同类的两件")
		return
	var e := _entries()
	var cat := String((e[tw[0]] as Dictionary)["category"])
	var other: Dictionary = {}
	for k in e:
		if String((e[k] as Dictionary).get("category", "")) != cat and not (k in tw):
			other[k] = e[k]
	var a: Dictionary = (e[tw[0]] as Dictionary).duplicate()
	a["flat"] = 900.0
	var b: Dictionary = (e[tw[1]] as Dictionary).duplicate()
	b["flat"] = 900.0
	var ab := other.duplicate()
	ab[tw[0]] = a
	ab[tw[1]] = b
	var ba := other.duplicate()
	ba[tw[1]] = b
	ba[tw[0]] = a
	var key := ""
	for row in X.compare_lines(_items(), _copy(ab)):
		if (row["sides"][6]["own_best"] as Array).size() >= 2:
			key = row["key"]
			t.check(String(row["host"]["id"]) == tw[0] and bool(row["host_first_of_tie6"]), "表里 %s 在前：原取 %s，独立列出并列 %s" % [tw[0], row["host"]["id"], str(row["sides"][6]["own_best"])])
	for row in X.compare_lines(_items(), _copy(ba)):
		if row["key"] == key:
			t.eq(String(row["host"]["id"]), tw[1], "换先后：原取 %s" % tw[1])
	t.check(key != "", "出现了并列")


static func run_empty(t: TestCase) -> void:
	t.begin("空候选（复制的表里拿掉某一类全部）：原 lines 少那几行，独立对照候选 0")
	var e := _entries()
	var keep := {}
	for k in e:
		if String((e[k] as Dictionary).get("category", "")) != String(CanteenRules.FRUIT):
			keep[k] = e[k]
	var host := CanteenAudit.lines(_items(), _copy(keep))
	var mine := X.compare_lines(_items(), _copy(keep))
	var zero := mine.filter(func(r): return int(r["candidates"]) == 0)
	t.check(zero.size() >= 2 and host.size() == mine.size() - zero.size(), "没候选 %d 行，原 lines %d 行" % [zero.size(), host.size()])


static func run_rounding(t: TestCase) -> void:
	t.begin("增益取整：公式（份数 × 单价）与实际的差分列 —— 浮点累加、上限夹住；显示按 0.01")
	var drift := 0
	for id in _rules().entries:
		var def := _items().get_def(StringName(String(id)))
		if Canteen.entry_of(def, _rules()).is_empty():
			continue
		var s := X.single(def, _items(), _rules(), [])
		for side in CanteenAudit.SIDES:
			var x: Dictionary = s["sides"][side]
			if float(x["formula_gap"]) != 0.0:
				drift += 1
				t.check(absf(float(x["formula_gap"])) < 0.001 and snappedf(float(x["value"]), 0.01) == snappedf(float(x["formula"]), 0.01), "%s@%d：浮点差 %s，显示一样" % [id, side, str(x["formula_gap"])])
	t.check(drift >= 0, "浮点累加有差的 %d 锅" % drift)
	var e := _entries()
	var tw := _twins()
	var big: Dictionary = (e[tw[0]] as Dictionary).duplicate()
	big["flat"] = 500.0
	e[tw[0]] = big
	var s2 := X.single(_items().get_def(StringName(tw[0])), _items(), _copy(e), [])
	var x6: Dictionary = s2["sides"][6]
	t.check(float(x6["value"]) == Canteen.CAP_FLAT and float(x6["formula_gap"]) < 0.0, "单价 500（复制表）：6×6 %d 份公式 %s，实际被夹在 %s" % [int(x6["count"]), str(x6["formula"]), str(x6["value"])])


static func run_samples(t: TestCase) -> void:
	t.begin("抽样还原：同种子一锅锅重放（不动全局编号），每条线最高那锅与原 samples 相同；4 / 5 / 6 各 30 锅")
	for side in CanteenAudit.SIDES:
		var r := X.replay_samples(_items(), side, 30, 355, _rules())
		t.eq(r["diff"], [], "%d×%d：最高值相同" % [side, side])
		var ok := true
		for p in r["pots"]:
			ok = ok and not bool(p["layout"]["overlap"]) and not bool(p["layout"]["outside"])
		t.check(ok and (r["pots"] as Array).size() == 30, "30 锅摆位都留着、不重叠")


static func run_uid_counter(t: TestCase) -> void:
	t.begin("原 fill / samples 用正式编号建实例：每放一件全局编号 +1（纯计算也会消耗编号）")
	var def := _items().get_def(&"sour_wheat")
	var before := ItemInstance._next_uid
	var pot := CanteenAudit.fill(def, 4, _items())
	var used := ItemInstance._next_uid - before
	t.check(used >= pot.size(), "4×4 放 %d 件，全局编号用掉 %d 个" % [pot.size(), used])
	var b2 := ItemInstance._next_uid
	X.replay_samples(_items(), 4, 3, 1, _rules())
	var after_mine := ItemInstance._next_uid
	t.check(after_mine - b2 > 0, "重放里的原 samples 也消耗编号 %d 个（重放自己用预览编号）" % (after_mine - b2))
