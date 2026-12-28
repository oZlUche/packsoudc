## LATER-01 后来怎么样了：三则每个选项配撤离、战败、打赢首领各走一次；羊的左右、平手、三岔；盒子丢、卖、拆、自己开；
## 押的钱不会变成负数；读档不变、不重复给；换图跟着走；没抽到的局一个字不动
extends RefCounted

const PREFIX := "user://later_01"
const M4 := preload("res://tests/run/test_map04_events.gd")
const L := preload("res://core/run/later_events.gd")
const GOAT_EVENT := &"event_later_goat"
const BOX_EVENT := &"event_later_sealed_box"
const BET_EVENT := &"event_later_bet_on_you"
const ENDS := ["extract", "defeat", "boss"]


#region 工具
static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	f.hunter_defs = {}
	return f


static func _at(f: GameFlow, eid: StringName, coins: int = 200) -> RunState:
	NodeTrial.leave(f)
	NodeTrial.enter(f, {"id": String(eid), "items": "bag_leather,bag_leather,shortsword", "coins": coins})
	return f.run


## 收好地上的盒子
static func _pocket_box(run: RunState) -> ItemInstance:
	for i: ItemInstance in run.storage.items():
		if i.def.id == L.SEALED_BOX:
			run.storage.remove(i.uid)
			return i if run.board.try_add(i, true) else null
	return null


static func _ground(run: RunState) -> Array:
	return run.storage.items().map(func(i: ItemInstance) -> StringName: return i.def.id)


static func _end(run: RunState, how: String) -> RunResult:
	run.boss_cleared = how == "boss"
	run._set_phase(RunState.Phase.DEFEATED if how == "defeat" else RunState.Phase.EXTRACTED, &"extract")
	return RunResult.settle(run)


static func _got(r: RunResult) -> Array:
	return r.carried.filter(func(i: ItemInstance) -> bool: return r.destinations[i.uid].get("source", "") == "event").map(func(i: ItemInstance) -> StringName: return i.def.id)


static func _rarities(run: RunState, r: RunResult) -> Array:
	var out := _got(r).map(func(id: StringName) -> int: return run.items.get_def(id).rarity)
	out.sort()
	return out


static func _again(run: RunState) -> RunState:
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict(), "", false))
	return RunState.from_dict(d, run.chapter, run.items, run.enemies, run.sets)


## 小地图：1 → 2 岔成 xs.size() 条，3 起；都汇到 9，再接 10
static func _fork(run: RunState, xs: Array) -> void:
	var g := MapGraph.new()
	var spots := {1: Vector2(0, 0), 2: Vector2(0, 10), 9: Vector2(0, 30), 10: Vector2(0, 40)}
	for i in xs.size():
		spots[3 + i] = Vector2(xs[i], 20)
	for id: int in spots:
		var n := MapNode.new()
		n.id = id
		n.type = &"search"
		n.state = MapNode.State.VISITED
		g.add_node(n)
	g.connect_nodes(1, 2)
	g.connect_nodes(9, 10)
	for i in xs.size():
		g.connect_nodes(2, 3 + i)
		g.connect_nodes(3 + i, 9)
	run.map = g
	run.travel.graph = g
	run.travel.current_id = 2
	run.travel.history = [1, 2] as Array[int]
	run.map_spots = func() -> Dictionary: return spots


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
#endregion


static func run_content(t: TestCase) -> void:
	t.begin("LATER-01 · 中英文齐，没有剩下的占位符；盒子二乘二重五；糖吃得了")
	var f := _flow()
	for eid in L.EVENTS:
		var run := _at(f, eid)
		var def := run.events.pending_event()
		t.eq([def.id, def.titles.has("en"), def.texts.has("en"), def.options.size()], [eid, true, true, 5 if eid == BET_EVENT else 2], "%s" % eid)
		for i in def.options.size():
			for lang in ["", "en"]:
				var text := M4._label(run, i, lang)
				t.check(text != "" and not text.contains("{"), "选项：%s" % text)
	var box := f.items.get_def(L.SEALED_BOX)
	t.eq([box.shape.size_rotated(0), ItemWeight.of(box), ShopSession.new(MapNode.new(), null, f.items, Wallet.new(0), 0.5).refuse_reason(ItemInstance.create(box))], [Vector2i(2, 2), 5, ""], "二乘二，重 5，能卖")
	t.check(FoodModule.is_edible(f.items.get_def(L.CANDY)), "糖能吃")
	_done(f)


static func run_goat(t: TestCase) -> void:
	t.begin("LATER-01 · 羊：近、远、平手各配三种结局；不答应给 20 金，后来什么也没有")
	var f := _flow()
	for side: int in [2, -1, 0]:
		for how: String in ENDS:
			var run := _at(f, GOAT_EVENT)
			t.check(f.choose_event(0), "答应")
			t.eq(run.later, {"kind": "goat", "side": 0}, "记下了")
			run.later["side"] = side
			var coins := run.wallet.balance
			var r := _end(run, how)
			t.check(r.later != "", "有一行：%s" % r.later)
			if how == "defeat":
				t.eq([_got(r), r.balance, r.camp_coins], [[], 0, 0], "战败：羊自己回家了")
			elif side > 0:
				t.eq([_rarities(run, r), r.balance], [[3], coins], "一件史诗")
			elif side < 0:
				t.eq([_got(r), r.balance], [[L.ROPE, L.ROPE], coins], "两卷绳子")
			else:
				t.eq([_got(r), r.balance], [[], coins + 60], "平手 60 金")
	for how: String in ENDS:
		var run := _at(f, GOAT_EVENT, 0)
		t.check(f.choose_event(1), "不答应")
		t.eq([run.wallet.balance, run.later], [20, {}], "20 金")
		var r := _end(run, how)
		t.eq([r.later, _got(r)], ["", []], "后来没有")
	_done(f)


static func run_forks(t: TestCase) -> void:
	t.begin("LATER-01 · 岔口：左近右远，三岔中间不算，回头和只有一条路不算；预告和真走一样；上下排着不算")
	var f := _flow()
	# [几条路的左右, 走第几条, 该动几步]
	for c in [[[-5, 5], 0, 1], [[-5, 5], 1, -1], [[-5, 0, 5], 0, 1], [[-5, 0, 5], 1, 0], [[-5, 0, 5], 2, -1], [[0, 0], 0, 0], [[3], 0, 0]]:
		var run := _at(f, GOAT_EVENT)
		f.choose_event(0)
		_fork(run, c[0])
		var to: int = 3 + int(c[1])
		var p := ActionPreview.of(run, [to] as Array[int])
		t.eq(int(p[ActionPreview.GOAT]), c[2], "预告 %s" % [c])
		t.eq(ActionPreview.lines(p).contains("羊"), c[2] != 0, "预告写不写羊")
		t.check(run.step_to(to), "走过去")
		t.eq(run.later, {"kind": "goat", "side": c[2]}, "走完 %s" % [c])
		run.step_to(2)
		t.eq(run.later["side"], c[2], "退回来不算")
	var last := _at(f, GOAT_EVENT)
	f.choose_event(0)
	_fork(last, [-5, 5])
	last.map_spots = Callable()
	t.eq(L.lean(last, 2, 3, 1), 0, "没画地图不算")
	last.later["turn"] = 1
	last.travel.arrival_cancelled.emit(MoveIntent.step(2, 3, 1), true)
	t.eq(last.later, {"kind": "goat", "side": 0}, "没进成那个点不算")
	_done(f)


## 真地图：每个能走的岔口，最左最右照画的位置来
static func run_real_maps(t: TestCase) -> void:
	t.begin("LATER-01 · 各张主图真走：最左 +1、最右 −1、其余 0")
	var f := _flow()
	for id in EventChain.CHAPTERS:
		NodeTrial.leave(f)
		f.meta.grant_unlock(StringName("main:%s" % id))
		var kit := LoadoutDef.new()
		kit.id = &"later"
		kit.items = [&"bag_leather"] as Array[StringName]
		var run := f.begin(f.chapter_of(id), kit, 7)
		if run.phase == RunState.Phase.PICK_SPAWN:
			run.pick_spawn(run.map.entry_ids[0])
		var layout := MapLayout.for_graph(run.map)
		var spots := layout.positions(run.map, Rect2(Vector2.ZERO, layout.canvas_size(run.map)))
		run.map_spots = func() -> Dictionary: return spots
		var forks := 0
		for at in run.map.node_ids():
			var to := MapNavigator.available_moves(run.map, at).filter(func(n: int) -> bool: return MapNavigator.resolve_step(run.map, at, n).kind == MoveIntent.STEP)
			if to.size() < 2:
				continue
			to.sort_custom(func(a: int, b: int) -> bool: return spots[a].x < spots[b].x)
			if spots[to[-1]].x - spots[to[0]].x < 1.0:
				continue
			forks += 1
			if [L.lean(run, at, to[0], -1), L.lean(run, at, to[-1], -1)] != [1, -1]:
				t.check(false, "%s 点 %d 左右不对" % [id, at])
		t.check(forks > 3, "%s 有 %d 个岔口" % [id, forks])
	_done(f)


static func run_box(t: TestCase) -> void:
	t.begin("LATER-01 · 盒子带到门口：4、5、7、8 场各是什么；战败没了；首领战赢了照给；盒子自己不回营地，也不计价")
	var f := _flow()
	for c in [[0, [3]], [4, [3]], [5, [2, 3]], [7, [2, 3]], [8, [3, 3]]]:
		for how: String in ENDS:
			var run := _at(f, BOX_EVENT)
			t.check(f.choose_event(0), "收下")
			t.check(_pocket_box(run) != null, "盒子在地上，装得进")
			for i in int(c[0]):
				run.events.battle_finished.emit(run.current_node(), BattleResult.new(), i % 2 == 0)
			t.eq(run.later, {"kind": "box", "fights": c[0]}, "数着场次，输赢都算")
			var r := _end(run, how)
			t.eq(_rarities(run, r), [] if how == "defeat" else c[1], "%d 场 %s：%s" % [c[0], how, r.later])
			t.check(not (r.carried + r.lost_items).any(func(i: ItemInstance) -> bool: return i.def.id == L.SEALED_BOX) or how == "defeat", "盒子不跟着回来")
			var worth := 0
			for i in r.carried:
				worth += ItemValue.of_in(i, run.board)
			t.eq(r.value, worth, "价值里没有盒子")
	for how: String in ENDS:
		var run := _at(f, BOX_EVENT)
		t.check(f.choose_event(1), "现在就开")
		var got := _ground(run)
		t.eq([got.size(), run.later], [1, {}], "一件")
		var def := run.items.get_def(got[0])
		t.check(def.rarity == 2 and L.GEAR.any(func(g: StringName) -> bool: return def.has_tag(g)), "稀有装备：%s" % def.id)
		t.eq(_end(run, how).later, "", "后来没有")
	_done(f)


static func run_box_opened(t: TestCase) -> void:
	t.begin("LATER-01 · 半路：自己打开、丢下走开、卖了、拆了都算打开，得一张纸条一颗糖，后来没有；没走开之前放下再捡起来不算；忘在门口地上也没了")
	var f := _flow()
	for way in ["open", "drop", "sold"]:
		var run := _at(f, BOX_EVENT)
		f.choose_event(0)
		var box := _pocket_box(run)
		var told := [0]
		run.item_changed.connect(func() -> void: told[0] += 1)
		if way == "open":
			t.check(L.open_box(run, box), "打开")
		else:
			run.board.remove(box.uid)     # 卖了、拆了：哪儿都没有了
			if way == "drop":
				run.storage.admit(box)
				t.eq(run.later["kind"], "box", "放在脚下还没算")
			t.check(f.step_to(NodeTrial.EXIT), "走开")
		t.eq([run.later, _ground(run).has(L.CANDY), run.change_news.size(), told[0]], [{}, true, 1, 1], "%s：糖在脚下，弹一张" % way)
		t.check(String(run.change_news[0]["said"]).contains("我就知道"), "纸条")
		if way == "drop":
			run.step_to(NodeTrial.TARGET)
			t.check(not _ground(run).has(L.SEALED_BOX), "回去盒子也不在了")
		var r := _end(run, "extract")
		t.eq([r.later, _got(r)], ["", []], "后来没有")
	var last := _at(f, BOX_EVENT)
	f.choose_event(0)
	var final := _end(last, "extract")
	t.eq([_got(final), final.later], [[], UiText.t("later.end_box_gone")], "没捡起来就撤离")
	_done(f)


static func run_bets(t: TestCase) -> void:
	t.begin("LATER-01 · 押钱：三档押自己、押出不去、不押，各配三种结局；付不起置灰，钱不会变成负数")
	var f := _flow()
	for i in 3:
		var stake: int = [30, 60, 100][i]
		for how: String in ENDS:
			var run := _at(f, BET_EVENT, 100)
			t.check(f.choose_event(i), "押 %d" % stake)
			t.eq([run.wallet.balance, run.later], [100 - stake, {"kind": "bet", "stake": stake}], "付了")
			var r := _end(run, how)
			t.eq([r.balance, r.camp_coins], [{"extract": 100 + stake, "boss": 100 + stake * 2, "defeat": 0}[how], 0], "%s：%s" % [how, r.later])
	for how: String in ENDS:
		var run := _at(f, BET_EVENT, 100)
		t.check(f.choose_event(3), "押出不去")
		var before := f.meta.funds
		var r := _end(run, how)
		t.eq([r.balance, r.camp_coins], [0 if how == "defeat" else 70, 60 if how == "defeat" else 0], "%s：%s" % [how, r.later])
		r.run_id = "later_%s" % how
		f.meta.absorb(r)
		t.eq(f.meta.funds - before, 60 if how == "defeat" else 70, "进了营地")
		f.meta.absorb(r)
		t.eq(f.meta.funds - before, 60 if how == "defeat" else 70, "同一局不再给")
		run = _at(f, BET_EVENT, 100)
		run.vitality.spend(1, &"test")
		var vit := run.vitality.current
		t.check(f.choose_event(4), "你们很闲")
		t.eq([run.vitality.current - vit, run.later, _end(run, how).later], [1, {}, ""], "体力 +1，后来没有")
	var opt := f.event_defs[BET_EVENT].options[0] as EventOption
	var deal := EventDeal.read(TextTemplate.plain(opt.label_for(), TextTemplate.option_context({}, opt)), true)
	t.eq([deal.pay.size(), deal.gain.size(), deal.note], [1, 2, ""], "赔几倍写在行尾，不另占一行，正文才放得下（70）")
	t.check(deal.gain[0].text.ends_with("×%d" % L.BET_MULT) and deal.gain[1].text.ends_with("×%d" % L.BOSS_MULT), "倍数照规则写")
	for coins in [0, 29, 59]:
		var run := _at(f, BET_EVENT, coins)
		for i in 4:
			var can: bool = coins >= [30, 60, 100, 30][i]
			if not can:
				t.check(not f.choose_event(i), "只有 %d 金，第 %d 项选不了" % [coins, i])
				t.eq([run.wallet.balance, run.later], [coins, {}], "一分没动")
	_done(f)


static func run_boss(t: TestCase) -> void:
	t.begin("LATER-01 · 三倍：打赢过首领才算；谈判过关不算；第一张图打赢了，接着走第二张也算")
	var f := _flow()
	var run := _at(f, BET_EVENT)
	run.boss_cleared = true
	t.check(L.beat_boss(run), "打赢了")
	run.core_negotiated = true
	t.check(not L.beat_boss(run), "谈判过关")
	run.boss_cleared = false
	run.link = {"leg": 2, "first": {}}
	t.check(L.beat_boss(run), "第一张图打赢的")
	t.check(LinkedTrip.TRIP.has("later"), "换图跟着走")
	run.link = {}
	_done(f)


static func run_saves(t: TestCase) -> void:
	t.begin("LATER-01 · 存读一遍一样；坏档当没答应；结算两次是同样几件；没答应的局存档里没有这个键")
	var f := _flow()
	var run := _at(f, GOAT_EVENT)
	t.check(not run.to_dict().has("later"), "没答应不写键")
	for later: Dictionary in [{"kind": "goat", "side": 2, "turn": -1}, {"kind": "goat", "side": -3}, {"kind": "box", "fights": 6}, {"kind": "bet", "stake": 60}, {"kind": "against", "stake": 30, "prize": 60}]:
		run.later = later
		var back := _again(run)
		t.eq(back.later, later, "读回来 %s" % later["kind"])
		t.eq(L.row(back), L.row(run), "石板上那一行")
		for how: String in ENDS:
			t.eq([_got(_end(_again(run), how)), _end(_again(run), how).later], [_got(_end(_again(run), how)), _end(_again(run), how).later], "同样的结果")
	for raw: Variant in [null, 3, {}, {"kind": "什么"}, []]:
		t.eq(L.from_save(raw), {}, "坏档")
	_done(f)


static func run_place(t: TestCase) -> void:
	t.begin("LATER-01 · 一局至多一则，只顶普通事件；没抽到的局一个字不动；三则都会来；教学图不来")
	var f := _flow()
	var seen := {}
	var hits := 0
	for id in EventChain.CHAPTERS:
		var on := f.chapter_of(id)
		t.check(on.later_share > 0.0, "%s 会来" % id)
		var off := on.duplicate() as ChapterDef
		off.later_share = 0.0
		for s in 6:
			var a := RunState.start(on, 100 + s, f.items, f.enemies, f.sets)
			var b := RunState.start(off, 100 + s, f.items, f.enemies, f.sets)
			var at := L.place(a)
			t.eq(L.place(b), -1, "关着不来")
			var changed: Array[int] = []
			for n in a.map.node_ids():
				if JSON.stringify(a.map.get_node(n).to_dict()) != JSON.stringify(b.map.get_node(n).to_dict()):
					changed.append(n)
			t.eq(changed, ([at] if at >= 0 else []) as Array[int], "%s 种子 %d 只有那一个点" % [id, s])
			if at >= 0:
				hits += 1
				seen[String(a.map.get_node(at).content["event"])] = true
	t.eq(seen.size(), 3, "三则都来过，42 局来了 %d 次" % hits)
	for ch in f.chapters:
		if Feats.is_tutorial(ch) or SideAreas.is_side(ch):
			t.eq(ch.later_share, 0.0, "%s 不来" % ch.id)
	_done(f)


static func run_words(t: TestCase) -> void:
	t.begin("LATER-01 · 石板上的一行、盒子的悬浮窗、背包里的【打开】")
	var f := _flow()
	var run := _at(f, BOX_EVENT)
	t.eq(L.row(run), {}, "没答应不写")
	f.choose_event(0)
	var box := _pocket_box(run)
	t.eq([L.row(run)["name"], L.row(run)["side"]], ["别打开盒子", "打过 0 场"], "盒子")
	t.eq(L.tip_lines(box), [UiText.t("later.box_tip")] as Array[String], "悬浮窗写了规则")
	t.check(L.can_open(run, box), "能打开")
	run.later = {"kind": "goat", "side": -2}
	t.eq(L.row(run)["side"], "离家远了 2 步", "羊")
	run.later = {"kind": "against", "stake": 30, "prize": 60}
	t.eq([L.row(run)["name"], L.row(run)["side"]], ["押自己出不去", "押了 30 金"], "押")
	_done(f)
