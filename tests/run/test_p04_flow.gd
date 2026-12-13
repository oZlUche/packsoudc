## P04-2 / P04-3 接线：构筑小样开关、普通搜索与正常战利品的新实物来源和词条、大地守护发放与清除（A1、A3、A5、A6 的局内部分）。
## 正式 free_mode 已开（Q-P04-1 答复 A）；开关对照用章节副本
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const Baseline := preload("res://tests/run/test_p04_baseline.gd")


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
	var rules := s.node_rules.search
	var curve := rules.encounter_curve.duplicate()     # 规则是共享资源：用完还原，别污染同进程后面的用例
	rules.encounter_curve = [0.0] as Array[float]
	s.events._open_search(node)
	var session := s.events.current_search
	var out: Array = []
	if session != null:
		for _i in 3:
			if not session.can_search():
				break
			session.search()
			out.append_array(session.last_new)
	rules.encounter_curve = curve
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
	t.eq(int(on.to_dict().get("build_sample", 0)), ItemAffixes.RULES_VERSION, "开着把生成版本记进局")
	var got_off := _dig(off)
	var got_on := _dig(on)
	t.check(not got_off.is_empty(), "关着也搜到东西")
	# Q-P04-1：开着的局蓝档多两只包，档位总概率不变，但同一个随机数落到的件可以不同；件数照旧
	t.eq(got_on.size(), got_off.size(), "开关不改件数")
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


static func _blk(s: RunState, uid: int) -> int:
	var it := s.compile_player().item_of(uid)
	return roundi(StatMath.to_float(it.stats.total_of(BattleStats.BLOCK))) if it != null else -999


static func _trial_blk(s: RunState, uid: int) -> int:
	var trial := Trial.new(s)
	var row: Dictionary = trial.original.values.get(uid, {})
	return roundi(StatMath.to_float(int(row.get(BattleStats.BLOCK, -999 * StatMath.ONE))))


## A5 返修（Codex 12-13）：真实 RunState 奉大地，编译输入里的信仰是标签 `faith:earth`。正式编译和 P03 试摆各走一遍
static func run_earth_guard_real(t: TestCase) -> void:
	t.begin("P04 · A5 返修：真实奉大地的局里，正式编译与试摆都给大地 +2、支柱 1+1、无邻盾 1、穹顶 0，改信失效")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var s := _start(c, 5, true)
	if s == null:
		t.check(false, "开局")
		return
	t.check(s.board.size.x >= 7 and s.board.size.y >= 5, "背架够 7×5（实际 %s）" % [s.board.size])
	s.board.clear()
	for spot in [[&"bag_leather", Vector2i(0, 0)], [&"bag_leather", Vector2i(3, 0)], [&"bag_long", Vector2i(3, 3)], [&"bag_long", Vector2i(3, 4)]]:
		t.not_null(Bags._put(s.board, c.items, spot[0], spot[1]), "铺包 %s" % [spot])
	s.choose_starting_faith(&"earth")
	t.eq(s.active_faith_id(), &"earth", "有效奉大地")
	var guard := ItemInstance.create(c.items.get_def(&"brass_plating"))
	s.record_source(guard, "search")
	t.check(s.board.place(guard, Vector2i(0, 0)), "搜到的护板放进大地")
	t.check(TempLayers.held(guard), "真实发放")
	t.eq(_blk(s, guard.uid), 4, "正式编译 · 大地：2 + 2")
	t.eq(_trial_blk(s, guard.uid), 4, "试摆 · 大地：2 + 2")
	s.board.remove(guard.uid)
	t.check(s.board.place(guard, Vector2i(1, 1)), "挪到支柱")
	t.eq(_blk(s, guard.uid), 3, "正式编译 · 支柱无邻盾：2 + 1")
	t.eq(_trial_blk(s, guard.uid), 3, "试摆 · 支柱无邻盾：2 + 1")
	var near := ItemInstance.create(c.items.get_def(&"riposte_buckler"))
	s.record_source(near, "departure")
	t.check(s.board.place(near, Vector2i(2, 1)), "右邻放一面出发带的小盾")
	t.check(not TempLayers.held(near), "邻盾自己不挂守护")
	t.eq(_blk(s, guard.uid), 3, "正式编译 · 支柱自身 +1")
	t.eq(_blk(s, near.uid), 5, "正式编译 · 邻盾 4 + 1")
	t.eq(_trial_blk(s, near.uid), 5, "试摆 · 邻盾 4 + 1")
	s.board.remove(near.uid)
	s.board.remove(guard.uid)
	t.check(s.board.place(guard, Vector2i(3, 2)), "挪到穹顶")
	t.eq(_blk(s, guard.uid), 2, "正式编译 · 穹顶无额外")
	t.eq(_trial_blk(s, guard.uid), 2, "试摆 · 穹顶无额外")
	s.board.remove(guard.uid)
	t.check(s.board.place(guard, Vector2i(0, 0)), "放回大地")
	t.eq(_blk(s, guard.uid), 4, "回到大地又是 4")
	s.select_faith(&"sun")
	t.check(not TempLayers.held(guard), "改信清除")
	t.eq(_blk(s, guard.uid), 2, "正式编译 · 改信后 2")
	t.eq(_trial_blk(s, guard.uid), 2, "试摆 · 改信后 2")
	s.dispose()


## Q-P04-1 答复 1：只认章节 ID 上的开关 + 开局写入的版本标记；切片、沙漏、序章不开；旧局缺标记不补开
static func run_chapter_gate(t: TestCase) -> void:
	t.begin("P04 · Q-P04-1：正式废墟新局开、切片 / 沙漏 / 序章不开；旧局缺标记不补开")
	var c := Base._content()
	t.eq(c.chapter.id, &"free_mode", "正式废墟")
	t.check(c.chapter.build_sample, "free_mode 开着构筑小样")
	for id in ["slice_ruins", "clockwork_hourglass", "prologue", "prologue_2"]:
		var ch: ChapterDef = load(ContentPaths.asset_file("chapters", id))
		t.not_null(ch, "%s 在" % id)
		if ch != null:
			t.check(not ch.build_sample, "%s 不开" % id)
	var s := RunState.start(c.chapter, 41, c.items, c.enemies, c.sets)
	if s == null:
		t.check(false, "开局")
		return
	t.check(s.build_sample, "正式废墟新局开")
	t.eq(s.build_sample_version, ItemAffixes.RULES_VERSION, "开局写入生成版本")
	var d := s.to_dict()
	t.eq(int(d.get("build_sample", 0)), ItemAffixes.RULES_VERSION, "存档里是版本号")
	var old := d.duplicate(true)
	old.erase("build_sample")
	var legacy := RunSave.from_text(JSON.stringify(old), s.items, s.enemies, s.sets)
	t.not_null(legacy, "缺标记的存档读得回")
	if legacy != null:
		t.check(not legacy.build_sample, "缺标记的旧局不按当前章节补开")
		t.eq(legacy.build_sample_version, 0, "旧局版本 0")
		legacy.dispose()
	var early := d.duplicate(true)
	early["build_sample"] = true
	var e := RunSave.from_text(JSON.stringify(early), s.items, s.enemies, s.sets)
	if e != null:
		t.check(e.build_sample and e.build_sample_version == 1, "早期分支存的 true 读成版本 1")
		e.dispose()
	s.dispose()


static func _blue_sum(ids: Array[StringName], w: Array[float], db: ItemDatabase, rarity: int) -> float:
	var sum := 0.0
	for j in ids.size():
		if db.get_def(ids[j]).rarity == rarity:
			sum += w[j]
	return sum


## Q-P04-1 答复 2：普通搜索蓝档仅额外放行两只包，1∶1，档位总概率不变；宝箱、发掘、旧局、共享包池都不变
static func run_search_bags(t: TestCase) -> void:
	t.begin("P04 · Q-P04-1：正式废墟新局普通搜索蓝档放行孤王行囊与铆钉挎包，等权，档总概率不变")
	var c := Base._content()
	var bags := ItemAffixes.search_bags()
	t.eq(bags, [&"lone_king_pack", &"studded_satchel"] as Array[StringName], "放行名单")
	for id in bags:
		var d := c.items.get_def(id)
		t.check(d != null and d.is_bag and d.rarity == 2, "%s 是蓝档包" % id)
	var s := RunState.start(c.chapter, 52, c.items, c.enemies, c.sets)
	if s == null:
		t.check(false, "开局")
		return
	var rules := s.node_rules.search
	t.check(not rules.include_bags, "共享搜索规则仍不出包")
	var plain := SearchSession.candidates(rules, c.items)
	var with := SearchSession.candidates(rules, c.items, -1, bags)
	for id in bags:
		t.check(not plain.has(id), "%s 原池没有" % id)
		t.check(with.has(id), "%s 放行后有" % id)
	t.eq(with.size(), plain.size() + bags.size(), "只多这两只（别的包不漏）")
	var produce := {"leather": 3.0, "plant": 2.0}
	var wp := SearchSession.item_weights(plain, rules, c.items, 0.5, 1, produce)
	var ww := SearchSession.item_weights(with, rules, c.items, 0.5, 1, produce, bags)
	for r in 6:
		t.check(absf(_blue_sum(plain, wp, c.items, r) - _blue_sum(with, ww, c.items, r)) < 0.0001, "稀有度 %d 档总权重不变" % r)
	var a := ww[with.find(bags[0])]
	var b := ww[with.find(bags[1])]
	t.check(a > 0.0 and absf(a - b) < 0.000001, "两只包等权（产物表命中也不偏）")
	var node := _search_node(s)
	if node != null:
		s.events._open_search(node)
		t.eq(s.events.current_search.extra_ids, bags, "普通搜索会话带上放行名单")
		s.events.current_search.leave()
	var off := _start(c, 52, false)
	if off != null:
		var n2 := _search_node(off)
		if n2 != null:
			off.events._open_search(n2)
			t.check(off.events.current_search.extra_ids.is_empty(), "开关关着的局不放行")
			off.events.current_search.leave()
		off.dispose()
	# 发掘：不是普通搜索
	if node != null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var dig := s.events.open_dig(node, [], rng)
		t.check(dig != null and dig.extra_ids.is_empty(), "发掘不放行")
		if dig != null and dig.active:
			dig.leave()
	s.dispose()


## Q-P04-1：自然取得两只包和合格盾的可复现路线（种子 + 节点 + 第几次搜；直接按节点开，不靠调试发物）
static func run_natural_route(t: TestCase) -> void:
	t.begin("P04 · A10 路线：正式废墟新局普通搜索自然搜到孤王行囊、铆钉挎包和带词条的清单盾")
	var c := Base._content()
	var want := {&"lone_king_pack": "", &"studded_satchel": "", &"shield": ""}
	var stats := {&"lone_king_pack": 0, &"studded_satchel": 0}
	for seed_value in range(1, 61):
		var s := RunState.start(c.chapter, seed_value, c.items, c.enemies, c.sets)
		if s == null:
			continue
		if s.phase == RunState.Phase.PICK_SPAWN:
			s.pick_spawn(s.map.entry_ids[0])
		for id in s.map.node_ids():
			var node := s.map.get_node(id)
			if node.type != &"search":
				continue
			s.events._open_search(node)
			var session := s.events.current_search
			var k := 0
			while session != null and session.active and session.can_search():
				session.search()
				k += 1
				for raw in session.last_new:
					var inst := raw as ItemInstance
					var where := "种子 %d · 节点 %d · 第 %d 次搜" % [seed_value, id, k]
					if stats.has(inst.def.id):
						stats[inst.def.id] += 1
						if String(want[inst.def.id]).is_empty():
							want[inst.def.id] = where
					elif String(want[&"shield"]).is_empty() and ItemAffixes.stat_of(inst.def) == &"block" and inst.def.tags.has(&"shield") \
							and not ItemAffixes.of(inst).is_empty():
						want[&"shield"] = "%s（%s，%d 条）" % [where, inst.def.id, (ItemAffixes.of(inst).get("rolls", []) as Array).size()]
			if session != null and session.active:
				session.leave()
		s.dispose()
	for key in want:
		t.check(not String(want[key]).is_empty(), "%s 首次：%s" % [key, want[key]])
		print("P04 路线 · %s · %s" % [key, want[key]])     # 提测要列出路线，通过时也打出来
	print("P04 路线 · 60 局全部普通搜索点：孤王行囊 %d 次、铆钉挎包 %d 次" % [stats[&"lone_king_pack"], stats[&"studded_satchel"]])


## Q-P04-1 答复 3：旧赐福先判；旧派生不抽新词条、不领守护；同批普通盾照常；已有词条的后来被赐福不丢值
static func run_bless_priority(t: TestCase) -> void:
	t.begin("P04 · 旧赐福优先：派生盾不抽词条不领守护，同批普通盾照常；有词条的再被赐福原值照用")
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var s := _start(c, 63, true)
	if s == null:
		t.check(false, "开局")
		return
	s.board.clear()
	Bags._put(s.board, c.items, &"bag_leather", Vector2i.ZERO)
	Bags._put(s.board, c.items, &"bag_leather", Vector2i(3, 0))
	s.choose_starting_faith(&"earth")
	var base_id := &""
	for id in Baseline.AFFIX_ITEMS["block"]:     # 取格数最少、有大地派生的清单盾（要能放进 3×3 包）
		var d := c.items.get_def(id)
		if Blessings.variant_of(c.items, id, &"earth") != null and d.tags.has(&"shield") \
				and (base_id == &"" or d.cell_count() < c.items.get_def(base_id).cell_count()):
			base_id = id
	t.check(base_id != &"", "找得到有大地派生的清单盾（%s）" % base_id)
	if base_id == &"":
		s.dispose()
		return
	var blessed := ItemInstance.create(Blessings.variant_of(c.items, base_id, &"earth"))
	var plain := ItemInstance.create(c.items.get_def(base_id))
	s._stamp_new([blessed, plain], "search", 1, 0)
	t.check(ItemAffixes.of(blessed).is_empty(), "旧派生不抽新词条")
	t.check(not ItemAffixes.of(plain).is_empty() or c.items.get_def(base_id).rarity == 0, "同批普通盾照常生成")
	s.record_source(blessed, "search")
	s.record_source(plain, "search")
	t.check(s.board.place(blessed, Vector2i.ZERO), "派生盾先入包（%s）" % blessed.def.id)
	t.check(not TempLayers.held(blessed), "派生盾不领守护")
	t.check(not s.temp_issued.has("earth_guard"), "名额没被占")
	t.check(s.board.place(plain, Vector2i(3, 0)), "普通盾后入包（%s）" % plain.def.id)
	t.check(TempLayers.held(plain), "普通盾领到守护")
	t.check(Blessings.bless_instance(plain, c.items, &"earth") == null, "已发守护的不能再旧派生")
	var back := RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)
	if back != null:
		var again: ItemInstance = null
		for raw in back._owned_now():
			if (raw as ItemInstance).uid == plain.uid:
				again = raw
		t.check(again != null and TempLayers.held(again), "存退后守护还在")
		t.check(back.temp_issued.has("earth_guard"), "存退后名额记录还在")
		back.dispose()
	# 已有永久条的实物，之后被赐福（神坛等）：值不丢，编译照用
	var other := ItemInstance.create(c.items.get_def(base_id))
	var rolled := {}
	for seed_value in 200:
		other.state.erase(ItemAffixes.KEY)
		rolled = ItemAffixes.stamp(other, seed_value, "search", c.items)
		var has_flat := false
		for row in rolled.get("rolls", []):
			if StringName(String(row["id"])) == ItemAffixes.FLAT:
				has_flat = true
		if has_flat:
			break
	t.check(not rolled.is_empty(), "找到一组带固定加值的词条")
	var board := GridInventory.new(Vector2i(6, 4), 1, true)
	Bags._put(board, c.items, &"bag_leather", Vector2i.ZERO)
	Bags._put(board, c.items, &"bag_leather", Vector2i(3, 0))
	t.check(board.try_add(other, true), "放好")
	if not board.has_item(other.uid):
		s.dispose()
		return
	var before := roundi(StatMath.to_float(BattleCompiler.compile(board, CompileInput.new()).item_of(other.uid).stats.total_of(BattleStats.BLOCK)))
	var kept := ItemAffixes.of(other).duplicate(true)
	t.not_null(Blessings.bless_instance(other, c.items, &"earth"), "后来被赐福")
	t.eq(ItemAffixes.of(other), kept, "词条原值保留")
	var after_it := BattleCompiler.compile(board, CompileInput.new()).item_of(other.uid)
	var plain_blessed := ItemInstance.create(other.def)
	var ref_board := GridInventory.new(Vector2i(6, 4), 1, true)
	Bags._put(ref_board, c.items, &"bag_leather", Vector2i.ZERO)
	Bags._put(ref_board, c.items, &"bag_leather", Vector2i(3, 0))
	ref_board.place(plain_blessed, other.origin, other.rotation)
	var ref := roundi(StatMath.to_float(BattleCompiler.compile(ref_board, CompileInput.new()).item_of(plain_blessed.uid).stats.total_of(BattleStats.BLOCK)))
	var after := roundi(StatMath.to_float(after_it.stats.total_of(BattleStats.BLOCK))) if after_it != null else -999
	t.check(after > ref, "赐福后词条仍进编译（有词条 %d > 同派生无词条 %d；赐福前 %d）" % [after, ref, before])
	s.dispose()
