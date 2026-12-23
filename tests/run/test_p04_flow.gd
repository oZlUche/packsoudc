## P04-2 / P04-3 接线：构筑小样开关、普通搜索与正常战利品的新实物来源和词条、大地守护发放与清除（A1、A3、A5、A6 的局内部分）。
## 正式 free_mode 已开（Q-P04-1 答复 A）；开关对照用章节副本
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const Baseline := preload("res://tests/run/test_p04_baseline.gd")
const SafeTest := preload("res://tests/run/test_safe.gd")


static func _start(c: TestSupport.Content, run_seed: int, on: bool, map_name: String = "") -> RunState:
	var ch := c.chapter.duplicate() as ChapterDef if map_name == "" else TestSupport.on_map(c.chapter, map_name)
	ch.build_sample = on
	var s := RunState.start(ch, run_seed, c.items, c.enemies, c.sets)
	if s != null and s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	return s


static func _search_node(s: RunState) -> MapNode:
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and not n.is_visited() and not ResourceNodes.is_resource(n):     # 普通搜索点（资源点主要出材料）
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


## 第一个「开着的局在第一个普通搜索点搜三次就有带词条的新实物」的种子（从 [param from] 起找，最多 40 个）；找不到 -1
static func _seed_with_affix(c: TestSupport.Content, from: int) -> int:
	for seed_value in range(from, from + 40):
		var s := _start(c, seed_value, true, "one_search")
		if s == null:
			continue
		var hit := _dig(s).any(func(i: ItemInstance) -> bool: return not ItemAffixes.of(i).is_empty())
		s.dispose()
		if hit:
			return seed_value
	return -1


static func run_switch_and_sources(t: TestCase) -> void:
	t.begin("P04 · 开关关着：搜索照旧、只多记来源；开着：同种同操作，新实物生成词条")
	var c := Base._content()
	var seed_value := _seed_with_affix(c, 1202)
	t.check(seed_value > 0, "找到能搜出带词条实物的种子（%d）" % seed_value)
	var off := _start(c, seed_value, false, "one_search")
	var on := _start(c, seed_value, true, "one_search")
	t.not_null(off, "关")
	t.not_null(on, "开")
	if off == null or on == null:
		return
	t.check(not off.to_dict().has("build_sample"), "关着不写键")
	t.eq(int(on.to_dict().get("build_sample", 0)), ItemAffixes.RULES_VERSION, "开着把生成版本记进局")
	t.not_null(_search_node(off), "关着的局找到普通搜索点")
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
	t.check(eligible > 0, "开着的局这次搜到合格装备并生成了词条（%d 件）" % eligible)
	off.dispose()
	on.dispose()


static func run_determinism(t: TestCase) -> void:
	t.begin("P04 · A3：同种同操作两次词条一致；开局后推后编号起点不影响；读档每件恰在一处、逐条不变")
	var c := Base._content()
	var seed_value := _seed_with_affix(c, 777)
	t.check(seed_value > 0, "找到能搜出带词条实物的种子（%d）" % seed_value)
	var a := _start(c, seed_value, true, "one_search")
	var b := _start(c, seed_value, true, "one_search")     # 开局会重置编号：推后要放在开局之后
	if a == null or b == null:
		t.check(false, "开局")
		return
	var ga := _dig(a)
	ItemInstance.reserve_uid_above(ItemInstance._next_uid + 500)
	var gb := _dig(b)
	t.check(not ga.is_empty(), "搜到东西")
	t.eq(ga.size(), gb.size(), "件数一致")
	var stamped := 0
	var uid_differs := false
	for i in mini(ga.size(), gb.size()):
		var x := ga[i] as ItemInstance
		var y := gb[i] as ItemInstance
		t.eq(x.def.id, y.def.id, "同一件")
		t.eq(ItemAffixes.of(x), ItemAffixes.of(y), "同一组词条（编号 %d / %d）" % [x.uid, y.uid])
		uid_differs = uid_differs or x.uid != y.uid
		stamped += 0 if ItemAffixes.of(x).is_empty() else 1
	t.check(uid_differs, "两局的编号确实不同")
	t.check(stamped > 0, "至少一件非空词条样本（%d 件）" % stamped)
	var before := {}
	for inst in ga:
		before[(inst as ItemInstance).uid] = ItemAffixes.of(inst).duplicate(true)
	a.events.current_search.leave()
	var back := RunSave.from_text(RunSave.to_text(a), a.items, a.enemies, a.sets)
	t.not_null(back, "读回")
	t.check(not before.is_empty(), "有要核对的实物")
	if back != null:
		for uid in before:
			var hits: Array = []
			for raw in back._owned_now():
				if (raw as ItemInstance).uid == uid:
					hits.append(raw)
			if back.pending_loot != null and back.pending_loot.has_item(uid):
				hits.append(back.pending_loot.get_item(uid))
			t.eq(hits.size(), 1, "编号 %d 读档后恰在一处" % uid)
			if hits.size() == 1:
				t.eq(ItemAffixes.of(hits[0]), before[uid], "编号 %d 读档后词条逐条不变" % uid)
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
	t.check(s.pending_loot != null and s.pending_loot.has_item(staff.uid), "原件在待拾取里")
	if s.pending_loot == null or not s.pending_loot.has_item(staff.uid):
		s.dispose()
		return
	var moved := s.pending_loot.remove(staff.uid)
	t.check(moved == staff, "拿出来的就是原件")
	t.check(again.try_add(moved, true), "同一件再进一个容器")
	s._offer_loot(again)
	t.eq(ItemAffixes.of(staff), kept, "搬运不重掷")
	var back := RunSave.from_text(RunSave.to_text(s), s.items, s.enemies, s.sets)
	t.not_null(back, "读得回")
	if back != null:
		t.eq(back.loot_commits, 2, "提交次数存读")
		back.dispose()
	s.dispose()


static func run_earth_guard_flow(t: TestCase) -> void:
	t.begin("P04 · A5/A6：奉大地首件搜到的盾入包得大地守护；第二面不发；真实出售、回购、托付、改信；每件归属唯一")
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
	t.check(s.storage.remove(first.uid) != null, "从地面拿起")
	t.check(s.board.place(first, Vector2i.ZERO), "捡回")
	t.check(TempLayers.held(first), "捡回恢复")
	t.eq(_holders(s, first.uid), 1, "捡回后只在一处")
	# 真实交易：卖给商人、成交，再原价买回
	s.wallet.earn(100000, &"test")
	s.events._open_shop(s.current_node())
	var shop := s.events.current_shop
	t.not_null(shop, "开店")
	if shop == null:
		s.dispose()
		return
	s.board.remove(first.uid)
	t.check(shop.board.try_add(first, true), "小盾拖进商人的棋盘")
	shop.sync()
	t.check(shop.deal(), "卖出成交")
	t.check(not TempLayers.held(first), "出售成交清除")
	t.check(s.holder_of(first.uid) == null and shop.board.has_item(first.uid), "卖出后只在商人那里")
	shop.board.remove(first.uid)
	t.check(s.storage.admit(first), "从商人那里拿回到自己这边")
	shop.sync()
	t.check(shop.deal(), "回购成交")
	t.check(not shop.board.has_item(first.uid), "商人那里没了")
	t.eq(_holders(s, first.uid), 1, "回购后只在一处")
	t.check(s.storage.remove(first.uid) != null and s.board.place(first, Vector2i.ZERO), "回购放回包里")
	t.check(not TempLayers.held(first), "回购不重发")
	t.check(s.temp_issued.has("earth_guard"), "次数不退")
	shop.leave()
	# 真实托付：站到免费撤离点，托付开着，放进格子，确认（与 GameFlow.close_safe 同一调用）
	var safe := SafeModule.of(s)
	t.check(safe != null and safe.inventory != null, "这一局装了托付")
	var exit := SafeTest.extract_node(s, true)
	t.not_null(exit, "有免费撤离点")
	if safe == null or safe.inventory == null or exit == null:
		s.dispose()
		return
	second.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}     # 只验托付的清除路径
	SafeTest.stand_on(s, exit)
	t.check(s.hooks.entrust_open(exit), "站在免费撤离点上能托付")
	s.board.remove(second.uid)
	t.check(safe.inventory.try_add(second, true), "放进托付格子")
	t.check(TempLayers.held(second), "放进去还没确认")
	t.check(safe.lock(), "确认托付")
	t.check(not TempLayers.held(second), "确认托付清除")
	t.eq(_holders(s, second.uid), 1, "托付后只在一处")
	carried.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
	t.eq(s.select_faith(&"sun"), "", "改信太阳")
	t.check(not TempLayers.held(carried), "改信脱离大地清除")
	s.dispose()


## 这件在这一局里出现几处（棋盘、地面、托付格子、待拾取）
static func _holders(s: RunState, uid: int) -> int:
	var n := 0
	for raw in s._owned_now():
		n += 1 if (raw as ItemInstance).uid == uid else 0
	if s.pending_loot != null and s.pending_loot.has_item(uid):
		n += 1
	return n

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
	var c := Base._route_content()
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
	var node: MapNode = null
	var res: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type != &"search":
			continue
		if ResourceNodes.is_resource(n):
			res = n if res == null else res
		elif node == null:
			node = n
	t.not_null(node, "图上有普通搜索点")
	t.not_null(res, "图上有资源点")
	if node != null:
		s.events._open_search(node)
		t.eq(s.events.current_search.extra_ids, bags, "普通搜索会话带上放行名单")
		s.events.current_search.leave()
	if res != null:
		s.events._open_search(res)
		t.check(s.events.current_search.extra_ids.is_empty(), "资源点整个会话不放行")
		s.events.current_search.leave()
		# 搜索层的第二道闸：就算会话带着名单，选了材料类的那一次、回落到普通候选也不出两只包
		t.eq(_bags_in(s, res, bags, [&"mineral"], 1.0), 0, "选了材料类、每件都回落普通候选：200 次不出两只包")
		t.check(_bags_in(s, res, bags, [], 0.0) > 0, "对照：同一点不选材料类、带名单 200 次能出两只包")
	var off := _start(c, 52, false)
	t.not_null(off, "关入口对照开得了局")
	var n2 := _search_node(off) if off != null else null
	t.not_null(n2, "关入口对照找到普通搜索点")
	if n2 != null:
		off.events._open_search(n2)
		t.not_null(off.events.current_search, "关入口对照开了会话")
		if off.events.current_search != null:
			t.check(off.events.current_search.extra_ids.is_empty(), "开关关着的局不放行")
			off.events.current_search.leave()
	if off != null:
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


## 直接造一个会话在 [param node] 上搜 200 次（不遇敌），数两只包出现几次。[param tags] 模拟这一次选的材料类
static func _bags_in(s: RunState, node: MapNode, bags: Array[StringName], tags: Array, share: float) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var session := SearchSession.new(node, s.node_rules.search, s.items, rng, 0.5)
	session.extra_ids = bags
	session.extra_searches = 400
	session.only_tags = tags
	session.other_share = share
	var hits := 0
	for _i in 200:
		if not session.can_search():
			break
		for id in session.search().get("found", []):
			hits += 1 if bags.has(StringName(id)) else 0
	session.leave()
	return hits


## Q-P04-1：自然取得两只包和合格盾的可复现路线（种子 + 节点 + 第几次搜；直接按节点开，不靠调试发物）
static func run_natural_route(t: TestCase) -> void:
	t.begin("P04 · A10 路线：正式废墟新局普通搜索自然搜到孤王行囊、铆钉挎包和带词条的清单盾")
	var c := Base._content()
	var want := {&"lone_king_pack": "", &"studded_satchel": "", &"shield": ""}
	var stats := {&"lone_king_pack": 0, &"studded_satchel": 0}
	var at_res := 0
	var res_searches := 0
	var plain_searches := 0
	var runs := 0
	for seed_value in range(1, 61):
		var s := RunState.start(c.chapter, seed_value, c.items, c.enemies, c.sets)
		if s == null:
			continue
		runs += 1
		if s.phase == RunState.Phase.PICK_SPAWN:
			s.pick_spawn(s.map.entry_ids[0])
		for id in s.map.node_ids():
			var node := s.map.get_node(id)
			if node.type != &"search":
				continue
			s.events._open_search(node)
			var session := s.events.current_search
			var k := 0
			var is_res := ResourceNodes.is_resource(node)
			while session != null and session.active and session.can_search():
				session.search()
				k += 1
				if is_res:
					res_searches += 1
				else:
					plain_searches += 1
				for raw in session.last_new:
					var inst := raw as ItemInstance
					var where := "种子 %d · 节点 %d · 第 %d 次搜" % [seed_value, id, k]
					if is_res and stats.has(inst.def.id):
						at_res += 1
						continue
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
	t.eq(runs, 60, "60 个种子全部开局并跑完")
	t.check(plain_searches > 0 and res_searches > 0, "普通点和资源点都实际搜过")
	t.eq(at_res, 0, "资源点 %d 次搜索不出两只包" % res_searches)
	print("P04 路线 · 实际跑完 %d 局" % runs)
	print("P04 路线 · 60 局普通搜索点 %d 次搜索：孤王行囊 %d 次、铆钉挎包 %d 次；资源点 %d 次搜索：两只包 %d 次" % [
		plain_searches, stats[&"lone_king_pack"], stats[&"studded_satchel"], res_searches, at_res])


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
	t.not_null(back, "存退读得回")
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


## Codex 复验 3（A9）：试摆详情的来源行按 `trial.<来源>` 取字；每种会记的来源都要有中英文，实际渲染不露键名
static func frame_trial_sources(t: TestCase, root: Window) -> void:
	t.begin("P04 · A9：试摆详情的来源行中英文齐全，普通搜索显示为「搜索」/ Search")
	for src in ["search", "loot", "shop", "craft", "departure", "found", "warehouse", "legacy"]:
		var row: Variant = UiText.TEXT.get("trial." + src, null)
		t.check(row is Dictionary and not String((row as Dictionary).get("zh", "")).is_empty() and not String((row as Dictionary).get("en", "")).is_empty(),
			"trial.%s 中英文都有" % src)
	var c := Base._content()
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var s := _start(c, 7, true)
		s.board.clear()
		Bags._put(s.board, c.items, &"bag_small", Vector2i.ZERO)
		var found := ItemInstance.create(c.items.get_def(&"riposte_buckler"))
		s.record_source(found, "search")
		t.check(s.board.place(found, Vector2i.ZERO), "搜到的小盾在包里")
		var win := preload("res://ui/game/layout_trial_window.gd").new()
		root.add_child(win)
		win.start(s)
		win._toggle()
		var text := win._report.text
		t.check(text.contains(UiText.t("trial.source") + " " + UiText.t("trial.search")), "%s：来源行显示「%s」" % [code, UiText.t("trial.search")])
		t.check(not text.contains("trial."), "%s：没有露出键名" % code)
		win._close()
		s.dispose()
	UiText.lang = lang



## 复验 P04-2：同一资源点上真实地换材料类（事件屏选项 → 搜 → 关屏 → 再选另一种），每一次都不出两只包；
## 会话即使被硬塞了名单，选了材料类的那几次也不放行
static func run_resource_switch(t: TestCase) -> void:
	t.begin("P04 · 资源点：事件屏真实换材料类 12 轮，每轮实际搜、按那一类的标签出东西，整个过程不出孤王行囊和铆钉挎包")
	var c := TestSupport.load_content("free_mode", PackedStringArray(["events"]))
	var s := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets)
	t.not_null(s, "开局")
	if s == null:
		return
	s.event_defs = c.events.duplicate()
	t.check(s.build_sample, "构筑小样新局")
	s.set_resource_pick(true)
	var n: MapNode = null
	for id in s.map.node_ids():
		if ResourceNodes.is_resource(s.map.get_node(id)) and ResourceNodes.kinds_of(s.map.get_node(id)).size() >= 2:
			n = s.map.get_node(id)
			break
	t.not_null(n, "有能换类的资源点")
	if n == null:
		s.dispose()
		return
	n.content["search_curve"] = [0.0]
	n.content["search_max"] = 200     # 12 轮各搜 3 次也搜不满（节点内容覆盖规则上限）
	var bags := ItemAffixes.search_bags()
	var kinds := ResourceNodes.kinds_of(n)
	s.events.set_pending(n, s.events.def_by_id(&"search_default"), &"search")
	var picks: Array[String] = []
	var hits := 0
	var total := 0
	var forced := false
	var rounds := 0
	var round_new: Array[StringName] = []     # 这一轮新翻出的（按「搜了一次」的信号收，不读累计的 found）
	var round_searches := [0]
	var heard := {}
	var rows: Array[String] = []
	# 复验 b9d231d9f：选类那一下会先自动搜一次（会话在 choose 里才开）—— 在开会话的信号上就挂好，首搜也收得到
	s.events.search_opened.connect(func(_node: MapNode, ses: SearchSession) -> void:
		if heard.has(ses.get_instance_id()):
			return
		heard[ses.get_instance_id()] = true
		ses.searched.connect(func(got: Array[StringName], _met: Dictionary) -> void:
			round_new.append_array(got)
			round_searches[0] += 1))
	for round_i in 12:
		var ev := s.events.pending_event()
		if ev == null or not String(ev.id).contains(NodeEvents.RESOURCE_SUFFIX):
			t.check(false, "第 %d 回没回到资源点的选类事件（%s）" % [round_i + 1, String(ev.id) if ev != null else "空"])
			break
		round_new.clear()
		round_searches[0] = 0
		var prev := s.events.current_search
		var done0 := prev.searches_done if prev != null else int(n.content.get("searches", 0))
		var found0 := prev.found.size() if prev != null else 0
		var want := round_i % kinds.size()
		t.check(s.events.choose(want), "第 %d 回选 %s" % [round_i + 1, kinds[want]])
		var session := s.events.current_search
		if session == null:
			t.check(false, "第 %d 回选完没有搜索会话" % [round_i + 1])
			break
		t.eq(round_searches[0], 1, "第 %d 回选类那一下自动搜了 1 次，信号收到了" % [round_i + 1])
		picks.append(String(n.content.get(ResourceNodes.PICK, "")))
		t.eq(picks.back(), String(kinds[want]), "第 %d 回这个点记的是选的那一类" % [round_i + 1])
		if not forced:
			t.check(session.extra_ids.is_empty(), "资源点的会话不带名单")
			session.extra_ids = bags     # 第二道闸：硬塞名单也不放行
			forced = true
		for k in 3:
			if session.can_search():
				session.search()
		var want_tags: Array = s.events.search_kind_of(n).get("tags", [])
		t.check(not want_tags.is_empty(), "第 %d 回这一类配了标签（%s）" % [round_i + 1, want_tags])
		t.eq(session.only_tags, want_tags, "第 %d 回会话按这一类的标签抽" % [round_i + 1])
		t.eq(round_searches[0], 4, "第 %d 回实际搜了 4 次（选类自动 1 + 手动 3）" % [round_i + 1])
		t.eq(round_searches[0], session.searches_done - done0, "第 %d 回信号次数 = 会话计数的增量（%d → %d）" % [round_i + 1, done0, session.searches_done])
		t.eq(round_new.size(), session.found.size() - found0, "第 %d 回信号收的新增 = 会话累计掉落的增量" % [round_i + 1])
		t.check(not round_new.is_empty(), "第 %d 回有产出（%d 件）" % [round_i + 1, round_new.size()])
		var in_kind := round_new.filter(func(id: StringName) -> bool: return SearchSession.in_kind(c.items.get_def(id), want_tags))
		t.check(not in_kind.is_empty(), "第 %d 回有这一类的东西（%d / %d 件）" % [round_i + 1, in_kind.size(), round_new.size()])
		for id in round_new:
			total += 1
			hits += 1 if bags.has(StringName(id)) else 0
		rows.append("%d:%s 搜%d 出%d 同类%d" % [round_i + 1, kinds[want], round_searches[0], round_new.size(), in_kind.size()])
		rounds += 1
		if not s.events.pause_search():
			t.check(false, "第 %d 回暂停不了" % [round_i + 1])
			break
	t.eq(rounds, 12, "实际跑满 12 轮")
	t.check(picks.has(String(kinds[0])) and picks.has(String(kinds[1])), "两种都选过")
	t.eq(hits, 0, "整个过程两只包 0 次（共新翻出 %d 件）" % total)
	print("[p04] 资源点换类：", " | ".join(rows))
	s.dispose()
