## 序章（作者定，报告 083）：只有布鲁图斯、一条路的教程图 —— 搜（两次、必不遇敌）→ 整理 → 战斗 → 战利品 → 搜（三次、第三次必遇敌）→ 战斗 → 战利品 → 精英 → 撤离；
## 通关解锁第一章。期望从数据推：地图文件里写的点、事件、搜索的次数与固定的收获，都读文件断言；教程能打赢用真的战斗模拟验。
extends RefCounted

## 与 Support.paths("prologue") 是同一组路径（flow / cleanup 按前缀算）
const SAVE := "user://test_prologue_run.json"
const META := "user://test_prologue_meta.json"
const Support := preload("res://tests/run/flow_support.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("prologue", ["characters", "events", "faiths"])


static func _brutus(c: TestSupport.Content) -> CharacterDef:
	for ch in c.characters:
		if ch.id == &"brutus":
			return ch
	return null


static func _start(c: TestSupport.Content, p_seed: int = 7) -> RunState:
	var s := RunState.start(c.prologue, p_seed, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], _brutus(c))
	if s == null:
		return null
	s.event_defs = c.events
	s.faith_defs = c.faiths
	CraftingModule.of(s).recipes = RecipeDef.load_all()     # 114：序章一教合成
	s.pick_spawn(s.map.entry_ids[0])
	return s


## 084：敌人和玩家一样 —— 有包、道具全在包里、每件都摆得上（重建出的件数 = 写的件数）；必掉的都是身上有的
static func _check_enemy_bags(t: TestCase, c: TestSupport.Content, content: Dictionary, who: String) -> void:
	var board := EnemyKit.board_of(content, c.items)
	var entries: Array = content.get("items", [])
	t.eq(board.item_count(), entries.size(), "%s：%d 件都摆上了" % [who, entries.size()])
	t.check(board.requires_bag, "%s：道具依托背包" % who)
	var bags := 0
	var inside := {}
	for inst in board.items():
		var it := inst as ItemInstance
		if it.def.is_bag:
			bags += 1
			for uid in board.contents_of(it.uid):
				inside[uid] = true
	t.check(bags > 0, "%s：背着包" % who)
	for inst in board.items():
		var it := inst as ItemInstance
		if not it.def.is_bag:
			var covered := inside.has(it.uid)
			if not covered:
				covered = true
				for cell in it.cells():
					if board.bag_at(cell) == GridInventory.EMPTY_UID:
						covered = false
			t.check(covered, "%s：%s 在包里" % [who, it.def.display_name])
	var carried := DropResolver.carried_ids(content)
	for id in content.get("guaranteed_drops", []):
		t.check(carried.has(StringName(String(id))), "%s：必掉的 %s 是身上有的" % [who, id])


## 一条路：按 tier 排的节点
static func _path(g: MapGraph) -> Array[MapNode]:
	var out: Array[MapNode] = []
	for id in g.node_ids():
		out.append(g.get_node(id))
	out.sort_custom(func(a: MapNode, b: MapNode) -> bool: return a.tier < b.tier)
	return out


## 教程里到某个点为止能拿到的全部东西：搜到的 + 遭遇敌人必掉的
static func _finds_until(path: Array[MapNode], upto: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in mini(upto + 1, path.size()):
		for round_ in path[i].content.get("search_finds", []):
			for id in round_:
				out.append(StringName(String(id)))
		for id in (path[i].content.get("encounter", {}) as Dictionary).get("guaranteed_drops", []):
			out.append(StringName(String(id)))
	return out


## 布鲁图斯背着这些东西的战斗单位（初始包 + 尽量塞）
static func _player(c: TestSupport.Content, ids: Array[StringName]) -> CombatantSpec:
	var ch := _brutus(c)
	var board := GridInventory.new(ch.board_size, 1, true)
	for bag_id in ch.starting_bags:
		board.try_add(ItemInstance.create(c.items.get_def(bag_id), 0), true)
	# 143：捡到的包先摆（玩家也是先摆包再往里塞），再大件先放 —— 异形装备大了，贪心按捡到的顺序塞会白白剩下放不进的空隙
	var sorted := ids.duplicate()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool:
		var da := c.items.get_def(a)
		var db := c.items.get_def(b)
		if da.is_bag != db.is_bag:
			return da.is_bag
		return da.cell_count() > db.cell_count() if da.cell_count() != db.cell_count() else String(a) < String(b))
	for id in sorted:
		board.try_add(ItemInstance.create(c.items.get_def(id), 0), true)
	var ctx := RunContext.new()
	for e in ch.run_effects():
		e.modify(ctx)
	var base := ch.baseline()
	for key in ctx.stat_bonus:
		base.base_stats[String(key)] = float(base.base_stats.get(String(key), 0.0)) + float(ctx.stat_bonus[key])
	var spec := BattleCompiler.compile_board(board, base)
	spec.set_rules.append_array(ch.combat_rules())     # 136：角色技能的战斗规则（布鲁图斯「坚韧」），一局里编译玩家时也挂
	return spec


static func run_data(t: TestCase) -> void:
	t.begin("序章 · 章节与地图：预设的一条路（生 → 搜 → 战 → 搜 → 精 → 撤）、每个点配了教程事件、搜索点的次数 / 曲线 / 固定收获、战斗点写死的敌人、只有布鲁图斯、不能带东西、通关解锁第一章")
	var c := _content()
	t.not_null(c.prologue, "有序章")
	if c.prologue == null:
		return
	t.eq(c.prologue.map_source.mode, MapSource.Mode.PRESET, "地图是预设")
	t.eq(c.prologue.characters, [&"brutus"] as Array[StringName], "只有布鲁图斯")
	t.check(not c.prologue.allow_carry_in, "不能从仓库带东西")
	t.check(c.prologue.skip_setup and c.prologue.auto_spawn and c.prologue.intro_event == &"tut_intro", "序章不走开局屏、开局就在出生点、先过 intro 事件（084）")
	t.not_null(c.events.get(&"tut_intro", null), "intro 事件存在")
	t.check(c.prologue.grants_unlock != &"" and c.chapter1.requires_unlock == &"prologue2_done", "序章通关开序章二，两张序章都通关才开第一章（085 / 113；377 删了序章三）")
	t.check(c.prologue.order < c.chapter1.order, "序章排在第一章前面")
	var g := c.prologue.map_source.resolve(1)
	t.not_null(g, "预设载入并过了校验：%s" % c.prologue.map_source.last_error)
	if g == null:
		return
	t.eq(g.layout_kind, &"line", "一条线的布局")
	t.not_null(MapLayout.for_graph(g), "布局登记过")
	var path := _path(g)
	var types: Array = []
	for n in path:
		types.append(n.type)
		t.check(g.edges_of(n.id).size() <= 2, "点 %d 最多两条边（一条路）" % n.id)
	t.eq(types, [&"spawn", &"search", &"battle", &"rest", &"search", &"elite", &"extract"], "顺序：生 → 搜 → 战 → 歇 → 搜 → 精 → 撤（D3 首战后加一个休息点）")
	t.eq(g.entry_ids, [path[0].id] as Array[int], "出生点是第一个")
	t.eq(g.goal_ids, [path[-1].id] as Array[int], "终点是撤离点")
	for i in range(1, path.size()):
		var n := path[i]
		var eid := String(n.content.get("event", ""))
		t.check(eid != "" and c.events.has(StringName(eid)), "点 %d 配了教程事件 %s" % [n.id, eid])
		if n.type == &"battle" or n.type == &"elite":
			t.check(EnemyKit.has_enemy(n.content) and c.enemies.enemy(StringName(String(n.content["enemy"]))) != null, "点 %d 写死了敌人 %s" % [n.id, n.content.get("enemy", "")])
			for entry in n.content.get("items", []):
				t.not_null(c.items.get_def(StringName(String(entry["id"]))), "敌人的道具 %s 存在" % entry["id"])
			_check_enemy_bags(t, c, n.content, "点 %d 的敌人" % n.id)
		if n.type == &"search" and n.content.has("encounter"):
			_check_enemy_bags(t, c, n.content["encounter"], "点 %d 的遭遇" % n.id)
		if n.type == &"search":
			for round_ in n.content.get("search_finds", []):
				for id in round_:
					t.not_null(c.items.get_def(StringName(String(id))), "固定收获 %s 存在" % id)
	# 第一个搜索点：两次、必不遇敌；第二个：三次、至少三次、第三次必遇敌、遭遇写死
	var s1 := path[1].content
	var s2 := path[4].content
	t.eq(int(s1.get("search_max", 0)), 2, "第一个搜索点搜两次")
	var all_zero := true
	for v in s1.get("search_curve", [1.0]):
		if float(v) > 0.0:
			all_zero = false
	t.check(all_zero, "第一个搜索点必不遇敌")
	t.eq(int(s2.get("search_max", 0)), 3, "第二个搜索点搜三次")
	# 084：搜索循环的事件都配了、全是强制搜（没有「离开」）；遭遇的敌人必掉一个包
	for eid in ["tut_search_1", "tut_search_1_again", "tut_search_1_done", "tut_search_2", "tut_search_2_again_1", "tut_search_2_again_2", "tut_search_2_encounter"]:
		var d: EventDef = c.events.get(StringName(eid), null)
		t.not_null(d, "教程事件 %s 存在" % eid)
		if d != null:
			t.eq(d.options.size(), 1, "%s 只有一个选项（序章不给不搜的选择）" % eid)
	t.eq(s1.get("search_again_events", []), ["tut_search_1_again"], "第一个搜索点搜一次之后的事件")
	t.eq(String(s1.get("search_done_event", "")), "tut_search_1_done", "第一个搜索点搜完的事件")
	t.eq(s2.get("search_again_events", []), ["tut_search_2_again_1", "tut_search_2_again_2"], "第二个搜索点两次之后各一屏")
	t.check(String((c.events.get(&"tut_search_2_again_2") as EventDef).text).contains("包"), "第二次之后的文字提示包装不下")
	t.eq(String(s2.get("search_encounter_event", "")), "tut_search_2_encounter", "遭遇的事件")
	var drops: Array = (s2["encounter"] as Dictionary).get("guaranteed_drops", [])
	var has_bag := false
	for id in drops:
		var dd := c.items.get_def(StringName(String(id)))
		if dd != null and dd.is_bag:
			has_bag = true
	t.check(has_bag, "遭遇的敌人必掉一个包（%s）" % str(drops))
	var curve: Array = s2.get("search_curve", [])
	t.check(curve.size() == 3 and float(curve[2]) >= 1.0 and float(curve[0]) == 0.0 and float(curve[1]) == 0.0, "第三次必遇敌、前两次不遇")
	t.check(s2.has("encounter") and EnemyKit.has_enemy(s2["encounter"]), "遭遇写死了")
	# 打得赢：用教程里到那一步为止搜到的东西对着每个敌人模拟几个种子
	var fights := [[path[2].content, 1], [s2["encounter"], 2], [path[5].content, 3]]     # 遭遇那一次什么都翻不到：只带到第二个点的收获
	for f in fights:
		var me := _player(c, _finds_until(path, int(f[1])))
		var foe := EnemyKit.spec_of(f[0], c.enemies, null, c.items)
		var wins := 0
		for seed_ in range(1, 6):
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_
			if BattleSim.run(me, foe, rng, 60.0).winner == 0:
				wins += 1
		t.eq(wins, 5, "带着到那时的收获能打赢 %s（五个种子全赢）" % f[0]["enemy"])


static func run_walkthrough(t: TestCase) -> void:
	t.begin("序章 · 走一遍：搜索循环（搜索 → 关闭回事件 → 再搜 → 搜完事件）→ 整理事件只有「进入战前准备」→ 战斗赢 → 战利品 → 第二点两次之后第三次遭遇事件 → 迎战赢 → 余波事件 → 战利品里有包 → 精英赢 → 撤离")
	_walk(t, 7)


## 309（v5.85 体验 D 批）：报告里出事的种子 71888 照样走通 —— 第一战掉的是普通匕首、真的合成、过守卫
static func run_walkthrough_71888(t: TestCase) -> void:
	t.begin("309 · 序章种子 71888 走一遍：必掉普通匕首、合成涂毒匕首、守卫正门开、撤离")
	_walk(t, 71888)


static func _walk(t: TestCase, p_seed: int) -> void:
	var c := _content()
	var s := _start(c, p_seed)
	t.not_null(s, "按布鲁图斯开局")
	if s == null:
		return
	walk_from_spawn(t, c, s)


static func walk_from_spawn(t: TestCase, c: TestSupport.Content, s: RunState) -> void:
	var path := _path(s.map)
	t.eq(s.board.item_count(), _brutus(c).starting_bags.size(), "开局只有包")
	# 搜索点 1
	t.check(s.step_to(path[1].id), "走到搜索点")
	var ev := s.events.pending_event()
	t.check(ev != null and ev.id == StringName(String(path[1].content["event"])), "先看教程事件")
	var shown: Array = []
	s.events.search_shown.connect(func(_n: MapNode, _ss: SearchSession): shown.append(1))
	t.check(s.events.choose(0), "选「搜索」：自动搜一次")
	var session := s.events.current_search
	t.not_null(session, "开了搜索会话")
	if session == null:
		return
	t.eq(session.max_total(), 2, "能搜两次")
	t.eq(session.searches_done, 1, "已经搜了一次")
	t.eq(shown.size(), 1, "给看了一回搜索屏")
	var finds: Array = path[1].content["search_finds"]
	var want0: Array = []
	for id in finds[0]:
		want0.append(StringName(String(id)))
	t.eq(session.found, want0, "第一次搜到写死的东西")
	t.check(s.events.pause_search(), "关闭搜索屏")
	ev = s.events.pending_event()
	t.check(ev != null and ev.id == &"tut_search_1_again", "回到事件屏：「再翻一次」")
	t.check(s.events.choose(0), "再搜一次")
	t.eq(session.searches_done, 2, "搜了两次")
	t.eq(shown.size(), 2, "又给看了一回搜索屏")
	t.check(session.is_exhausted() and session.active, "搜满了不能再搜，会话还开着")
	t.check(s.events.pause_search(), "关闭搜索屏")
	ev = s.events.pending_event()
	t.check(ev != null and ev.id == &"tut_search_1_done", "回到事件屏：「翻遍了」")
	t.check(s.events.choose(0), "继续")
	t.check(not session.active and s.events.current_search == null, "会话结束了")
	t.check(path[1].is_visited(), "点用过了")
	t.check(s.pending_loot == null, "作者 2026-10-16：不弹战利品屏")
	t.check(s.storage.item_count() >= 3, "收获掉在地上（%d 件）" % s.storage.item_count())
	# 整理：地上一挪步就清（080），先把搜到的都放进包里（有没有武器的门在战前准备屏上，084）
	# 123：全部拾取先进背包，放不下的才到地上 —— 两边都看
	var weapon: ItemInstance = null
	for inst in s.board.items() + s.storage.items():
		if (inst as ItemInstance).def.tags.has(&"weapon") and weapon == null:
			weapon = inst
	for inst in s.storage.items().duplicate():
		s.equip((inst as ItemInstance).uid)
	t.not_null(weapon, "第一次搜到了武器")
	t.eq(s.storage.item_count(), 0, "都放进包里了")
	t.check(s.step_to(path[2].id), "走到战斗点")
	ev = s.events.pending_event()
	t.check(ev != null and ev.id == StringName(String(path[2].content["event"])), "先看「整理」事件")
	t.eq(ev.options.size() if ev != null else 0, 1, "只有「进入战前准备」一个选项（084）")
	t.check(ev != null and (ev.options[0] as EventOption).label == "进入战前准备", "选项叫「进入战前准备」")
	t.check(bool(s.events.option_state(0)["ok"]), "随时能选")
	var v0 := s.vitality.current
	t.check(s.events.choose(0), "进入战前准备（直接驱动 RunState 不停战前屏，立刻开打）")
	t.eq(int(s.tally["battles_won"]), 1, "打赢了")
	t.eq(s.vitality.current, v0, "没扣体力")
	t.not_null(s.pending_loot, "战利品")
	s.take_all_loot()
	for inst in s.storage.items().duplicate():
		s.equip((inst as ItemInstance).uid)
	# D3 休息点：先讲体力，满体力选「不用歇」也算过
	t.check(s.step_to(path[3].id), "走到休息点")
	ev = s.events.pending_event()
	t.check(ev != null and ev.id == &"tut_rest", "休息点的教程事件")
	t.eq(ev.options.size() if ev != null else 0, 3, "歇一下、多歇一会、不用歇")
	t.check(s.events.choose(2), "满体力：不用歇，接着走")
	t.is_null(s.events.pending_event(), "事件关了")
	# 搜索点 2
	t.check(s.step_to(path[4].id), "走到第二个搜索点")
	t.check(s.events.choose(0), "选「搜索」：第一次")
	session = s.events.current_search
	t.eq(session.searches_done, 1, "搜了一次")
	t.check(s.events.pause_search() and s.events.pending_event().id == &"tut_search_2_again_1", "关闭 → 「还有」")
	t.check(s.events.choose(0), "再搜一次：第二次")
	t.eq(session.searches_done, 2, "搜了两次")
	t.check(s.events.pause_search() and s.events.pending_event().id == &"tut_search_2_again_2", "关闭 → 「包装不下了」")
	t.check(s.events.choose(0), "再搜一次：第三次")
	t.eq(session.encounter, path[4].content["encounter"], "第三次遭遇 = 写死的那个")
	var expect_found := 0
	for round_ in path[4].content["search_finds"]:
		expect_found += (round_ as Array).size()
	t.eq(session.found.size(), expect_found, "遭遇那一次什么都没翻到（前两次共 %d 件）" % expect_found)
	t.check(not session.active, "会话结束（遭遇）")
	ev = s.events.pending_event()
	t.check(ev != null and ev.id == &"tut_search_2_encounter", "直接到「惊动了」事件，不开搜索屏")
	t.eq(int(s.tally["battles_won"]), 1, "还没打")
	t.check(s.events.choose(0), "迎战")
	t.eq(int(s.tally["battles_won"]), 2, "遭遇也打赢了")
	t.eq(s.phase, RunState.Phase.ON_MAP, "还在图上")
	# 091（作者定）：打赢了会话接着开、还能再搜 —— 回到「再搜 / 走」那一屏（这里是教程的第二段 again 事件，搜满则是 done）
	ev = s.events.pending_event()
	t.check(ev != null and (ev.id == &"tut_search_2_again_2" or ev.id == &"search_done"), "打完回到「再搜 / 走」那一屏（%s）" % (String(ev.id) if ev != null else "?"))
	t.check(s.events.current_search == session and session.active and not path[4].is_visited(), "会话接着开、点还没用过（还能搜）")
	var leave_at := 0
	if ev != null:
		for i in ev.options.size():
			if (ev.options[i] as EventOption).label == "离开":
				leave_at = i
	t.check(s.events.choose(leave_at), "离开")
	t.check(s.events.current_search == null and path[4].is_visited(), "走了：会话收了、点用过了")
	t.not_null(s.pending_loot, "战利品（敌人掉的 + 前两次的收获）")
	var got_bag := false
	if s.pending_loot != null:
		for inst in s.pending_loot.items():
			if (inst as ItemInstance).def.is_bag:
				got_bag = true
	t.check(got_bag, "战利品里有一个包")
	if s.pending_loot != null:
		s.take_all_loot()
	var ground := s.storage.items().duplicate()
	var total_items := s.board.item_count() + ground.size()
	for inst: ItemInstance in ground:
		s.equip(inst.uid)
		t.ne(s.board.has_item(inst.uid), s.storage.has_item(inst.uid), "拾取后只在包或地上一处 %d" % inst.uid)
	t.eq(s.board.item_count() + s.storage.item_count(), total_items, "装备前后物品总数不变")
	# 精英（114 / 310）：先把毒药瓶贴着匕首点锤合成涂毒匕首，门才开
	t.check(s.step_to(path[5].id), "走到精英")
	ev = s.events.pending_event()
	t.check(ev != null and ev.id == &"tut_elite", "精英的教程事件")
	t.check(not bool(s.events.option_state(0)["ok"]), "还没合成：「进入战前准备」灰着")
	t.check(not bool(s.events.option_state(1)["ok"]), "手里有匕首：退路「就这么上」不出现")
	t.check(ev != null and (ev.options[0] as EventOption).hint_when_hidden.contains("{item:poison_vial}"), "灰着的选项有一句提示")
	t.check(ev != null and bool(s.events.option_state(ev.options.size() - 1)["ok"]), "「先回地图」随时能选")
	var knife := _find(s, &"knife")
	var vial := _find(s, &"poison_vial")
	t.check(knife != null and vial != null, "身上有匕首和毒药瓶（点 2 必掉匕首、点 3 第一次搜到毒药瓶）")
	if knife == null or vial == null:
		return
	if not s.board.has_item(knife.uid):
		s.equip(knife.uid)
	var knife_cells := {}
	for kc in knife.cells():
		knife_cells[knife.origin + kc] = true
	if s.storage.has_item(vial.uid):     # 拿起来，摆到匕首旁边
		s.storage.remove(vial.uid)
	else:
		s.board.remove(vial.uid)
	var beside := false
	for pass_ in 2:     # 先找匕首旁边的空格；都占着就像玩家那样把挡着的一件挪到地上
		for cell in knife_cells:
			for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var at: Vector2i = cell + d
				if beside or knife_cells.has(at) or not s.board.in_bounds(at):
					continue
				if pass_ == 1:
					var other := s.board.cell_uid(at)
					var it := s.board.get_item(other) if other != GridInventory.EMPTY_UID else null
					if it != null and not s.board.acts_as_bag(it.def) and it.uid != knife.uid:
						s.board.remove(it.uid)
						s.storage.admit(it)
				beside = s.board.place(vial, at, 0)
	t.check(beside, "毒药瓶摆在匕首旁边")
	var pair_cells := knife_cells.duplicate()
	pair_cells[vial.origin] = true
	var made := CraftingModule.of(s).fuse(knife.uid, vial.uid)
	t.check(bool(made["ok"]) and String(made["where"]) == "board", "点锤：合成，落在棋盘上")
	var pk := _find(s, &"poisoned_knife")
	t.check(pk != null and s.board.has_item(pk.uid) and pair_cells.has(pk.origin), "涂毒匕首落在两件原来的占格里")
	t.check(_find(s, &"knife") == null and _find(s, &"poison_vial") == null, "两件原料没了")
	t.check(bool(s.events.option_state(0)["ok"]), "合成了：门开了")
	# 220 §2.2：翻出弯刀那条事件提示带上它 —— 涂毒匕首 + 弯刀对守卫，这一场打得出菌血（序章一的「第一次反应」）
	var scim := _find(s, &"scimitar")
	t.check(scim != null, "弯刀在身上（点 3 第一次翻出来的）")
	if scim != null and not s.board.has_item(scim.uid):
		s.equip(scim.uid)
	t.check(scim != null and s.board.has_item(scim.uid), "弯刀放进了包里")
	var reacted: Array[StringName] = []
	s.events.battle_finished.connect(func(_n, r: BattleResult, _w): reacted.append_array(ReactionResolver.reactions_in(r.log)))
	t.check(s.events.choose(0), "开打精英")
	t.eq(int(s.tally["battles_won"]), 3, "精英也赢了")
	t.check(reacted.has(&"poison_bleed"), "220：涂毒匕首 + 弯刀打守卫，打出了菌血（%s）" % [reacted])
	if s.pending_loot != null:
		s.take_all_loot()
	# 撤离
	t.check(s.step_to(path[6].id), "走到撤离点")
	ev = s.events.pending_event()
	t.check(ev != null and ev.id == StringName(String(path[6].content["event"])), "撤离的教程事件")
	t.eq(NodeEvents.effective_type(s.current_node()), &"extract", "站在撤离点上")
	t.check((ev.options[0] as EventOption).label == "撤离", "对话里第一项就是「撤离」（085）")
	t.check(s.events.choose(0), "选「撤离」")
	t.eq(s.phase, RunState.Phase.EXTRACTED, "这一局撤出来了（不用再按右栏的按钮）")
	t.eq(int(s.tally["battles_lost"]), 0, "一场没输")


## 棋盘或地上第一件这个 id 的道具
static func _find(s: RunState, id: StringName) -> ItemInstance:
	for c in [s.board, s.storage]:
		for inst in (c as ItemContainer).items():
			if (inst as ItemInstance).def.id == id:
				return inst
	return null


## 114：序章一教合成 —— 匕首必掉、毒药瓶第一次就搜到；没拿到匕首（打输了 / 没捡）有退路，不卡死
static func run_crafting_gate(t: TestCase) -> void:
	t.begin("114 · 序章一：拾荒者必掉匕首、点 3 第一次搜到毒药瓶；精英门要涂毒匕首（灰显 + 提示）；没有匕首时退路出现；220：序章一没有规则卡")
	var c := _content()
	var g := c.prologue.map_source.resolve(1)
	var path := _path(g)
	t.eq(path[2].content.get("guaranteed_drops", []), ["knife"], "拾荒者必掉匕首")
	t.check((path[4].content["search_finds"][0] as Array).has("poison_vial"), "第一次搜到毒药瓶")
	t.check(c.prologue.rules.is_empty(), "220：序章一的规则卡删了")
	var s := _start(c)
	t.check(_find(s, &"knife") == null and s.storage.item_count() == 0, "开局只有包")
	# 直接站到精英点上看门（没匕首、没毒药瓶）
	s.events.pending = {"node": path[5].id, "event": "tut_elite", "type": "elite"}
	t.check(not bool(s.events.option_state(0)["ok"]), "没有涂毒匕首：进不去")
	t.check(bool(s.events.option_state(1)["ok"]), "也没有匕首：退路「直接准备战斗」能选")
	s.board.try_add(ItemInstance.create(c.items.get_def(&"knife")), true)
	t.check(bool(s.events.option_state(1)["ok"]), "309：只有匕首、没毒药 —— 还是凑不齐，退路照样在")
	s.board.try_add(ItemInstance.create(c.items.get_def(&"poison_vial")), true)
	t.check(not bool(s.events.option_state(1)["ok"]), "匕首 + 毒药都在：退路藏起来（要先合成）")
	Support.cleanup("prologue")


## 309（v5.85 体验 E01）→ 312（赐福合成，方案 §5、§8.3）：旧档在守卫门口只有赐福匕首 + 毒药 —— 赐福匕首能直接合，不再补发普通匕首；
## 合出的赐福涂毒匕首照样开正门；真没有匕首才补领一把（只一次）
static func run_old_save_knife_once(t: TestCase) -> void:
	t.begin("312 · 旧档：赐福匕首 + 毒药凑得齐、不补发；赐福涂毒匕首开正门；真没匕首才补领一把（只一次）")
	var c := _content()
	var g := c.prologue.map_source.resolve(1)
	var path := _path(g)
	var s := _start(c)
	s.meta = MetaState.new()
	var brute := ItemInstance.create(c.items.get_def(&"knife_brute"))
	s.board.try_add(brute, true)
	var vial := ItemInstance.create(c.items.get_def(&"poison_vial"))
	s.board.try_add(vial, true)
	s.events.pending = {"node": path[5].id, "event": "tut_elite", "type": "elite"}
	t.check(not bool(s.events.option_state(1)["ok"]), "赐福匕首 + 毒药凑得齐：跳过藏起来，要先合成")
	t.check(not bool(s.events.option_state(2)["ok"]), "手里有赐福匕首：不补发普通匕首")
	t.check(not bool(s.events.option_state(0)["ok"]), "还没合：正门关着")
	var res := CraftingModule.of(s).resolve(brute.def, vial.def)
	t.eq(StringName(res.get("output_id", &"")), &"poisoned_knife_brute", "这两件合出赐福涂毒匕首")
	s.board.remove(brute.uid)
	s.board.remove(vial.uid)
	var made := ItemInstance.create(c.items.get_def(&"poisoned_knife_brute"))
	s.board.try_add(made, true)
	t.check(bool(s.events.option_state(0)["ok"]), "赐福涂毒匕首：正门开着")
	t.check(not bool(s.events.option_state(1)["ok"]), "有成品：跳过藏着")
	s.board.remove(made.uid)
	s.board.try_add(ItemInstance.create(c.items.get_def(&"poison_vial")), true)
	t.check(bool(s.events.option_state(2)["ok"]), "只剩毒药、没有匕首：能补领")
	t.check(s.events.choose(2), "选补领")
	t.not_null(_find(s, &"knife"), "拿到一把普通匕首")
	t.eq(s.meta.flag(&"tut_knife_given"), 1, "记了领过")
	s.events.pending = {"node": path[5].id, "event": "tut_elite", "type": "elite"}
	t.check(not bool(s.events.option_state(2)["ok"]), "手里有普通匕首：不再给")
	var k := _find(s, &"knife")
	if s.board.items().has(k):
		s.board.remove(k.uid)
	else:
		s.storage.remove(k.uid)
	t.check(not bool(s.events.option_state(2)["ok"]), "卖掉 / 丢了也不再补：只一次")
	t.check(bool(s.events.option_state(1)["ok"]), "这时只剩跳过")
	s.events.choose(1)
	t.eq(s.meta.flag(&"tut_craft_skipped"), 1, "选了跳过就记跳过，不算合成过")
	Support.cleanup("prologue")


static func run_gating(t: TestCase) -> void:
	t.begin("序章 · 开局屏的门：没通关只列序章、序章只能选布鲁图斯；撤离成功给解锁，第一章随之出现并排在序章后面")
	var c := _content()
	Support.cleanup("prologue")
	var f := GameFlow.new(c.items, c.enemies, c.sets, MetaState.new())
	f.chapters = GameFlow.load_chapters()
	f.characters = c.characters
	f.event_defs = c.events
	f.save_path = SAVE
	f.meta_path = META
	var avail := f.available_chapters()
	t.eq(avail.size(), 1, "没通关只列一章")
	t.check(not avail.is_empty() and avail[0].id == &"prologue", "列的是序章")
	var chars := f.characters_for(c.prologue)
	t.eq(chars.size(), 1, "序章只能选一个角色")
	t.check(not chars.is_empty() and chars[0].id == &"brutus", "是布鲁图斯")
	t.eq(f.characters_for(c.chapter1).size(), c.characters.size(), "第一章全部角色都能选")
	# 084：主菜单「新的一局」直接开序章（只有它可选、skip_setup），先弹 intro，「出发」之后才是地图
	f.new_run()
	var run := f.run
	t.not_null(run, "「新的一局」直接开了序章，不经开局屏")
	if run == null:
		return
	t.check(run.chapter == c.prologue and run.character_id == &"brutus", "章是序章、角色是布鲁图斯")
	t.eq(run.phase, RunState.Phase.ON_MAP, "已经站在出生点上")
	t.eq(f.screen, GameFlow.Screen.EVENT, "先过 intro 事件屏")
	t.check((f.last_payload.get("def", null) as EventDef).id == &"tut_intro", "是 tut_intro")
	t.check(f.choose_event(0), "出发")
	t.eq(f.screen, GameFlow.Screen.MAP, "→ 地图")
	t.check(not run.travel.available_moves().is_empty(), "能走")
	# 直接站到撤离点上撤（走一遍在上一组验过了）
	run.travel.start_at(run.map.goal_ids[0])
	t.check(f.extract(), "撤离")
	t.check(f.meta.has_unlock(c.prologue.grants_unlock), "拿到了解锁 %s" % c.prologue.grants_unlock)
	t.eq(f.screen, GameFlow.Screen.RESULT, "→ 结算")
	t.eq(int(f.last_tutorial_reward.get("funds", -1)), c.prologue.tutorial_funds, "统一教程 B：撤离成功发第一段的固定金币")
	t.eq(TutorialRewards.state_of(f.meta, &"prologue"), TutorialRewards.COMPLETED, "账本记成正常完成")
	t.check(f.meta.funds >= c.prologue.tutorial_funds, "金币进了局外余额")
	var nxt := f.next_chapter()
	t.check(nxt != null and nxt.id == &"prologue_2", "下一段是序章二（只是先后，不直接开）")
	f.finish_result()
	t.eq(f.screen, GameFlow.Screen.META, "统一教程：结算后回基地，不直接开下一段")
	t.check(f.run == null or f.run.chapter.id != &"prologue_2", "序章二没有自己开")
	t.check(not f.tutorial_allows(c.chapter1) and f.tutorial_allows(f.chapter_of(&"prologue_2")), "出战只开得了序章二，常规图锁着")
	t.eq(f.begin(c.chapter1, null, 1), null, "直接开常规图也被拦")
	f.to_main_menu()
	avail = f.available_chapters()
	t.check(avail.size() == 1 and avail[0].id == &"prologue_2", "序章收起、序章二顶上（085）：%s" % str(avail.map(func(x: ChapterDef) -> String: return String(x.id))))
	f.meta.grant_unlock(&"prologue2_done")
	avail = f.available_chapters()
	t.check(avail.size() == 1 and avail[0].id == &"free_mode", "P01：序章二通关只开魔法废墟")
	# 解锁跟着局外存档
	var meta2 := MetaSave.read(c.items, META)
	t.check(meta2 != null and meta2.has_unlock(c.prologue.grants_unlock), "解锁存进了局外存档")
	# 兜底：一章都列不出来就全列
	var f2 := GameFlow.new(c.items, c.enemies, c.sets, MetaState.new())
	f2.chapters = [c.chapter1] as Array[ChapterDef]
	t.eq(f2.available_chapters().size(), 1, "只有一个要解锁的章节时照样列出来（不把游戏锁死）")
	Support.cleanup("prologue")
