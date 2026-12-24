## 大地之神（作者牌表 11-26）在局里的那一半：牌进牌池（神殿先不开）、进一个新节点的苦劳 / 锻炼 / 修行（升级版满级化作一次质变）、
## 进旧节点的西西弗斯、万象的经验与金钱加成、磐石让大地加重、编译时的天地规则与随机增益
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")


static func _node(run: RunState, type: StringName) -> MapNode:
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == type:
			return n
	return null


## 这一件在背包里还是地上
static func _home(run: RunState, inst: ItemInstance) -> ItemContainer:
	if run.board.has_item(inst.uid):
		return run.board
	return run.storage


static func run_pool(t: TestCase) -> void:
	t.begin("大地之神 · 牌池：质变 + 升级、基础牌、专属牌（只拿一次）都进牌表；神殿还没落成；有质变牌池")
	var run := G._start(71, &"earth")
	var lv := LevelModule.of(run)
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	var r := lv.rules()
	var quals := 0
	var once := 0
	var bases := 0
	for cid in r.card_ids():
		if r.god_of(cid) != &"earth":
			continue
		if r.is_qual(cid):
			quals += 1
		elif bool(r.card(cid).get("once", false)):
			once += 1
		else:
			bases += 1
	t.check(quals >= 16 and quals % 2 == 0, "质变和升级版成对（%d 张）" % quals)
	t.check(bases >= 3, "基础牌（%d 张）" % bases)
	t.check(once >= 8, "专属牌只拿一次（%d 张）" % once)
	t.check(lv.has_qual_pool(), "开局质变位出大地之神的牌")
	t.check(Pantheon.temple_ready(&"earth"), "万神院：大地之神的神殿落成了（牌写齐了）")
	t.check(lv.card_text(&"god_earth_rock").contains("8"), "牌面按数写：%s" % lv.card_text(&"god_earth_rock"))
	var spec := run.compile_player()
	var found := spec.set_rules.any(func(rr: AbilityRule) -> bool: return not rr.effects.is_empty() and rr.effects[0] is EarthHeaven)
	t.check(found, "编译出天地的那条规则")
	run.dispose()


static func run_nodes(t: TestCase) -> void:
	t.begin("大地之神 · 进点：苦劳给负重那么多钱、锻炼按大地件数涨上限、修行给负重盈余的经验；进旧节点西西弗斯攒所有属性")
	var run := G._start(72, &"earth")
	var lv := LevelModule.of(run)
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	var perk := EarthHeavenPerk.new()
	var node := _node(run, &"battle")
	lv.taken["god_earth_toil"] = 1
	var before := run.wallet.balance
	perk.on_node_entered(run, node, true)
	t.eq(run.wallet.balance - before, run.carry_weight(), "苦劳：多了负重 %d 那么多钱" % run.carry_weight())
	lv.taken["god_earth_toil_up"] = 1
	before = run.wallet.balance
	perk.on_node_entered(run, node, true)
	t.eq(run.wallet.balance - before, run.carry_weight() * 2, "苦劳升级：两倍")
	lv.taken.erase("god_earth_toil")
	lv.taken.erase("god_earth_toil_up")
	var grounds := EarthHeaven.count_of(EarthHeaven.roles(run.board), EarthHeaven.GROUND)
	lv.taken["god_earth_train"] = 1
	perk.on_node_entered(run, node, true)
	var gained := float(lv.god_state.get(EarthHeavenPerk.TRAIN_HP, 0.0)) + float(lv.god_state.get(EarthHeavenPerk.TRAIN_STAMINA, 0.0))
	t.check(is_equal_approx(gained, grounds * 0.5), "锻炼：上限涨大地件数的一半（%d 件 → %s）" % [grounds, gained])
	lv.taken.erase("god_earth_train")
	lv.taken["god_earth_practice"] = 1
	var xp0 := lv.xp
	perk.on_node_entered(run, node, true)
	var spare := maxi(0, run.carry_capacity() - run.carry_weight())
	t.check(is_equal_approx(lv.xp - xp0, spare * lv.mult()), "修行：负重盈余 %d 点经验（乘难度系数）" % spare)
	perk.on_node_entered(run, node, false)
	t.eq(lv.xp, xp0 + spare * lv.mult(), "进旧节点不给修行")
	# 修行升级：满级时化作一次质变选牌（只一次）
	lv.taken["god_earth_practice_up"] = 1
	lv.xp = lv.rules().total_for(lv.rules().level_cap) + 1.0
	var due := lv.sacrifice_due()
	perk.on_node_entered(run, node, true)
	perk.on_node_entered(run, node, true)
	t.eq(lv.sacrifice_due(), due + 1, "修行升级满级：多一次质变选牌，只给一次")
	# 西西弗斯
	lv.taken["god_earth_sisyphus"] = 1
	perk.on_node_entered(run, node, false)
	perk.on_node_entered(run, node, false)
	t.eq(int(lv.god_state.get(EarthHeavenPerk.OLD_KEY, 0)), 2, "西西弗斯：进了两次旧节点")
	var input := CompileInput.new()
	perk.compile_into(input, run.board, run)
	var dmg := input.mods.filter(func(m: StatModifier) -> bool: return m.stat == BattleStats.DAMAGE)
	t.check(dmg.size() == 1 and is_equal_approx((dmg[0] as StatModifier).amount, 2.0), "所有属性 +2%（伤害那一项）")
	t.check(input.baseline_mods.any(func(m: StatModifier) -> bool: return m.stat == BattleStats.MAX_HP), "生命上限也算")
	run.dispose()


static func run_myriad_and_rock(t: TestCase) -> void:
	t.begin("大地之神 · 万象：每进过一种节点经验与金钱各 +10%（卖东西不算）；磐石：大地的重量多算一半")
	var run := G._start(73, &"earth")
	var lv := LevelModule.of(run)
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	var perk := EarthHeavenPerk.new()
	lv.god_state.erase(EarthHeavenPerk.TYPES_KEY)
	perk.on_node_entered(run, _node(run, &"battle"), true)
	perk.on_node_entered(run, _node(run, &"battle"), false)
	perk.on_node_entered(run, _node(run, &"rest"), true)
	t.eq(EarthHeavenPerk.xp_pct(lv), 0.0, "没拿：不加")
	var m0 := lv.mult()
	lv.taken["god_earth_myriad"] = 1
	t.check(is_equal_approx(EarthHeavenPerk.xp_pct(lv), 20.0), "两种节点：经验 +20%")
	t.check(is_equal_approx(lv.mult(), m0 * 1.2), "经验值系数跟着乘")
	var before := run.wallet.balance
	run.wallet.earn(100, &"battle")
	t.eq(run.wallet.balance - before, 120, "打赢的钱 +20%")
	before = run.wallet.balance
	run.wallet.earn(100, &"shop_sell")
	t.eq(run.wallet.balance - before, 100, "卖东西不加")
	lv.taken["god_earth_myriad_up"] = 1
	t.check(is_equal_approx(EarthHeavenPerk.gold_pct(lv), 40.0), "升级翻倍")
	lv.xp = lv.rules().total_for(lv.rules().level_cap) + 1.0
	t.check(is_equal_approx(EarthHeavenPerk.xp_pct(lv), 20.0) and is_equal_approx(EarthHeavenPerk.gold_pct(lv), 60.0), "满级：经验加成的一半挪给金钱")
	# 磐石
	var w0 := run.carry_weight()
	lv.taken["god_earth_rock"] = 1
	var extra := 0.0
	var got := EarthHeaven.roles(run.board)
	for uid in EarthHeaven.uids_of(got, EarthHeaven.GROUND):
		extra += ItemWeight.of_in(run.board.get_item(uid), run.board) * 0.5
	t.eq(run.carry_weight(), w0 + roundi(extra), "磐石：大地加重一半（+%d）" % roundi(extra))
	# 408（作者 12-12）：选牌窗按现在的背包预览 —— 开场护甲 = 大地格数 × 8（升级 16），负重 = 上面多出来的
	for id in [&"leather_armor", &"round_shield", &"iron_spear"]:
		run.board.try_add(ItemInstance.create(run.items.get_def(id)))
	extra = 0.0
	for uid in EarthHeaven.uids_of(EarthHeaven.roles(run.board), EarthHeaven.GROUND):
		extra += ItemWeight.of_in(run.board.get_item(uid), run.board) * 0.5
	var cells := 0
	for uid in EarthHeaven.uids_of(EarthHeaven.roles(run.board, true), EarthHeaven.GROUND):
		cells += run.board.get_item(uid).def.cell_count()
	var pv := EarthHeavenPerk.rock_preview(lv, &"god_earth_rock")
	t.check(cells > 0, "背包里有大地（%d 格）" % cells)
	t.eq(int(pv["armor"]), cells * 8, "磐石预览：开场护甲 %d 格 × 8" % cells)
	t.eq(int(pv["weight"]), roundi(extra), "磐石预览：负重和真加的一样")
	t.eq(int(EarthHeavenPerk.rock_preview(lv, &"god_earth_rock_up")["armor"]), cells * 16, "升级：× 16")
	t.eq(int(EarthHeavenPerk.effect_for(lv, run.board, run).armor_gain), int(pv["armor"]) + roundi(float(EarthHeavenPerk.stone_bonus(lv, run.board)["armor"])), "预览和开战真给的护甲一致")
	t.check(LevelPickPanel.preview_text(lv, &"god_earth_rock").contains(str(cells * 8)), "牌面那一行：%s" % LevelPickPanel.preview_text(lv, &"god_earth_rock"))
	t.eq(LevelPickPanel.preview_text(lv, &"god_earth_sky"), "", "别的牌没有这一行")
	run.dispose()


static func run_batch_two(t: TestCase) -> void:
	t.begin("大地之神 · 第二批：基石锁住一件大地、按种类给增益；宝石化翻倍价值与重量；甄选三选一；发掘当场给东西；大地共鸣多翻")
	var run := G._start(74, &"earth")
	var lv := LevelModule.of(run)
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	var perk := EarthHeavenPerk.new()
	var node := _node(run, &"battle")
	var grounds := EarthHeaven.uids_of(EarthHeaven.roles(run.board), EarthHeaven.GROUND)
	lv.taken["god_earth_stone"] = 1
	perk.on_node_entered(run, node, true)
	var stones := run.board.items().filter(func(i: ItemInstance) -> bool: return i.is_stone())
	t.eq(stones.size(), mini(1, grounds.size()), "基石：一件大地成了基石")
	if not stones.is_empty():
		var st := stones[0] as ItemInstance
		t.check(grounds.has(st.uid), "是大地")
		t.check(run.board.is_locked(st.uid) and run.board.keeps(st.uid) and st.is_locked_by_player(), "动不了、拿不走、不能卖 / 合成")
		var sb := EarthHeavenPerk.stone_bonus(lv, run.board)
		var kind := EarthHeavenPerk.stone_kind(st.def)
		t.check(kind == "" or sb.values().any(func(v: float) -> bool: return v > 0.0), "按种类（%s）给了增益：%s" % [kind, sb])
		st.close_run()
		t.check(not st.is_stone(), "回局外就不是基石了")
		st.set_stone(true)
	# 宝石化
	var target: ItemInstance = null
	for raw in run.board.items():
		if not run.board.acts_as_bag((raw as ItemInstance).def):
			target = raw
			break
	lv.taken["god_earth_gem"] = 1
	var before := {}
	for raw in run.board.items():
		var inst := raw as ItemInstance
		before[inst.uid] = [ItemValue.of_instance(inst), ItemWeight.of_in(inst, run.board)]
	EarthHeavenPerk.on_pick(lv, &"god_earth_gem")
	var doubled := 0
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if inst.state.has(ItemWeight.WEIGHT_MULT_KEY):
			doubled += 1
			t.eq(ItemValue.of_instance(inst), int(before[inst.uid][0]) * 2, "宝石化：价值翻倍")
			t.eq(ItemWeight.of_in(inst, run.board), int(before[inst.uid][1]) * 2, "重量翻倍")
	t.eq(doubled, 1 if target != null else 0, "只动一件")
	# 甄选
	lv.taken["god_earth_select"] = 1
	EarthHeavenPerk.on_pick(lv, &"god_earth_select")
	t.check(EarthHeavenPerk.select_due(lv), "甄选：等着选")
	var p0 := lv.pending()
	t.check(p0 >= 1, "选牌窗多欠一次")
	var offer := lv.offer()
	while not EarthHeavenPerk.select_offer(lv) and lv.pending() > 0 and not offer.is_empty():
		lv.pick(0)
		offer = lv.offer()
	t.eq(offer.size(), 3, "摆出三件")
	if offer.size() == 3:
		var d := EarthHeavenPerk.select_item(lv, offer[1])
		t.check(d != null and d.rarity >= 2 and SearchSession.is_material(d), "都是稀有以上的材料（%s）" % (Names.of(d) if d != null else "-"))
		t.check(lv.card_text(offer[1]).contains(Names.of(d)), "牌面写那件道具")
		t.check(not lv.reroll() and not lv.skip(), "不能刷新、跳过")
		var n0 := run.board.item_count() + (run.storage.items().size() if run.storage != null else 0)
		lv.pick(1)
		t.check(not EarthHeavenPerk.select_due(lv), "选完了")
		t.eq(run.board.item_count() + (run.storage.items().size() if run.storage != null else 0), n0 + 1, "拿到一件")
	# 发掘（作者 12-04：拿了要真的搜一次，见 run_dig）
	EarthHeavenPerk.on_pick(lv, &"god_earth_dig")
	t.eq(EarthHeavenPerk.dig_due(lv), 1, "发掘：拿牌那一下欠一次搜索")
	lv.god_state.erase(EarthHeavenPerk.DIG_KEY)
	# 大地共鸣
	var sn := _node(run, &"search")
	var session := SearchSession.new(sn, run.events.rules.search, run.items, RandomNumberGenerator.new(), 0.5)
	session.only_tags = [&"mineral"]
	EarthHeavenPerk.on_search(lv, session)
	t.eq(session.bonus_items, 0, "没拿大地共鸣：不多翻")
	lv.taken["god_earth_echo"] = 1
	EarthHeavenPerk.on_search(lv, session)
	t.eq(session.bonus_items, 1, "拿了：多翻一件")
	var extra := session._bonus_draw(1)
	t.eq(extra.size(), 1, "多翻的那件")
	var xp0 := lv.xp
	session.bonus_cb.call(extra)
	t.check(lv.xp > xp0, "按稀有度给了经验值")
	run.dispose()


## 作者 12-04 反馈「拿了【发掘】后没有触发搜查」：以前是悄悄塞一件进背包。现在开一次真的搜索（搜索屏），只搜一次、不遇敌，
## 只出材料倾向那一系；不算这个点搜过的次数、不吃攒着的「下一次搜索」；关屏才算还掉
static func run_dig(t: TestCase) -> void:
	t.begin("大地之神 · 发掘：拿牌后当场开一次搜索（不遇敌、一次、按材料倾向），关屏还掉；不算这个点的搜索次数")
	var run := G._start(74, &"earth")
	var lv := LevelModule.of(run)
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	var here := run.current_node()
	var before := int(here.content.get("searches", 0)) if here != null else 0
	lv.pending_searches = 1
	t.check(not EarthHeavenPerk.start_dig(lv), "没欠着：不开")
	EarthHeavenPerk.on_pick(lv, &"god_earth_dig")
	EarthHeavenPerk.on_pick(lv, &"god_earth_dig")
	t.eq(EarthHeavenPerk.dig_due(lv), 2, "拿两次欠两次")
	var opened: Array = []
	run.events.search_shown.connect(func(_n: MapNode, s: SearchSession): opened.append(s))
	t.check(EarthHeavenPerk.start_dig(lv), "开了")
	var session := run.events.current_search
	t.check(session != null and session.detached, "当前会话是发掘那一次")
	t.eq(opened.size(), 1, "给玩家看了搜索屏")
	if session == null:
		run.dispose()
		return
	t.eq(session.searches_done, 1, "当场搜了一次")
	t.check(session.encounter.is_empty() and session.active, "没遇敌，屏开着等拖")
	t.check(session.haul().item_count() > 0, "翻到了东西（%d 件）" % session.haul().item_count())
	t.check(not session.can_search(), "只能搜这一次")
	t.eq(lv.pending_searches, 1, "攒着的「下一次搜索」没被吃掉")
	t.eq(int(here.content.get("searches", 0)) if here != null else 0, before, "这个点搜过的次数不变")
	t.check(not EarthHeavenPerk.start_dig(lv), "开着的时候不再开第二次")
	t.check(run.events.pause_search(), "关屏")
	t.check(run.events.current_search == null, "会话收了，不进「再搜 / 走」")
	t.check(run.events.pending_event() == null, "没有挂着的事件")
	t.eq(EarthHeavenPerk.dig_due(lv), 1, "还掉一次")
	t.check(String(lv.god_state.get("earth_dig_last", "")) != "", "记下翻到的（%s）" % lv.god_state.get("earth_dig_last", ""))
	# 456：出征倾向删了，发掘就是普通搜索
	t.check(EarthHeavenPerk.start_dig(lv), "第二次开了")
	var s2 := run.events.current_search
	t.check(s2 != null and s2.only_tags.is_empty(), "普通搜索的池子")
	run.events.pause_search()
	t.eq(EarthHeavenPerk.dig_due(lv), 0, "都还掉了")
	run.dispose()


static func run_batch_three(t: TestCase) -> void:
	t.begin("大地之神 · 第三批：密道给穿行（3 个点距离之内直接去，不用有路）、驻扎给扎营（脚下变休息点）、压缩成大地结晶（按价值几个、能叠）、提炼加价值和重量")
	var run := G._start(76, &"earth")
	var lv := LevelModule.of(run)
	var belt := BeltModule.of(run)
	if lv == null or belt == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神、有腰带")
		return
	# 扎营：出生点上用
	lv.taken["god_earth_camp"] = 1
	EarthHeavenPerk.on_pick(lv, &"god_earth_camp")
	t.eq(belt.count_of(&"earth_camp"), 1, "驻扎：腰带里多一个扎营")
	var here := run.current_node()
	var why := belt.use(&"earth_camp")
	t.eq(why, "", "能用")
	t.eq(NodeEvents.effective_type(here), &"rest", "脚下变成休息点")
	t.check(run.events.pending_event() != null or bool(here.content.get("used_rest", false)), "当场休息（休息点的事 / 已经歇过）")
	run.events.pending = {}
	# 穿行
	lv.taken["god_earth_tunnel"] = 1
	EarthHeavenPerk.on_pick(lv, &"god_earth_tunnel")
	t.eq(belt.count_of(&"earth_walk"), 1, "密道：腰带里多一个穿行")
	t.check(EarthHeavenPerk.walk_targets(run).is_empty(), "没用之前不能直接去")
	t.eq(belt.use(&"earth_walk"), "", "能用")
	t.check(EarthHeavenPerk.walk_armed(run), "备好了一次")
	t.check(belt.can_use(&"earth_walk") != "" , "一次只备一回")
	# 作者 11-30：三个点的距离、中间不用有路 —— 坐标由地图屏从布局注入（单位 = 一环 / 一层的间距）
	var fallback := EarthHeavenPerk.walk_targets(run)
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id in fallback:
		t.check(int(dist.get(id, 99)) <= 3, "没注入坐标（无头）退回步数：都在 3 步之内（点 %d）" % id)
	var layout := MapLayout.for_graph(run.map)
	t.check(layout != null, "这张图有布局")
	var unit := {}
	if layout != null:
		var px := layout.positions(run.map, Rect2(Vector2.ZERO, layout.canvas_size(run.map)))
		for id in px:
			unit[id] = Vector2(px[id]) / RingLayoutBase.RING_STEP
	run.map_positions = unit
	var here_id := run.travel.current_id
	var origin := Vector2(unit.get(here_id, Vector2.ZERO))
	var targets := EarthHeavenPerk.walk_targets(run)
	var expect: Array[int] = []
	for id in run.map.node_ids():
		if id != here_id and unit.has(id) and origin.distance_to(Vector2(unit[id])) <= 3.02:
			expect.append(id)
	expect.sort()
	t.eq(targets, expect, "能去的 = 地图上 3 个点距离之内的全部点（不看路）")
	var far := -1
	for id in targets:
		if int(dist.get(id, 0)) >= 2:
			far = id
	t.check(far >= 0, "有不相邻的点能去")
	# 造一份坐标：一个隔着很多步的点就在旁边、一个相邻的点放到 4 个点外 —— 只看距离不看路
	var fake := unit.duplicate()
	var remote := -1
	var steps_far := 0
	for id in dist:
		if int(dist[id]) > steps_far:
			steps_far = int(dist[id])
			remote = int(id)
	var nb := run.map.neighbors(here_id)
	if remote >= 0 and steps_far > 3 and not nb.is_empty():
		fake[remote] = origin + Vector2(2.9, 0)
		fake[nb[0]] = origin + Vector2(0, 4.0)
		run.map_positions = fake
		var ft := EarthHeavenPerk.walk_targets(run)
		t.check(ft.has(remote), "离着 %d 步、但就在 3 个点距离内的点能去（中间没路也行）" % steps_far)
		t.check(not ft.has(nb[0]), "有路相连、但在 4 个点外的点不能去")
		run.map_positions = unit
	else:
		t.check(false, "图上有 3 步以外的点、脚下有邻居（造坐标用）")
	if far >= 0:
		t.check(EarthHeavenPerk.walk_to(run, far), "传过去了")
		t.eq(run.travel.current_id, far, "人在那个点上")
		t.check(not EarthHeavenPerk.walk_armed(run), "用掉了")
	# 压缩
	t.check(not EarthHeavenPerk.can_compress_any(run), "没拿压缩：祭坛上没有这一项")
	lv.taken["god_earth_compress"] = 1
	var src: ItemInstance = NatureGifts.give(run, run.items.get_def(&"dense_basalt"))     # 开局棋盘上只有包
	for raw in [] if src != null else run.board.items():
		if EarthHeavenPerk.can_compress(run, raw as ItemInstance):
			src = raw
			break
	if src == null:
		t.check(false, "棋盘上有能压的道具")
		run.dispose()
		return
	var n := EarthHeavenPerk.crystals_for(src)
	t.eq(n, maxi(1, roundi(ItemValue.of_instance(src) / 5.0)), "按原本价值 %d 折成 %d 个" % [ItemValue.of_instance(src), n])
	_home(run, src).remove(src.uid)
	var c := EarthHeavenPerk.compress(run, [src])
	t.check(c != null and c.def.id == &"earth_crystal", "压出一摞大地结晶")
	if c == null:
		run.dispose()
		return
	var home := _home(run, c)
	t.eq([c.stack_count(), ItemValue.of_instance(c), ItemWeight.of_in(c, home)], [n, 5 * n, n], "一个价值 5、重量 1，一摞乘个数")
	t.check(not EarthHeavenPerk.can_compress(run, c), "结晶不能再压")
	# 提炼
	lv.taken["god_earth_refine"] = 1
	EarthHeavenPerk.on_pick(lv, &"god_earth_refine")
	t.eq([ItemValue.of_instance(c), ItemWeight.of_in(c, home)], [6 * n, 2 * n], "提炼：每个价值、重量 +1")
	# 叠
	var more := EarthHeavenPerk.compress(run, [ItemInstance.create(src.def)])
	var more_home := _home(run, more)
	t.check(ItemStack.can_merge(more, c), "同种、同样提炼过的能叠")
	t.check(not ItemStack.can_merge(more, ItemInstance.create(src.def)), "别的道具不能叠")
	t.check(ItemStack.merge(more, more_home, c, home), "叠上了")
	t.eq(c.stack_count(), n * 2, "个数加起来")
	t.check(not more_home.has_item(more.uid), "拖过去的那一摞没了")
	run.dispose()


## 拿一件放进背包（放不下返回 null —— 测试只用棋盘上的）
static func _put(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	return inst if run.board.try_add(inst) else null


static func run_jade(t: TestCase) -> void:
	t.begin("大地之神 · 玉石俱焚（作者 11-28）：开战消耗最高价的道具并打出它的价值；结晶一摞消耗一半；基石、包跳过；没东西不出伤害")
	var run := G._start(77, &"earth")
	var lv := LevelModule.of(run)
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	t.eq(EarthHeavenPerk.jade_uid(run), -1, "没拿牌：不消耗")
	lv.taken["god_earth_jade"] = 1
	t.eq(EarthHeavenPerk.jade_uid(run), -1, "棋盘上只有包和信物：没有能消耗的")
	t.eq(EarthHeavenPerk.effect_for(lv, run.board, run).jade, 0, "也不出伤害")
	var cheap := _put(run, &"dense_basalt")
	var rich := _put(run, &"earth_crystal")
	if cheap == null or rich == null:
		t.check(false, "两件都放上了棋盘")
		run.dispose()
		return
	rich.set_stack(5)
	t.eq(EarthHeavenPerk.jade_uid(run), rich.uid, "挑最贵的：5 个一摞的结晶（%d）比玄武岩（%d）贵" % [ItemValue.of_instance(rich), ItemValue.of_instance(cheap)])
	t.eq(EarthHeavenPerk.effect_for(lv, run.board, run).jade, ItemValue.of_in(rich, run.board), "伤害 = 整摞的价值")
	t.check(EarthHeavenPerk.consume_jade(run) != "", "开打：消耗了")
	t.eq(rich.stack_count(), 2, "5 个消耗一半（向上取整 3 个），剩 2 个")
	cheap.set_stone(true)
	rich.set_stack(1)
	t.eq(EarthHeavenPerk.jade_uid(run), rich.uid, "比结晶贵的玄武岩成了基石：跳过它")
	EarthHeavenPerk.consume_jade(run)
	t.check(not run.board.has_item(rich.uid), "只剩 1 个：这 1 个也消耗掉")
	t.eq(EarthHeavenPerk.jade_uid(run), -1, "剩下的是基石：不消耗")
	cheap.set_stone(false)
	t.eq(EarthHeavenPerk.jade_uid(run), cheap.uid, "不是基石了：轮到它")
	EarthHeavenPerk.consume_jade(run)
	t.check(not run.board.has_item(cheap.uid), "普通道具整件消耗")
	run.dispose()


static func run_start_boons_on_bar(t: TestCase) -> void:
	t.begin("大地之神 · 脚踏实地（作者 12-04）：每件大地 1 层随机增益，全部进 buff 栏（同种并一格，层数合计 = 大地件数）；自强不息等开战属性牌各一格")
	var run := G._start(78, &"earth")
	var lv := LevelModule.of(run)
	if lv == null or run.active_faith_id() != &"earth":
		t.check(false, "开局奉大地之神")
		return
	lv.taken["god_earth_grounded"] = 1
	for id in ["bandage", "bandage", "bandage", "bandage", "bandage", "bandage", "bandage", "bandage", "antler", "antler", "beeswax", "beeswax"]:
		_put(run, StringName(id))
	var grounds := EarthHeaven.count_of(EarthHeaven.roles(run.board, true), EarthHeaven.GROUND)
	t.check(grounds >= 4, "摆出几件大地（%d 件）" % grounds)
	var spec := run.compile_player()
	var axis_total := 0
	for a in spec.axes:
		axis_total += absi(int(spec.axes[a]))
	t.eq(axis_total, grounds, "随机增益层数 = 大地件数")
	var bar_total := 0
	for p in spec.passives:
		var n := p as PassiveNote
		if String(n.id).begins_with("axis:"):
			bar_total += n.stacks
	t.eq(bar_total, grounds, "buff 栏里轴格的层数合计 = 大地件数（生命上限、回复也画）")
	lv.taken["god_earth_strive"] = 1
	lv.taken["god_earth_vital"] = 1
	spec = run.compile_player()
	var ids: Array = []
	for p in spec.passives:
		ids.append(String((p as PassiveNote).id))
	t.check(ids.has("card:god_earth_vital"), "生机进栏：%s" % str(ids))
	var domes := EarthHeaven.count_of(EarthHeaven.roles(run.board, true), EarthHeaven.DOME)
	t.eq(ids.has("card:god_earth_strive"), domes > 0, "自强不息：有穹顶才进栏（穹顶 %d 件）" % domes)
	run.dispose()


## 作者 12-05「发掘拿完还是不触发」：升级多半是走进一个点时升的，选牌窗叠在那个点的界面上弹（流程已经换到那一屏），
## 选完那一刻不在地图上，开不了；以前回到地图也不再试。走真的地图屏：在点的界面上拿了，不开；回到地图就开搜索屏
static func frame_dig_from_map(t: TestCase, root: Window) -> void:
	t.begin("大地之神 · 发掘：走进点时弹的选牌里拿了，回到地图就进搜索屏；在地图上拿了，关窗就进")
	var NodeScreens: GDScript = load("res://tests/ui/test_node_screens.gd")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	game.save_path = "user://test_dig_run.json"
	game.meta_path = "user://test_dig_meta.json"
	game.settings_path = "user://test_dig_settings.json"
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	var run := flow.begin(c.chapter, kit, 5)
	if run == null:
		t.check(false, "开局")
		game.queue_free()
		return
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(run.map.entry_ids[0])
	run.selected_faith = &"earth"
	var lv := LevelModule.of(run)
	lv.gain(500.0, &"test")
	var map = game.base()
	if not map.level_pick_open():
		map.show_level_pick()
	var panel: LevelPickPanel = map.level_pick_panel()
	t.check(panel != null and lv.pending() > 0, "选牌窗开着")
	# 走进点时弹的：流程已经在那个点的界面上
	flow.screen = GameFlow.Screen.EVENT
	var guard := 0
	while panel != null and lv.pending() > 0 and guard < 60:
		guard += 1
		var at := lv.offer().find(&"god_earth_dig")
		if at < 0 and not lv.offer_ids.is_empty():
			lv.offer_ids[0] = &"god_earth_dig"
			at = 0
		panel.choose(maxi(at, 0))
	t.check(not map.level_pick_open(), "选完关窗")
	t.check(EarthHeavenPerk.dig_due(lv) > 0, "欠着发掘")
	map._maybe_dig()
	t.check(run.events.current_search == null, "在点的界面上：先不开")
	# 回到地图
	flow.screen = GameFlow.Screen.MAP
	var src := FileAccess.get_file_as_string("res://ui/game/map_screen.gd")
	t.check(src.contains("if s == GameFlow.Screen.MAP:\n\t\t\t_maybe_changed.call_deferred()\n\t\t\t_maybe_dig.call_deferred()"), "回到地图那一下接着试发掘")
	map._maybe_dig()
	t.eq(flow.screen, GameFlow.Screen.SEARCH, "回到地图：进了搜索屏")
	var s := run.events.current_search
	t.check(s != null and s.detached and s.haul().item_count() > 0, "是发掘那一次，翻到了东西")
	game.queue_free()
	for f in ["user://test_dig_run.json", "user://test_dig_meta.json", "user://test_dig_settings.json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
