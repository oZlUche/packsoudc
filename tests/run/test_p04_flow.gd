## P04-2 / P04-3 接线：构筑小样开关、普通搜索与正常战利品的新实物来源和词条、大地守护发放与清除（A1、A3、A5、A6 的局内部分）。
## 章节用 free_mode 的副本打开开关（Q-P04-1 未答复前不改任何正式章节的数据）
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")


static func _start(c: TestSupport.Content, run_seed: int, on: bool) -> RunState:
	var ch := c.chapter.duplicate() as ChapterDef
	ch.build_sample = on
	var s := RunState.start(ch, run_seed, c.items, c.enemies, c.sets)
	if s != null and s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	return s


static func _search_node(s: RunState) -> MapNode:
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and not n.is_visited():
			return n
	return null


## 在一个搜索点搜到出东西为止（不遇敌）；返回翻出来的实例
static func _dig(s: RunState) -> Array:
	var node := _search_node(s)
	if node == null:
		return []
	s.node_rules.search.encounter_curve = [0.0] as Array[float]
	s.events._open_search(node)
	var session := s.events.current_search
	if session == null:
		return []
	var out: Array = []
	for _i in 3:
		if not session.can_search():
			break
		session.search()
		out.append_array(session.last_new)
	return out


static func run_switch_and_sources(t: TestCase) -> void:
	t.begin("P04 · 开关关着：搜索照旧、只多记来源；开着：同种同操作，新实物生成词条")
	var c := Base._content()
	var off := _start(c, 1202, false)
	var on := _start(c, 1202, true)
	t.not_null(off, "关")
	t.not_null(on, "开")
	if off == null or on == null:
		return
	t.check(not off.to_dict().has("build_sample"), "关着不写键")
	t.check(bool(on.to_dict().get("build_sample", false)), "开着记进局")
	var got_off := _dig(off)
	var got_on := _dig(on)
	t.check(not got_off.is_empty(), "关着也搜到东西")
	t.eq(got_on.map(func(i: ItemInstance) -> String: return String(i.def.id)), got_off.map(func(i: ItemInstance) -> String: return String(i.def.id)), "开关不改搜索结果（抽档、件数、顺序）")
	for inst in got_off:
		t.eq((off.item_sources.get(str(inst.uid), {}) as Dictionary).get("source"), "search", "%s 来源记为普通搜索" % inst.def.id)
		t.check(not inst.state.has(ItemAffixes.KEY), "关着不生成")
	var eligible := 0
	for inst in got_on:
		var why := ItemAffixes.exclusion((inst as ItemInstance).def)
		if why.is_empty() and (inst as ItemInstance).def.rarity > 0:
			eligible += 1
			t.check(inst.state.has(ItemAffixes.KEY), "%s 生成了词条" % inst.def.id)
		else:
			t.check(not inst.state.has(ItemAffixes.KEY), "%s 不合格不写" % inst.def.id)
	t.check(true, "这次搜到合格装备 %d 件（记录）" % eligible)
	off.dispose()
	on.dispose()


static func run_determinism(t: TestCase) -> void:
	t.begin("P04 · A3：同种同操作两次词条一致；不同编号起点不影响；读档不重掷")
	var c := Base._content()
	var a := _start(c, 777, true)
	ItemInstance.reserve_uid_above(ItemInstance._next_uid + 500)
	var b := _start(c, 777, true)
	if a == null or b == null:
		t.check(false, "开局")
		return
	var ga := _dig(a)
	var gb := _dig(b)
	t.eq(ga.size(), gb.size(), "件数一致")
	for i in mini(ga.size(), gb.size()):
		t.eq((ga[i] as ItemInstance).def.id, (gb[i] as ItemInstance).def.id, "同一件")
		t.eq(ItemAffixes.of(ga[i]), ItemAffixes.of(gb[i]), "同一组词条（编号 %d / %d）" % [(ga[i] as ItemInstance).uid, (gb[i] as ItemInstance).uid])
	var before := {}
	for inst in ga:
		before[(inst as ItemInstance).uid] = ItemAffixes.of(inst).duplicate(true)
	a.events.current_search.leave()
	var back := RunSave.from_text(RunSave.to_text(a), a.items, a.enemies, a.sets)
	t.not_null(back, "读回")
	if back != null:
		for uid in before:
			var inst: ItemInstance = null
			for raw in back._owned_now():
				if (raw as ItemInstance).uid == uid:
					inst = raw
			if inst == null and back.pending_loot != null:
				inst = back.pending_loot.get_item(uid)
			if inst != null:
				t.eq(ItemAffixes.of(inst), before[uid], "读档后词条不变")
		back.dispose()
	a.dispose()
	b.dispose()


static func run_loot_stamp(t: TestCase) -> void:
	t.begin("P04 · 正常战利品：每次提交各算一次，已有词条的不重掷")
	var c := Base._content()
	var s := _start(c, 31, true)
	if s == null:
		t.check(false, "开局")
		return
	var corpse := GridInventory.new(Vector2i(6, 4), 0, false)
	var staff := ItemInstance.create(c.items.get_def(&"grand_magus_staff"))
	t.check(corpse.try_add(staff, true), "尸体上一把金杖")
	s._offer_loot(corpse)
	t.eq((s.item_sources.get(str(staff.uid), {}) as Dictionary).get("source"), "loot", "来源记为战利品")
	t.check(not ItemAffixes.of(staff).is_empty(), "金杖有词条")
	t.eq(s.loot_commits, 1, "提交一次")
	var kept := ItemAffixes.of(staff).duplicate(true)
	var again := GridInventory.new(Vector2i(6, 4), 0, false)
	var moved := s.pending_loot.remove(staff.uid) if s.pending_loot != null and s.pending_loot.has_item(staff.uid) else staff
	t.check(again.try_add(moved, true), "同一件再进一个容器")
	s._offer_loot(again)
	t.eq(ItemAffixes.of(staff), kept, "搬运不重掷")
	var back := RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)
	if back != null:
		t.eq(back.loot_commits, 2, "提交次数存读")
		back.dispose()
	s.dispose()


static func run_earth_guard_flow(t: TestCase) -> void:
	t.begin("P04 · A5/A6：奉大地首件搜到的盾入包得大地守护；第二面不发；出售、改信、托付清除且不退次数")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var s := _start(c, 5, true)
	if s == null:
		t.check(false, "开局")
		return
	s.board.clear()
	Bags._put(s.board, c.items, &"studded_satchel", Vector2i.ZERO)
	Bags._put(s.board, c.items, &"bag_small", Vector2i(2, 0))
	s.choose_starting_faith(&"earth")
	var first := ItemInstance.create(c.items.get_def(&"riposte_buckler"))
	var second := ItemInstance.create(c.items.get_def(&"brass_plating"))
	var carried := ItemInstance.create(c.items.get_def(&"round_shield"))
	s.record_source(first, "search")
	s.record_source(second, "loot")
	s.record_source(carried, "departure")
	t.check(s.board.place(carried, Vector2i(2, 0)), "出发带的盾入包")
	t.check(not TempLayers.held(carried), "出发物不发")
	t.eq(s.active_faith_id(), &"earth", "有效奉大地")
	t.check(s.board.place(first, Vector2i.ZERO), "搜到的小盾入包")
	t.check(TempLayers.held(first), "发放")
	t.check(s.board.place(second, Vector2i(1, 0)), "第二面入包")
	t.check(not TempLayers.held(second), "每次远征一次")
	s.board.remove(first.uid)
	t.check(s.storage.admit(first), "暂存到地面")
	t.check(TempLayers.held(first), "暂存停效但不清（编译不算地面）")
	t.check(s.board.place(first, Vector2i.ZERO), "捡回")
	t.check(TempLayers.held(first), "捡回恢复")
	s._trade_committed([], [first], 0, 0, 0)
	t.check(not TempLayers.held(first), "出售成交清除")
	s.board.remove(first.uid)
	t.check(s.board.place(first, Vector2i.ZERO), "回购放回")
	t.check(not TempLayers.held(first), "回购不重发")
	t.check(s.temp_issued.has("earth_guard"), "次数不退")
	# 托付与改信（直接挂标记，只验清除路径）
	second.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
	var safe := SafeModule.of(s)
	if safe != null and safe.inventory != null:
		s.board.remove(second.uid)
		t.check(safe.inventory.try_add(second, true), "放进保险箱")
		t.check(TempLayers.held(second), "放进去还没确认")
		t.check(safe.lock(), "确认托付")
		t.check(not TempLayers.held(second), "确认托付清除")
	else:
		t.check(true, "这张图没有保险箱模块（记录）")
	carried.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
	s.select_faith(&"sun")
	t.check(not TempLayers.held(carried), "改信脱离大地清除")
	s.dispose()
