## MOD-326 事件道具条件与选项禁用原因（[Mod326Config] [Mod326Cond] [Mod326Run]）：真实一局（free_mode，出生点旁事件点）、
## 真实祭坛 / 药摊 / 难民织工与临时条件选项，原 HasItem.check、EventContext.count_item / takeable、EventOption.locked_reason、
## NodeEvents.option_state / choose。棋盘、地面、两处各测同名不同实例、不可取物（锁定 / 独一 / 包）、赐福版、空 ID 加标签、
## 阈值 0 与刚好达标、missing 反选；改持有后再开，比首个禁用原因、实际可选性与容器快照，查询不消耗物品。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _hi(item: StringName, count: int, where: int, takeable := false, missing := false, tag: StringName = &"", family := false) -> HasItem:
	var h := HasItem.new()
	h.item = item
	h.count = count
	h.where = where as HasItem.Where
	h.takeable = takeable
	h.missing = missing
	h.tag = tag
	h.family = family
	return h


## 一个事件，每组条件一个选项（后果空：选了只走完）
static func _def(id: StringName, sets: Array) -> EventDef:
	var def := EventDef.new()
	def.id = id
	def.title = String(id)
	var opts: Array[EventOption] = []
	for conds in sets:
		var a := EventOption.new()
		a.label = "试"
		var req: Array[EventCondition] = []
		for c in conds:
			req.append(c)
		a.requires = req
		opts.append(a)
	def.options = opts
	return def


static func _at(c: TestSupport.Content, def: EventDef) -> Dictionary:
	var f := Pools._run_with(c, def)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"]))}


static func _add(s: RunState, where: String, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id), 0)
	if where == "board":
		s.board.try_add(inst, true)
	else:
		s.storage.admit(inst)
	return inst


static func _blessed(c: TestSupport.Content) -> ItemDef:
	for id in c.items.all_ids():
		var d := c.items.get_def(id)
		if d != null and d.is_blessed() and c.items.get_def(d.blessed_of) != null and not d.is_bag and not d.has_tag(&"unique"):
			return d
	return null


static func _unique(c: TestSupport.Content) -> StringName:
	for id in c.items.all_ids():
		var d := c.items.get_def(id)
		if d != null and d.has_tag(&"unique") and not d.is_bag:
			return id
	return &""


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func _j(o: Dictionary, k: int = 0) -> Dictionary:
	return o["conds"][k] if (o["conds"] as Array).size() > k else {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-326 · 开关：缺省开，关 / 非布尔只停明细，存读，未知键原样")
	t.eq(Mod326Config.from({}).why(), "", "缺省开")
	t.eq(Mod326Config.from({"event.item_condition_detail": false}).why(), "off", "关")
	t.eq(Mod326Config.from({"event.item_condition_detail": []}).why(), "invalid", "非布尔只停明细")
	var cfg := Mod326Config.from({"event.item_condition_detail": false, "z": 2})
	t.eq(cfg.unknown, {"z": 2}, "未知键原样留")
	t.eq(Mod326Run.restore(JSON.parse_string(JSON.stringify(Mod326Run.save(cfg)))).why(), "off", "存读后仍关")
	t.eq(Mod326Run.restore({}).why(), "", "旧档没这键 = 缺省开")
	t.check(Mod326Run.HOST_POINTS.size() >= 4, "列了宿主接点")


static func run_where_counts(t: TestCase) -> void:
	t.begin("MOD-326 · 棋盘 / 地面 / 两处：同名不同实例、锁定不可取、阈值 0 当 1、刚好达标、missing 反选")
	var c := _content()
	var B := HasItem.Where.BOARD
	var G := HasItem.Where.STORAGE
	var A := HasItem.Where.BOTH
	var sets := [[_hi(&"knife", 2, B, true)], [_hi(&"knife", 3, B, true)], [_hi(&"knife", 3, B, false)],
		[_hi(&"knife", 1, G, true)], [_hi(&"knife", 2, G, true)], [_hi(&"knife", 3, A, true)], [_hi(&"knife", 4, A, true)],
		[_hi(&"knife", 0, G, true)], [_hi(&"knife", 5, A, true, true)], [_hi(&"knife", 1, A, true, true)]]
	var st := _at(c, _def(&"t326_where", sets))
	if st.is_empty():
		t.skip("找不到事件点")
		return
	var s: RunState = st["run"]
	var b := _add(s, "board", &"knife")
	var lk := _add(s, "board", &"knife")
	lk.state[ItemInstance.LOCKED_KEY] = true
	var g := _add(s, "ground", &"knife")
	var want := [true, false, true, true, false, true, false, true, true, false]
	var names := ["棋盘 2 件可取", "棋盘 3 件可取", "棋盘 3 件不限可取（锁的也算）", "地上 1 件", "地上 2 件", "两处 3 件可取（刚好达标）",
		"两处 4 件", "地上阈值 0（当 1）", "两处 missing 5（3 < 5 过）", "两处 missing 1（有就不过）"]
	for i in sets.size():
		var o := Mod326Cond.option(s.events, i)
		_ok(t, o, names[i])
		t.eq(bool(o["selectable"]), want[i], "%s：可选 = %s（%d / 需 %d）" % [names[i], str(want[i]), int(_j(o)["n"]), int(_j(o)["need"])])
	var o1 := Mod326Cond.option(s.events, 1)
	t.eq(int(_j(o1)["by_filter"]["takeable"]), 1, "棋盘可取：锁定的那把被可交付过滤排除")
	t.eq(int(_j(o1)["by_filter"]["where"]), 1, "棋盘：地上那把被位置排除")
	t.eq(int(_j(o1)["lose_n"]), 2, "棋盘可扣（按 id 拿走）2 件")
	var o7 := Mod326Cond.option(s.events, 7)
	t.eq(int(_j(o7)["need"]), 1, "阈值 0：实际要 1 件")
	# 改持有后再开：地上那把拿走 → 地上阈值 0 也不过了；棋盘再加一把 → 棋盘 3 件可取达标
	s.storage.remove(g.uid)
	var o7b := Mod326Cond.option(s.events, 7)
	_ok(t, o7b, "拿走地上那把后")
	t.check(not bool(o7b["selectable"]), "地上没刀：阈值 0 也不过（%s）" % String(o7b["first"]))
	t.ne(String(o7b["first"]), "", "禁用原因有一句")
	lk.state.erase(ItemInstance.LOCKED_KEY)
	t.check(bool(Mod326Cond.option(s.events, 1)["selectable"]), "棋盘那把解锁：3 件可取刚好达标")
	s.board.remove(b.uid)
	t.check(not bool(Mod326Cond.option(s.events, 1)["selectable"]), "再拿走一把：差一件不过")


static func run_filters(t: TestCase) -> void:
	t.begin("MOD-326 · 空 ID 加标签、空 ID 任意可取（包不算）、独一物不可取、赐福版家族匹配 != 实际可扣")
	var c := _content()
	var sword := c.items.get_def(&"shortsword")
	var tag: StringName = sword.tags[0] if sword != null and not sword.tags.is_empty() else &""
	var uq := _unique(c)
	var bl := _blessed(c)
	var base: StringName = bl.blessed_of if bl != null else &""
	var sets := [[_hi(&"", 1, HasItem.Where.BOARD, false, false, tag)], [_hi(&"", 1, HasItem.Where.BOTH, true)],
		[_hi(uq, 1, HasItem.Where.BOTH, true)], [_hi(uq, 1, HasItem.Where.BOTH, false)],
		[_hi(base, 1, HasItem.Where.BOTH, false, false, &"", true)], [_hi(base, 1, HasItem.Where.BOTH, false)],
		[_hi(base, 1, HasItem.Where.BOTH, true, true, &"", true)]]
	var st := _at(c, _def(&"t326_filters", sets))
	if st.is_empty():
		t.skip("找不到事件点")
		return
	var s: RunState = st["run"]
	var o0 := Mod326Cond.option(s.events, 0)
	_ok(t, o0, "空 ID + 标签 %s" % String(tag))
	t.check(bool(o0["selectable"]) and int(_j(o0)["n"]) >= 1, "带标签的短剑算（%d 件），别的被标签排除 %d 件" % [int(_j(o0)["n"]), int(_j(o0)["by_filter"]["tag"])])
	var o1 := Mod326Cond.option(s.events, 1)
	_ok(t, o1, "空 ID 任意可取")
	var bag_out := 0
	for r in _j(o1)["rows"]:
		if String(r["out_by"]) == "takeable:bag":
			bag_out += 1
	t.check(bag_out >= 1, "包被可交付过滤排除（%d）" % bag_out)
	if uq != &"":
		_add(s, "ground", uq)
		var o2 := Mod326Cond.option(s.events, 2)
		var o3 := Mod326Cond.option(s.events, 3)
		_ok(t, o2, "独一物可取")
		_ok(t, o3, "独一物不限")
		t.check(not bool(o2["selectable"]) and bool(o3["selectable"]), "独一物：可取不算、不限算")
	else:
		t.skip("没有独一物")
	if bl != null:
		_add(s, "ground", bl.id)
		var o4 := Mod326Cond.option(s.events, 4)
		var o5 := Mod326Cond.option(s.events, 5)
		var o6 := Mod326Cond.option(s.events, 6)
		_ok(t, o4, "赐福版家族")
		_ok(t, o5, "赐福版不开家族")
		_ok(t, o6, "家族 missing")
		var held_base := s.events._event_ctx(st["node"]).count_item(base, 2)
		t.eq(int(_j(o4)["family_n"]), 1, "家族：赐福版 %s 按原件 %s 算一件" % [String(bl.id), String(base)])
		t.eq(int(_j(o4)["lose_n"]), held_base, "家族：实际可按 id 扣的只有原件（%d），赐福版不算" % held_base)
		t.eq(bool(o5["selectable"]), held_base >= 1, "不开家族：赐福版不算")
		t.check(not bool(o6["selectable"]), "家族 missing：有赐福版就不过")
	else:
		t.skip("没有赐福版")


static func run_first_reason_and_choose(t: TestCase) -> void:
	t.begin("MOD-326 · 首个禁用原因、隐藏、实际可选 = 原 choose；查询不消耗；关了直走")
	var c := _content()
	var two := [_hi(&"t326_none", 1, HasItem.Where.BOTH), _hi(&"knife", 9, HasItem.Where.BOTH)]
	var sets := [two, [_hi(&"knife", 1, HasItem.Where.BOTH)]]
	var def := _def(&"t326_first", sets)
	(def.options[0] as EventOption).hide_when_locked = true
	var st := _at(c, def)
	if st.is_empty():
		t.skip("找不到事件点")
		return
	var s: RunState = st["run"]
	var o := Mod326Cond.option(s.events, 0)
	_ok(t, o, "两条都不过")
	t.eq(int(o["first_at"]), 0, "首个禁用原因 = 第一条")
	t.eq(String(o["first"]), (two[0] as HasItem).describe(), "原因是第一条的说明")
	t.check(bool(o["hidden"]), "hide_when_locked：藏起来")
	for i in 3:
		Mod326Cond.option(s.events, 1)
	t.eq(Mod326Cond.option(s.events, 1)["snapshot"], o["snapshot"], "查三次：容器快照不变")
	var r0 := Mod326Cond.choose(s.events, 0)
	t.check(not bool(r0["ok"]) and (r0["diff"] as Array).is_empty() and not bool(r0["changed"]), "禁选：选不上、不动容器（%s）" % str(r0["diff"]))
	var r1 := Mod326Cond.choose(s.events, 1)
	_ok(t, r1, "能选的选上")
	var st2 := _at(c, _def(&"t326_off", [[_hi(&"knife", 1, HasItem.Where.BOTH)]]))
	if not st2.is_empty():
		var r := Mod326Cond.choose(st2["run"].events, 0, Mod326Config.from({"event.item_condition_detail": false}))
		t.check(bool(r["ok"]) and String(r["why"]) == "off", "关：原 choose 直走")


static func run_real_events(t: TestCase) -> void:
	t.begin("MOD-326 · 真实祭坛 / 药摊 / 难民织工：逐件明细 = 原判定，药材刚好 2 件达标、差 1 件不过")
	var c := _content()
	for eid in [&"event_altar", &"event_herbalist", &"event_refugee_weaver"]:
		var def: EventDef = c.events.get(eid, null)
		if def == null:
			t.skip("没有 %s" % String(eid))
			continue
		var st := _at(c, def)
		if st.is_empty():
			t.skip("找不到事件点")
			continue
		var s: RunState = st["run"]
		for i in def.options.size():
			_ok(t, Mod326Cond.option(s.events, i), "%s · %d" % [String(eid), i])
		if eid == &"event_herbalist":
			_add(s, "board", &"dried_herbs")
			var o := Mod326Cond.option(s.events, 1)
			t.check(not bool(o["selectable"]), "药材 1 件：不过（%s）" % String(o["first"]))
			_add(s, "ground", &"dried_herbs")
			o = Mod326Cond.option(s.events, 1)
			_ok(t, o, "药材棋盘 1 + 地上 1")
			t.check(bool(o["selectable"]) or String(o["locked"]) != String(_j(o).get("why", "")), "药材 2 件（两处）：药材条件过（%s）" % String(o["locked"]))
			t.check(bool(_j(o)["passed"]), "药材条件本身过了")
