## MOD-168：尸体掉落与搜索收获合并（真实 free_mode 构筑小样开局；原入口 = RunState._offer_loot / NodeEvents._settle_won / RunState.from_dict 的搜索收获）。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const A2 := preload("res://tests/run/test_mod_08_items_a2.gd")


static func _start(c: TestSupport.Content, cfg: Dictionary = {}) -> RunState:
	var s := CS._start(c, null)
	if s != null:
		s.mod08 = K.snapshot(cfg)
	return s


static func _battles(s: RunState) -> Array:
	var out: Array = []
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			out.append(n)
	return out


## 真实掉落：原 _settle_won（掉落 → 赐福 → 尸体 → 进账）
static func _win(s: RunState, n: MapNode) -> void:
	s.events._settle_won(n, &"battle", n.content)


## 真实尸体构造（原 DropResolver.corpse_of），指定掉什么
static func _corpse(s: RunState, n: MapNode, dropped: Array, bags: Array = []) -> GridInventory:
	var d: Array[StringName] = []
	for x in dropped:
		d.append(StringName(String(x)))
	var b: Array[StringName] = []
	for x in bags:
		b.append(StringName(String(x)))
	return DropResolver.corpse_of(n.content, {"dropped": d, "treasure": [] as Array[StringName], "bags": b}, s.items)


static func _affixes(g: GridInventory) -> Dictionary:
	var out := {}
	if g != null:
		for raw in g.items():
			var inst := raw as ItemInstance
			out[str(inst.uid)] = JSON.stringify(inst.state.get(ItemAffixes.KEY, {}))
	return out


static func run_empty(t: TestCase) -> void:
	t.begin("MOD-168 · 空箱：预演 empty，原入口不动、批次不推进、不发待取事件")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	t.not_null(s, "开局")
	if s == null:
		return
	var m := Mod168Run.attach(s)
	var empty := GridInventory.new(Vector2i(4, 3), 0, false)
	t.eq(String(Mod168Haul.plan(s, empty, true)["why"]), Mod168Haul.WHY_EMPTY, "预演 empty")
	var before := s.loot_commits
	var r := m.offer(empty, true)
	t.eq(String(r["why"]), Mod168Haul.WHY_EMPTY, "本层 empty")
	t.eq(s.loot_commits, before, "批次不推进")
	t.check(s.pending_loot == null, "没有待取")
	s.dispose()


static func run_corpse_once(t: TestCase) -> void:
	t.begin("MOD-168 · 真实掉落一次：入口区分新尸体；预演不分配 UID；来源 loot、新词条按原种子只打一次、批次 +1、待取事件一次；重复通知回放")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	t.eq(m.take_over(), 1, "接管原 loot_ready → _offer_loot 直连")
	var ns := _battles(s)
	t.check(ns.size() >= 2, "图上至少两个战斗点")
	var box := {"corpse": null}
	s.events.loot_ready.connect(func(_n: MapNode, cp: GridInventory): box["corpse"] = cp)
	var counter := ItemInstance._next_uid
	var c0 := s.loot_commits
	_win(s, ns[0])
	var rec: Dictionary = m.book[m.order[0]] if not m.order.is_empty() else {}
	t.check(bool(rec.get("ok", false)), "核对通过 %s" % str(rec.get("check", "")))
	t.eq(String((rec.get("batch", {}) as Dictionary).get("kind", "")), Mod168Haul.KIND_CORPSE, "新尸体批次")
	t.eq(s.loot_commits, c0 + 1, "批次 +1")
	t.eq(int(rec.get("events", 0)), 1, "待取事件一次")
	t.check(ItemInstance._next_uid >= counter, "UID 只由原掉落分配")
	for row in rec.get("rows", []):
		t.eq(String((s.item_sources.get(str(row["uid"]), {}) as Dictionary).get("source", "")), "loot", "uid %d 来源 loot" % int(row["uid"]))
	var aff := _affixes(s.pending_loot)
	var again := m.offer(box["corpse"], true)
	t.check(bool(again.get("replay", false)), "同一份再通知 = 回放")
	t.eq(s.loot_commits, c0 + 1, "回放不推进批次")
	t.eq(_affixes(s.pending_loot), aff, "回放不重打词条")
	m.give_back()
	s.dispose()


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-168 · 同名异件：两件同定义各按摆放顺序取种子，各自预演 = 实打；UID 各异")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	var def := A2._affix_def(s.items)
	t.not_null(def, "有可打词条的定义")
	if def == null:
		return
	var n: MapNode = _battles(s)[0]
	var cp := _corpse(s, n, [def.id, def.id])
	var p := Mod168Haul.plan(s, cp, true)
	t.check(bool(p["uid_counter_kept"]), "预演不分配 UID")
	var seeds := {}
	for r in p["rows"]:
		seeds[int(r["seed"])] = true
	t.eq(seeds.size(), 2, "两件两个种子")
	var r := m.offer(cp, true)
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.eq((r["rows"] as Array).size(), 2, "两件")
	t.check(int(r["rows"][0]["uid"]) != int(r["rows"][1]["uid"]), "UID 各异")
	s.dispose()


static func run_two_in_a_row(t: TestCase) -> void:
	t.begin("MOD-168 · 连续两场不拿：第二份并进第一份；只给新的一批打词条，旧的一批词条与来源不动；并箱尺寸与落点 = 预演")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	m.take_over()
	var ns := _battles(s)
	_win(s, ns[0])
	var first := _affixes(s.pending_loot)
	var c1 := s.loot_commits
	_win(s, ns[1])
	var rec: Dictionary = m.book[m.order[m.order.size() - 1]]
	t.check(bool(rec["ok"]), "核对通过 %s" % str(rec.get("check", "")))
	t.eq(s.loot_commits, c1 + 1, "第二批 +1")
	for k in first:
		t.eq(_affixes(s.pending_loot).get(k, "gone"), first[k], "第一批 uid %s 词条不动" % k)
	var uids := {}
	for row in rec["rows"]:
		uids[int(row["uid"])] = true
	t.eq(uids.size(), (rec["rows"] as Array).size(), "UID 不重")
	t.eq(s.pending_loot.item_count(), (rec["rows"] as Array).size(), "一件不丢")
	m.give_back()
	s.dispose()


static func run_grow(t: TestCase) -> void:
	t.begin("MOD-168 · 放不下扩高：两份合起来超出收获箱，逐格加高；尺寸与落点 = 预演，原朝向照记")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	var many: Array = []
	for i in 14:
		many.append(&"ration")
	var a := LootPacker.board_of(_ids(many), Vector2i(6, 6), s.items)
	var b := LootPacker.board_of(_ids(many), Vector2i(6, 6), s.items)
	t.check(m.offer(a, true)["ok"], "第一份")
	var p := Mod168Haul.plan(s, b, true)
	t.check(bool((p["merged"] as Dictionary)["merge"]), "预演：并箱")
	var r := m.offer(b, true)
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.check(bool(r["grew"]), "加高了（%s）" % str(r["size"]))
	t.eq(r["size"], (p["merged"] as Dictionary)["size"], "尺寸 = 预演")
	t.eq(s.pending_loot.item_count(), 28, "一件不丢")
	t.check(r["rotated"] is Array, "原朝向变化照记（%d 件）" % (r["rotated"] as Array).size())
	s.dispose()


static func _ids(raw: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in raw:
		out.append(StringName(String(x)))
	return out


static func run_bag_background(t: TestCase) -> void:
	t.begin("MOD-168 · 背景包尸体：包与包上的东西一起进待取；并箱时包带内容物整体搬；UID 集合不变")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	var ns := _battles(s)
	var def := A2._affix_def(s.items)
	var cp := _corpse(s, ns[0], [def.id], [&"bag_leather"])
	var r := m.offer(cp, true)
	t.check(bool(r["ok"]), "背景包尸体核对通过 %s（requires_bag=%s）" % [str(r.get("check", "")), str(cp.requires_bag)])
	var cp2 := _corpse(s, ns[1], [def.id], [&"bag_leather"])
	var r2 := m.offer(cp2, true)
	t.check(bool(r2["ok"]), "再来一份背景包尸体：并箱核对通过 %s" % str(r2.get("check", "")))
	t.eq(s.pending_loot.item_count(), (r2["rows"] as Array).size(), "一件不丢")
	s.dispose()


static func run_affix_off(t: TestCase) -> void:
	t.begin("MOD-168 · 关新词条：仍记来源、仍并箱、批次照原规则推进；不打词条")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c, {K.AFFIX_NEW: false})
	var m := Mod168Run.attach(s)
	var def := A2._affix_def(s.items)
	var ns := _battles(s)
	var c0 := s.loot_commits
	t.check(m.offer(_corpse(s, ns[0], [def.id, def.id]), true)["ok"], "第一份")
	var r := m.offer(_corpse(s, ns[1], [def.id]), true)
	t.check(bool(r["ok"]) and bool(r["merged"]), "并箱核对通过")
	t.eq(int(r["stamped"]), 0, "没打词条")
	t.eq(s.loot_commits, c0 + 2, "批次照推进")
	for row in r["rows"]:
		t.eq(String(row["source_after"]), "loot", "来源照记")
	s.dispose()


static func run_gold_off(t: TestCase) -> void:
	t.begin("MOD-168 · 不给战斗金币（economy 置空）：同种子同一点的尸体实物、UID 与词条一样")
	var c := TestSupport.load_content("free_mode")
	var got := []
	for off in [false, true]:
		ItemInstance.reset_uid_counter()
		var s := _start(c)
		var m := Mod168Run.attach(s)
		m.take_over()
		if off:
			s.events.economy = null
		var funds: int = s.wallet.balance
		_win(s, _battles(s)[0])
		var rows: Array = []
		for raw in s.pending_loot.items():
			var inst := raw as ItemInstance
			rows.append([inst.uid, String(inst.def.id), JSON.stringify(inst.state.get(ItemAffixes.KEY, {}))])
		rows.sort()
		got.append(rows)
		if off:
			t.eq(s.wallet.balance, funds, "不给金币：钱没变")
		else:
			t.check(s.wallet.balance > funds, "给金币：钱多了")
		m.give_back()
		s.dispose()
	t.eq(got[1], got[0], "关金币不改实物")


static func run_restore(t: TestCase) -> void:
	t.begin("MOD-168 · 搜索中断同场跨档：存档时有待取尸体 + 开着的搜索收获；读档恢复走本层 = 原读档：UID 集合、来源（搜索件仍 search）、词条不重抽、批次不推进、并箱一致")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	m.take_over()
	_win(s, _battles(s)[0])
	t.not_null(s.pending_loot, "有待取尸体")
	var sn: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and not n.content.has("search_kind"):
			sn = n
			break
	sn.content["search_curve"] = [0.0, 0.0, 0.0, 0.0, 0.0]
	s.events._open_search(sn, true)
	var haul := s.events.current_search.haul_box if s.events.current_search != null else null
	t.check(haul != null and haul.item_count() > 0, "搜索收获箱有东西")
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var book: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var commits := s.loot_commits
	m.give_back()
	var direct := RunState.from_dict(d.duplicate(true), c.chapter, c.items, c.enemies, c.sets)
	var d2: Dictionary = d.duplicate(true)
	var hd: Dictionary = (d2["events"] as Dictionary)["search_haul"]
	(d2["events"] as Dictionary).erase("search_haul")
	var via := RunState.from_dict(d2, c.chapter, c.items, c.enemies, c.sets)
	var m2 := Mod168Run.attach(via, book)
	var hg := GridInventory.from_dict(hd, c.items)
	var r := m2.offer(hg, false)
	t.check(bool(r["ok"]), "恢复核对通过 %s" % str(r.get("check", "")))
	t.eq(String((r["batch"] as Dictionary)["kind"]), Mod168Haul.KIND_RESTORE, "恢复批次")
	t.eq(via.loot_commits, commits, "恢复不推进批次")
	t.eq(direct.loot_commits, commits, "原读档也不推进")
	t.eq(_affixes(via.pending_loot), _affixes(direct.pending_loot), "词条与原读档一致（不重抽）")
	var su: Array = []
	for raw in direct.pending_loot.items():
		su.append((raw as ItemInstance).uid)
	su.sort()
	t.eq(Mod168Haul._uids(via.pending_loot), su, "UID 集合一致")
	t.eq([via.pending_loot.size.x, via.pending_loot.size.y], [direct.pending_loot.size.x, direct.pending_loot.size.y], "并箱尺寸一致")
	var searched := 0
	for row in r["rows"]:
		if String(row["source_before"]) == "search":
			searched += 1
			t.eq(String(row["source_after"]), "search", "搜索件来源仍 search（uid %d）" % int(row["uid"]))
	t.check(searched > 0, "有 %d 件搜索件" % searched)
	t.check(bool(m2.offer(GridInventory.from_dict(hd, c.items), false).get("replay", false)), "同一份收获再恢复 = 回放")
	s.dispose()
	direct.dispose()
	via.dispose()


static func run_stale_and_save(t: TestCase) -> void:
	t.begin("MOD-168 · 凭据过期：预演后待取变了 = stale 不动；回执 JSON 往返后同一批仍回放")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	var ns := _battles(s)
	var def := A2._affix_def(s.items)
	var a := _corpse(s, ns[0], [def.id])
	var p := Mod168Haul.plan(s, a, true)
	s._offer_loot(_corpse(s, ns[1], [&"ration"]), true)
	var r := Mod168Haul.offer(s, a, true, p["ticket"])
	t.eq(String(r["why"]), Mod168Haul.WHY_STALE, "stale")
	t.eq(a.item_count(), 1, "stale 不动")
	var r2 := m.offer(a, true)
	t.check(bool(r2["ok"]), "重看后照办")
	var back := Mod168Run.attach(s, JSON.parse_string(JSON.stringify(m.to_dict())))
	var key: String = back.order[0]
	t.check((back.book[key] as Dictionary).has("rows"), "回执随档")
	t.eq(typeof((back.book[key]["rows"] as Array)[0]["uid"]), TYPE_INT, "uid 读回整数")
	s.dispose()


static func _long_def(s: RunState) -> ItemDef:
	var ids: Array = s.items.ids()
	ids.sort()
	for id in ids:
		var def := s.items.get_def(StringName(String(id)))
		if def != null and not def.is_bag and def.shape != null and def.shape.distinct_rotation_count() > 1 and def.cells_rotated(0).size() == 2:
			return def
	return null


static func run_batch_key(t: TestCase) -> void:
	t.begin("MOD-168 补件 · 批次键 = 档@局@来源种类@点@场次@稳定 UID 集合；同一批再来只回放（不并箱、不推进、不打词条）；换档或换场次 = 另一批")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s, null, 2)
	m.take_over()
	var ns := _battles(s)
	_win(s, ns[0])
	var key: String = m.order[0]
	var b: Dictionary = (m.book[key] as Dictionary)["batch"]
	t.eq(int(b["slot"]), 2, "档位进键")
	t.eq(String(b["run"]), s.run_id, "局进键")
	t.check(String(b["fight"]) != "-", "新尸体有场次 %s" % String(b["fight"]))
	t.check(key.begins_with("2@%s@corpse@" % s.run_id), "键形 %s" % key)
	var corpse := GridInventory.from_dict(s.pending_loot.to_dict(), s.items)
	var commits := s.loot_commits
	var before := _affixes(s.pending_loot)
	var size := s.pending_loot.size
	var r := m.offer(corpse, true)
	t.check(bool(r.get("replay", false)), "同一批再来 = 回放")
	t.eq(s.loot_commits, commits, "回放不推进 loot_commits")
	t.eq(_affixes(s.pending_loot), before, "回放不打词条")
	t.eq(s.pending_loot.size, size, "回放不并箱")
	var b0 := Mod168Haul.batch(s, corpse, true, 2)
	t.eq(String(b0["key"]), key, "同档同场同 UID 集合 = 同键")
	t.check(String(Mod168Haul.batch(s, corpse, true, 3)["key"]) != key, "换档 = 另一批")
	s.tally["battles_won"] = int(s.tally.get("battles_won", 0)) + 1
	t.check(String(Mod168Haul.batch(s, corpse, true, 2)["key"]) != key, "换场次 = 另一批（同 UID 集合、同 loot_commits 也不混）")
	s.tally["battles_won"] = int(s.tally["battles_won"]) - 1
	t.check(String(Mod168Haul.batch(s, corpse, false, 2)["key"]) != key, "换来源种类（恢复）= 另一批")
	m.give_back()
	s.dispose()


static func run_rotation_keep(t: TestCase) -> void:
	t.begin("MOD-168 补件 · 并箱朝向：原并箱按 rot0 起找位，转过的搜索件会被转回；逐件列出原朝向 / 原并箱 / 保向对照，正式规则不改")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var m := Mod168Run.attach(s)
	var def := _long_def(s)
	t.not_null(def, "有两格长条件")
	var pend := GridInventory.new(Vector2i(6, 4), 0, false)
	var inst := ItemInstance.create(def, 0)
	t.check(pend.place(inst, Vector2i(0, 0), 1), "收获箱里这件是转过的（rot 1）")
	s.record_source(inst, "search")
	s.pending_loot = pend
	var corpse := LootPacker.board_of(_ids([&"ration"]), Vector2i(6, 4), s.items)
	var p := Mod168Haul.plan(s, corpse, true)
	var diff: Array = (p["merged"] as Dictionary)["rot_diff"]
	var r := m.offer(corpse, true)
	t.check(bool(r["ok"]), "原入口核对通过 %s" % str(r.get("check", "")))
	var row: Dictionary = {}
	for x in r["rot_diff"]:
		if int(x["uid"]) == inst.uid:
			row = x
	t.check(not row.is_empty(), "朝向差异表列出这件（%s）" % str(r["rot_diff"]))
	if not row.is_empty():
		t.eq(int(row["rot_before"]), 1, "原朝向 1")
		t.eq(int(row["rot_merge"]), s.pending_loot.get_item(inst.uid).rotation, "原并箱实际朝向 = 表里 rot_merge")
		t.check(int(row["rot_merge"]) != 1, "原并箱把它转了（差异，不算通过项）")
		t.eq(int(row["rot_keep"]), 1, "保向对照：原朝向放得下")
		t.check(bool(row["keep_ok"]), "保向对照可行")
		t.eq(String(row["source"]), "search", "搜索件来源仍 search")
	t.eq(r["rot_diff"], diff, "差异表 = 预演")
	t.eq(String((s.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", "")), "search", "并箱后搜索件来源不变")
	for raw in s.pending_loot.items():
		var it := raw as ItemInstance
		if it.uid != inst.uid:
			t.eq(String((s.item_sources.get(str(it.uid), {}) as Dictionary).get("source", "")), "loot", "尸体件来源 loot（uid %d）" % it.uid)
	s.dispose()
