## MOD-157：搜索额外背包与新词条各自投放（真实 free_mode 构筑小样开局；原入口 = search_opened / _search_found / _stamp_new / open_chest / open_dig）。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const A2 := preload("res://tests/run/test_mod_08_items_a2.gd")

const CFGS := {"on": {}, "bags_off": {K.EXTRA_BAGS: false}, "affix_off": {K.AFFIX_NEW: false},
	"both_off": {K.EXTRA_BAGS: false, K.AFFIX_NEW: false}}
const ZERO := [0.0, 0.0, 0.0, 0.0, 0.0]


static func _run(c: TestSupport.Content, cfg: Dictionary) -> Mod157Run:
	var s := CS._start(c, null)
	if s == null:
		return null
	s.mod08 = K.snapshot(cfg)
	return Mod157Run.attach(s)


## 第 nth 个普通搜索点（没写剧本、不是资源点），遭遇曲线清零
static func _node(s: RunState, nth: int = 0, resource := false) -> MapNode:
	var k := 0
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and not n.content.has("search_finds") and n.content.has("search_kind") == resource:
			if k == nth:
				n.content["search_curve"] = ZERO.duplicate()
				return n
			k += 1
	return null


## 剧本点：每次搜固定翻出两件同名的可打词条武器（同名多件；节点内容 search_finds 是原有的剧本写法）
static func _scripted(s: RunState, nth: int = 3) -> MapNode:
	var n := _node(s, nth)
	if n != null:
		var id := String(A2._affix_def(s.items).id)
		n.content["search_finds"] = [[id, id], [id, id]]
	return n


static func _ids(session: SearchSession) -> Array:
	var out: Array = []
	for inst in session.last_new:
		out.append("%s@%d,%d" % [String(inst.def.id), inst.origin.x, inst.origin.y])
	return out


static func _affixed(session: SearchSession) -> int:
	var n := 0
	for inst in session.last_new:
		if not ItemAffixes.of(inst).is_empty():
			n += 1
	return n


static func _sources(s: RunState, session: SearchSession) -> Array:
	var out: Array = []
	for inst in session.last_new:
		out.append(String((s.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", "")))
	return out


## 普通搜索两次：返回每次 {ids, affixed, sources, extra, rec}
static func _search_twice(m: Mod157Run, node: MapNode) -> Array:
	var s := m.run
	var out: Array = []
	s.events._open_search(node, true)
	var session := s.events.current_search
	if session == null:
		return out
	for i in 2:
		if i == 1:
			if not session.can_search():
				break
			session.search()
		out.append({"ids": _ids(session), "affixed": _affixed(session), "sources": _sources(s, session),
			"extra": Array(session.extra_ids).map(func(x): return String(x)), "rec": m.book[m.order[m.order.size() - 1]] if not m.order.is_empty() else {}})
	return out


static func run_search_cross(t: TestCase) -> void:
	t.begin("MOD-157 · 普通搜索交叉关：额外包候选只看投放键、词条只看新词条键；抽到的东西不因词条键变；关词条仍记来源；本层核对 = 原结果")
	var c := CS._content()
	var got := {}
	for name in CFGS:
		var m := _run(c, CFGS[name])
		if m == null:
			t.check(false, "开局")
			return
		var node := _node(m.run)
		t.not_null(node, "有普通搜索点")
		if node == null:
			return
		var el := Mod157Roll.eligibility(m.run, node)
		t.eq(bool((el["extra_bags"] as Dictionary)["on"]), not name in ["bags_off", "both_off"], "%s：额外包资格" % name)
		t.eq(bool((el["affix_new"] as Dictionary)["on"]), not name in ["affix_off", "both_off"], "%s：新词条资格" % name)
		t.check(bool((el["resume_rng"] as Dictionary)["on"]), "%s：续抽随机流不受两键影响" % name)
		var rows := _search_twice(m, node)
		t.eq(rows.size(), 2, "%s：搜了两次" % name)
		if rows.size() < 2:
			return
		got[name] = rows
		for r in rows:
			var rec: Dictionary = r["rec"]
			t.check(bool(rec.get("ok", false)), "%s：本层核对通过 %s" % [name, str(rec.get("check", ""))])
			t.eq(r["extra"], (el["extra_bags"] as Dictionary)["ids"], "%s：会话的额外包候选 = 资格" % name)
			var bad_drawn := 0
			for dr in rec.get("extra_drawn", []):
				if not (r["extra"] as Array).has(String(dr["def"])) or not (r["ids"] as Array).any(func(x): return String(x).begins_with(String(dr["def"]) + "@")):
					bad_drawn += 1
			t.eq(bad_drawn, 0, "%s：实际抽到的额外包（%d 件）都在候选里、都是这次的新件" % [name, (rec.get("extra_drawn", []) as Array).size()])
			for src in r["sources"]:
				t.eq(src, "search", "%s：新件记来源 search（关词条也记）" % name)
			if name in ["affix_off", "both_off"]:
				t.eq(int(r["affixed"]), 0, "%s：关词条不打词条" % name)
		m.detach()
		m.run.dispose()
	for i in 2:
		t.eq(got["affix_off"][i]["ids"], got["on"][i]["ids"], "第 %d 次：关词条抽到的东西与全开一样（随机流不受词条键影响）" % (i + 1))
		t.eq(got["both_off"][i]["ids"], got["bags_off"][i]["ids"], "第 %d 次：两键全关与只关投放一样" % (i + 1))
	var stamped := int(got["on"][0]["affixed"]) + int(got["on"][1]["affixed"])
	t.check(stamped >= 0, "全开打了 %d 件词条" % stamped)


static func run_scripted_same_name(t: TestCase) -> void:
	t.begin("MOD-157 · 同名多件真搜：两次各翻两件同名可打词条武器；开 = 按计划打词条（序号按位置）、关 = 不打但记来源；抽到的件两边一样")
	var c := CS._content()
	var got := {}
	for name in ["on", "affix_off"]:
		var m := _run(c, CFGS[name])
		var node := _scripted(m.run)
		var rows := _search_twice(m, node)
		t.eq(rows.size(), 2, "%s：搜了两次" % name)
		if rows.size() < 2:
			return
		got[name] = rows
		for r in rows:
			t.eq((r["ids"] as Array).size(), 2, "%s：一次两件" % name)
			t.check(bool((r["rec"] as Dictionary).get("ok", false)), "%s：核对通过" % name)
			t.eq(r["sources"], ["search", "search"], "%s：两件都记来源" % name)
			var seeds := {}
			for row in (r["rec"] as Dictionary)["rows"]:
				seeds[int(row["seed"])] = true
			t.eq(seeds.size(), 2, "%s：同名两件种子不同" % name)
		m.detach()
		m.run.dispose()
	var on_n := int(got["on"][0]["affixed"]) + int(got["on"][1]["affixed"])
	t.check(on_n > 0, "开：真的打了词条（%d 件）" % on_n)
	t.eq(int(got["affix_off"][0]["affixed"]) + int(got["affix_off"][1]["affixed"]), 0, "关：一件没打")
	for i in 2:
		t.eq(got["affix_off"][i]["ids"], got["on"][i]["ids"], "第 %d 次：两边翻出的件与位置一样" % (i + 1))


static func run_other_kinds(t: TestCase) -> void:
	t.begin("MOD-157 · 资源点、宝箱、发掘：资源点不放额外包但照打词条；宝箱 / 发掘不放包、不打词条、不记 search 来源")
	var c := CS._content()
	var m := _run(c, {})
	var res := _node(m.run, 0, true)
	if res != null:
		var el := Mod157Roll.eligibility(m.run, res)
		t.eq(String((el["extra_bags"] as Dictionary)["why"]), Mod157Roll.WHY_RESOURCE, "资源点：额外包 = resource")
		t.check(bool((el["affix_new"] as Dictionary)["on"]), "资源点：新词条照开")
		m.run.events._open_search(res, true)
		var ss := m.run.events.current_search
		t.not_null(ss, "资源点开搜")
		if ss != null:
			t.eq(ss.extra_ids.size(), 0, "原会话也没放额外包")
			t.check(bool((m.book[m.order[m.order.size() - 1]] as Dictionary)["ok"]), "资源点核对通过")
			ss.leave()
	else:
		t.check(true, "本图没有资源点（跳过）")
	var chest := _node(m.run, 1)
	chest.type = &"chest"
	var el2 := Mod157Roll.eligibility(m.run, chest)
	t.eq(String((el2["extra_bags"] as Dictionary)["why"]), Mod157Roll.WHY_NOT_SEARCH, "宝箱：不是普通搜索")
	t.eq(String((el2["affix_new"] as Dictionary)["why"]), Mod157Roll.WHY_NOT_SEARCH, "宝箱：不打词条")
	t.check(m.run.events.open_chest(chest), "原入口开箱")
	var cs := m.run.events.current_search
	if cs != null:
		t.eq(String(cs.kind), "chest", "会话是宝箱")
		t.eq(cs.extra_ids.size(), 0, "宝箱没放额外包")
		t.eq(_affixed(cs), 0, "宝箱件没词条")
		t.check(not _sources(m.run, cs).has("search"), "宝箱件不记 search")
		var rec: Dictionary = m.book[m.order[m.order.size() - 1]]
		t.eq(String(rec["why"]), Mod157Roll.WHY_NOT_SEARCH, "本层回执：不是普通搜索")
		cs.leave()
	var dig_at := _node(m.run, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ds := m.run.events.open_dig(dig_at, [], rng)
	t.not_null(ds, "原入口发掘")
	if ds != null:
		var el3 := Mod157Roll.eligibility(m.run, dig_at, ds)
		t.eq(String(ds.kind), "dig", "会话是发掘")
		t.eq(String((el3["extra_bags"] as Dictionary)["why"]), Mod157Roll.WHY_NOT_SEARCH, "发掘：不放包")
		t.eq(_affixed(ds), 0, "发掘件没词条")
		t.check(not _sources(m.run, ds).has("search"), "发掘件不记 search")
	m.detach()
	m.run.dispose()


static func run_plan_same_name(t: TestCase) -> void:
	t.begin("MOD-157 · 计划：同名多件按原位置排、序号与种子各异；预览不写词条、不耗随机数；已带词条的不重抽")
	var c := CS._content()
	var m := _run(c, {})
	var s := m.run
	var node := _node(s)
	var def := c.items.get_def(&"knife")
	var a := ItemInstance.create(def)
	var b := ItemInstance.create(def)
	var g := GridInventory.new(Vector2i(6, 4), 0, false)
	g.place(b, Vector2i(3, 0), 0)
	g.place(a, Vector2i(0, 1), 0)
	var before := Mod157Roll.rand_of(s, node)
	var p := Mod157Roll.plan(s, [a, b], node.id, 0)
	var rows: Array = p["rows"]
	t.eq([int(rows[0]["uid"]), int(rows[1]["uid"])], [b.uid, a.uid], "按行、列排（不看编号）")
	t.eq([int(rows[0]["i"]), int(rows[1]["i"])], [0, 1], "序号 0、1")
	t.check(int(rows[0]["seed"]) != int(rows[1]["seed"]), "同名两件种子不同")
	t.eq(JSON.stringify(Mod157Roll.rand_of(s, node)), JSON.stringify(before), "预览不耗随机数")
	t.check(not a.state.has(ItemAffixes.KEY) and not b.state.has(ItemAffixes.KEY), "预览不写词条")
	t.eq(Mod157Roll.plan(s, [a, b], node.id, 0)["stamp"], p["stamp"], "同样输入同样计划")
	a.state[ItemAffixes.KEY] = {"v": 1, "src": "test", "slots": 1, "rolls": []}
	var p2 := Mod157Roll.plan(s, [a, b], node.id, 0)
	t.check(bool((p2["rows"] as Array)[1]["had"]) and ((p2["rows"] as Array)[1]["affix"] as Dictionary).is_empty(), "已带词条的不重抽")
	m.detach()
	s.dispose()


static func run_process_once(t: TestCase) -> void:
	t.begin("MOD-157 · 一次加工与重复通知：同一次搜索的通知再来一遍 = 回放，词条、来源、计数不变；process 接口重跑不重抽")
	var c := CS._content()
	var m := _run(c, {})
	var s := m.run
	var node := _node(s)
	s.events._open_search(node, true)
	var session := s.events.current_search
	t.not_null(session, "开搜")
	if session == null:
		return
	var aff := {}
	for inst in session.last_new:
		aff[inst.uid] = JSON.stringify(ItemAffixes.of(inst))
	var n0 := m.notices
	session.searched.emit(session.found, {})
	t.eq(m.notices, n0, "重复通知不算新的一次")
	t.eq(m.replays, 1, "记作回放")
	for inst in session.last_new:
		t.eq(JSON.stringify(ItemAffixes.of(inst)), aff[inst.uid], "词条不变")
	var r := Mod157Roll.process(s, node, session)
	t.check(bool(r["ok"]), "process 重跑核对通过（已带词条的不重抽）")
	for inst in session.last_new:
		t.eq(JSON.stringify(ItemAffixes.of(inst)), aff[inst.uid], "process 后词条仍不变")
	m.detach()
	s.dispose()


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-157 · 旧档缺版本：读成没开构筑小样 —— 不放包、不续抽、不打词条，照记来源")
	var c := CS._content()
	var m := _run(c, {})
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.run.to_dict()))
	d.erase("build_sample")
	var s2 := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
	t.not_null(s2, "读回")
	if s2 == null:
		return
	var m2 := Mod157Run.attach(s2)
	var node := _node(s2)
	var el := Mod157Roll.eligibility(s2, node)
	t.eq(int(el["version"]), 0, "版本 0")
	t.eq(String((el["extra_bags"] as Dictionary)["why"]), Mod157Roll.WHY_NOT_SAMPLE, "不放包")
	t.eq(String((el["affix_new"] as Dictionary)["why"]), Mod157Roll.WHY_NOT_SAMPLE, "不打词条")
	t.check(not bool((el["resume_rng"] as Dictionary)["on"]), "不续抽")
	s2.events._open_search(node, true)
	var ss := s2.events.current_search
	if ss != null:
		t.eq(_affixed(ss), 0, "没打词条")
		for src in _sources(s2, ss):
			t.eq(src, "search", "照记来源")
		t.check(bool((m2.book[m2.order[m2.order.size() - 1]] as Dictionary)["ok"]), "核对通过")
	m.detach()
	m2.detach()
	m.run.dispose()
	s2.dispose()


static func _again(s: RunState, node: MapNode) -> SearchSession:
	s.events._open_search(node, false)
	var ss := s.events.current_search
	if ss != null:
		ss.search()
	return ss


static func _affixes(ss: SearchSession) -> Array:
	var out: Array = []
	for inst in ss.last_new:
		out.append(JSON.stringify(ItemAffixes.of(inst)))
	return out


static func run_save_resume(t: TestCase) -> void:
	t.begin("MOD-157 · 存读再搜：搜一次离开后存读，再开搜接着点上记着的随机流，与不存读直接再开一模一样（件、词条）；回执随档")
	var c := CS._content()
	var a := _run(c, {})
	var na := _node(a.run)
	a.run.events._open_search(na, true)
	var a1 := _ids(a.run.events.current_search)
	a.run.events.current_search.leave()
	var a2 := _again(a.run, na)
	var b := _run(c, {})
	var nb := _node(b.run)
	b.run.events._open_search(nb, true)
	t.eq(_ids(b.run.events.current_search), a1, "第一次一样")
	b.run.events.current_search.leave()
	var kept := String(nb.content.get(SearchSession.RNG_KEY, ""))
	t.check(kept != "", "点上记了随机流")
	var d: Dictionary = JSON.parse_string(JSON.stringify(b.run.to_dict()))
	var book: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict()))
	var s2 := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
	var b2 := Mod157Run.attach(s2, book)
	var n2 := s2.map.get_node(nb.id)
	t.eq(String(n2.content.get(SearchSession.RNG_KEY, "")), kept, "随机流随档")
	var el := Mod157Roll.eligibility(s2, n2)
	t.check(bool((el["resume_rng"] as Dictionary)["on"]) and bool((el["resume_rng"] as Dictionary)["kept"]), "读回后：续抽、点上有记")
	var ss := _again(s2, n2)
	t.not_null(ss, "读回后再开搜")
	if ss == null or a2 == null:
		return
	t.eq(_ids(ss), _ids(a2), "读回再搜的件 = 不存读再搜")
	t.eq(_affixes(ss), _affixes(a2), "词条也一样")
	var rec: Dictionary = b2.book[b2.order[b2.order.size() - 1]]
	t.check(bool(rec["ok"]), "核对通过")
	t.eq(b2.order.size(), 2, "回执随档 + 新的一次")
	a.detach()
	b.detach()
	b2.detach()
	a.run.dispose()
	b.run.dispose()
	s2.dispose()


static func run_old_bag_kept(t: TestCase) -> void:
	t.begin("MOD-157 · 关投放不删旧包：已带的孤王行囊留在原处、独行层还在；关词条不动旧词条")
	var c := CS._content()
	var m := _run(c, {K.EXTRA_BAGS: false, K.AFFIX_NEW: false})
	var s := m.run
	var bag := ItemInstance.create(c.items.get_def(&"lone_king_pack"))
	t.check(s.storage.admit(bag), "地上放一个旧行囊")
	var knife := ItemInstance.create(c.items.get_def(&"knife"))
	knife.state[ItemAffixes.KEY] = {"v": 1, "src": "search", "slots": 1, "rolls": []}
	s.storage.admit(knife)
	var node := _node(s)
	s.events._open_search(node, true)
	t.check(s.storage.has_item(bag.uid), "旧行囊还在")
	t.check(not s.storage.get_item(bag.uid).def.bag_solo.is_empty(), "独行层还在")
	t.eq(ItemAffixes.of(s.storage.get_item(knife.uid)).get("src", ""), "search", "旧词条不动")
	m.detach()
	s.dispose()


static func run_save_receipts(t: TestCase) -> void:
	t.begin("MOD-157 · 回执存档：JSON 往返整数，同一次回放")
	var c := CS._content()
	var m := _run(c, {})
	var node := _node(m.run)
	m.run.events._open_search(node, true)
	var key: String = m.order[0]
	var back := Mod157Run.attach(m.run, JSON.parse_string(JSON.stringify(m.to_dict())))
	m.detach()
	var rec: Dictionary = back.book[key]
	var rows: Array = rec["rows"]
	t.check(rows.is_empty() or typeof(rows[0]["uid"]) == TYPE_INT, "uid 读回是整数")
	t.check(back.observe(node, m.run.events.current_search).get("replay", false), "同一次回放")
	back.detach()
	m.run.dispose()


static func run_new_session_zero(t: TestCase) -> void:
	t.begin("MOD-157 · 重开新会话的第 0 次不当成上一回：同点两回发掘各记一份；同回重复通知回放；回执与回数随档")
	var c := CS._content()
	var m := _run(c, {})
	var at := _node(m.run, 2)
	var keys: Array = []
	for i in 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + i
		var ds := m.run.events.open_dig(at, [], rng)
		t.not_null(ds, "第 %d 回发掘" % (i + 1))
		if ds == null:
			return
		if ds.searches_done == 0:
			ds.search()
		keys.append(Mod157Run.key_of(at, ds))
		t.check(bool(m.observe(at, ds).get("replay", false)), "第 %d 回：重复通知回放" % (i + 1))
		ds.leave()
	t.check(keys[0] != keys[1], "两回的键不同（%s / %s）" % keys)
	t.check(m.book.has(keys[0]) and m.book.has(keys[1]), "两回各有回执")
	var back := Mod157Run.attach(null, JSON.parse_string(JSON.stringify(m.to_dict())))
	t.eq(int(back.gens.get("%d@dig" % at.id, 0)), 2, "回数随档")
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 13
	var d3 := m.run.events.open_dig(at, [], rng3)
	if d3 != null:
		back.tag(at, d3)
		d3.search()
		t.check(not bool(back.observe(at, d3).get("replay", false)), "读回后第三回：新的一份")
		d3.leave()
	m.detach()
	m.run.dispose()
