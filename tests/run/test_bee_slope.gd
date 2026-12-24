extends RefCounted
## AREA-04 蜂坡：七箱全开、中途跑、烟用完；火气加减和表一致；带走的只有装了包的；读档不重抽；一百箱都有火气 5 以内的解。

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Sim := preload("res://tools/sim/bee_sim.gd")
const SLOT := "bee_slope"
const HERE := &"bee_slope"
const RIDGE := &"thunder_ridge"


static func _flow(c: TestSupport.Content) -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	f.meta.grant_unlock(&"main:thunder_ridge")
	f.meta.core_clears.append(RIDGE)
	return f


static func _begin(f: GameFlow, s: int = 7) -> BeeModule:
	var r := f.begin(f.chapter_of(HERE), null, s)
	f.resume()
	if f.screen == GameFlow.Screen.EVENT:
		f.choose_event(0)
		f.resume()
	r.board.try_add(ItemInstance.create(f.items.get_def(&"bag_leather")))
	return BeeModule.of(r)


static func _walk(f: GameFlow, to: int) -> void:
	var metric := MapMetric.new(f.run.map)
	while f.run.travel.current_id != to:
		if f.screen == GameFlow.Screen.BEES:
			f.bee_close()
		var next := -1
		for id: int in f.run.map.neighbors(f.run.travel.current_id):
			if next < 0 or metric.steps(id, to) < metric.steps(next, to):
				next = id
		if not f.step_to(next):
			return


## 拿起头一块放得到盖上的
static func _lift(m: BeeModule) -> bool:
	var h := m.hive()
	for comb: ItemInstance in h.combs.items():
		if InventoryService.transfer_auto(h.combs, comb.uid, h.lid):
			m.settle()
			return true
	return false


static func _back(m: BeeModule) -> bool:
	var h := m.hive()
	for comb: ItemInstance in h.lid.items():
		if InventoryService.transfer_auto(h.lid, comb.uid, h.combs):
			m.settle()
			return true
	return false


## 把火气拨到这么多
static func _heat(m: BeeModule, to: int) -> void:
	m.fire = to
	m._mark()


## 把最值钱那件上面的蜂脾挪开，拿走
static func _prize(m: BeeModule) -> StringName:
	var h := m.hive()
	var inst := h.items.get_item(h.best)
	for comb: ItemInstance in h.over_of(inst):
		if InventoryService.transfer_auto(h.combs, comb.uid, h.lid):
			m.settle()
	if m.hive() != null and h.bare(inst.uid) and InventoryService.transfer_auto(h.items, inst.uid, m._run.board):
		m.settle()
		return inst.def.id
	return &""


static func run_draw(t: TestCase) -> void:
	t.begin("AREA-04 每箱怎么摆：20 个种子都是七箱、5 到 7 块蜂脾、每件都压着；最值钱那件上面几块对，一次摆得上箱盖；第七箱有一件传说")
	var c := Base._content()
	var f := _flow(c)
	var rule := f.chapter_of(HERE).bee_rule
	var bad := []
	for s in 20:
		f.meta.side_waits.clear()
		var m := _begin(f, s + 1)
		for i in m.hives.size():
			var h := m.hives[i]
			var top := h.over_of(h.items.get_item(h.best))
			if h.combs.item_count() < rule.combs.x or h.combs.item_count() > rule.combs.y or h.lid.item_count() > 0:
				bad.append([s, i, "蜂脾", h.combs.item_count()])
			if h.items.items().any(func(x: ItemInstance) -> bool: return h.bare(x.uid)):
				bad.append([s, i, "没压着"])
			if top.size() > rule.over_best[i].y or not BeeHive.fits_lid(top, rule.lid):
				bad.append([s, i, "上面", top.size()])
		if m.hives.size() != 7 or not m.hives[6].items.items().any(func(x: ItemInstance) -> bool: return x.def.rarity == 4):
			bad.append([s, "第七箱"])
		f.run.dispose()
	t.eq(bad, [], "都对")
	S.cleanup(SLOT)


static func run_solve(t: TestCase) -> void:
	t.begin("AREA-04 求解：一百箱里最值钱的那件，火气 5 以内都拿得到")
	var c := Base._content()
	var f := _flow(c)
	var over := []
	var seen := 0
	for s in 15:
		f.meta.side_waits.clear()
		var m := _begin(f, s + 1)
		for i in m.hives.size():
			if seen >= 100:
				break
			seen += 1
			var need := Sim.peak(m.hives[i], m.rule.last_lift if i + 1 == m.hives.size() else m.rule.lift)
			if need > 5:
				over.append([s + 1, i + 1, need])
		f.run.dispose()
	t.eq([seen, over], [100, []], "都不超过 5")
	S.cleanup(SLOT)


static func run_fire(t: TestCase) -> void:
	t.begin("AREA-04 火气：拿一块加一，放回去退一，换个地方摆不加不退；第七箱加二、放回退一；戴手套每箱头一块不加；离开按箱里剩几块退")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	t.eq([m.fire, m.smoke, f.screen], [0, 2, GameFlow.Screen.MAP], "坡下：火气 0，烟两次")
	_walk(f, 1)
	t.check(_lift(m), "拿一块")
	t.eq(m.fire, 1, "加一")
	t.check(_back(m), "放回去")
	t.eq(m.fire, 0, "退一")
	_lift(m)
	_lift(m)
	t.eq(m.fire, 2, "两块")
	var left := m.hive().combs.item_count()
	t.eq(m.calm_on_leave(), mini(2, left), "走开退几点写得对")
	_heat(m, 9)
	var h := m.hive()
	t.check(f.bee_shut() and h.closed, "盖上")
	t.eq([m.fire, f.screen], [9 - left, GameFlow.Screen.MAP], "箱里几块就退几点")
	f.reopen_node()
	t.eq(f.screen, GameFlow.Screen.MAP, "盖上的不再打开")
	_walk(f, 7)
	_heat(m, 0)
	t.eq(m.lift_cost(), 2, "第七箱加二")
	_lift(m)
	t.eq(m.fire, 2, "加了二")
	_back(m)
	t.eq(m.fire, 1, "放回只退一")
	_walk(f, 2)
	_heat(m, 0)
	f.run.board.try_add(ItemInstance.create(f.items.get_def(m.rule.gentle[0])))
	t.check(m.gentle(), "戴着手套")
	_lift(m)
	t.eq(m.fire, 0, "头一块不加")
	_back(m)
	t.eq(m.fire, 0, "没加过的放回去也不退")
	_lift(m)
	t.eq(m.fire, 1, "第二回照加")
	S.cleanup(SLOT)


static func run_peek(t: TestCase) -> void:
	t.begin("AREA-04 只看不动：打开又走开，箱子不算开过，火气不退；动过的一走开就算开完")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	_walk(f, 1)
	_heat(m, 3)
	f.bee_close()
	f.reopen_node()
	t.eq(f.screen, GameFlow.Screen.BEES, "收起再打开")
	_walk(f, 2)
	t.eq([m.fire, m.hives[0].closed], [3, false], "没动过")
	_lift(m)
	var left := m.hive().combs.item_count()
	_walk(f, 3)
	t.eq([m.fire, m.hives[1].closed], [maxi(0, 4 - left), true], "动过的盖上了")
	S.cleanup(SLOT)


static func run_sting(t: TestCase) -> void:
	t.begin("AREA-04 挨蜇：0 到 3 不蜇，4 到 6 约两成，7 起回回蜇；到 10 全飞出来，装了包的都在；剩一点体力不蜇死，直接跑")
	var c := Base._content()
	var f := _flow(c)
	var hits := {}
	for at: int in [3, 5, 7]:
		var hit := 0
		for s in 40:
			f.meta.side_waits.clear()
			var mod := _begin(f, s + 1)
			_walk(f, 1)
			_heat(mod, at)
			var full := mod._run.vitality.current
			_lift(mod)
			hit += full - mod._run.vitality.current
			f.run.dispose()
		hits[at] = hit
	t.eq([hits[3], hits[7]], [0, 40], "3 不蜇，7 回回蜇")
	t.check(int(hits[5]) >= 2 and int(hits[5]) <= 16, "5：40 回里蜇了 %d 回" % hits[5])
	f.meta.side_waits.clear()
	var m := _begin(f)
	_walk(f, 1)
	var got := _prize(m)
	t.check(got != &"" and m.taken == ([got] as Array[StringName]), "拿到一件")
	_back(m)
	_heat(m, 9)
	_lift(m)
	f.resume()
	t.eq([m.stage, m.hive(), f.screen], [BeeModule.Stage.FLED, null, GameFlow.Screen.BEES], "全飞出来")
	t.check(not m.puff() and not f.bee_shut(), "烟、盖箱都没用了")
	t.check(f.bee_go(), "回营地")
	t.eq([f.result.outcome, f.result.carried.any(func(i: ItemInstance) -> bool: return i.def.id == got)], [&"extracted", true], "算撤离，那件带回来了")
	f.resume()
	f.meta.side_waits.clear()
	m = _begin(f, 9)
	_walk(f, 1)
	m._run.vitality.current = 1
	_heat(m, 7)
	_lift(m)
	t.eq([m.stage, m._run.vitality.current, m._run.is_over()], [BeeModule.Stage.FLED, 1, false], "剩一点：跑，不倒下")
	S.cleanup(SLOT)


static func run_smoke(t: TestCase) -> void:
	t.begin("AREA-04 烟：一次压四点，火气 0 时不浪费；两次用完就没了")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	_walk(f, 1)
	t.check(not m.puff(), "火气 0 不冒")
	_heat(m, 6)
	t.check(m.puff(), "一次")
	t.eq([m.fire, m.smoke], [2, 1], "压四点")
	t.check(m.puff(), "两次")
	t.eq([m.fire, m.smoke], [0, 0], "不会成负的")
	_heat(m, 6)
	t.check(not m.puff(), "用完了")
	S.cleanup(SLOT)


static func run_all_seven(t: TestCase) -> void:
	t.begin("AREA-04 七箱全开又没惹火：门口多一罐蜂蜜，捡了才带走；下次烟多一次，再下次没道谢就退回两次")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	for n in range(1, 8):
		_walk(f, n)
		t.check(_lift(m), "第 %d 箱动过" % n)
		_back(m)
		_heat(m, 0)
	_walk(f, 0)
	var jars := func() -> int: return m._run.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == m.rule.thanks).size()
	t.eq([m.thanked, jars.call()], [true, 1], "道谢，地上一罐")
	t.check(f.bee_go() and f.result.outcome == &"extracted", "回营地")
	t.eq(f.meta.flag(BeeModule.THANKED), 1, "记下了")
	f.resume()
	f.meta.side_waits.clear()
	m = _begin(f, 8)
	t.eq(m.smoke, 3, "下次三次")
	f.reopen_node()
	f.bee_go()
	f.resume()
	m = _begin(f, 9)
	t.eq(m.smoke, 3, "一步没走就回的不算")
	_walk(f, 1)
	_walk(f, 0)
	f.bee_go()
	f.resume()
	f.meta.side_waits.clear()
	m = _begin(f, 10)
	t.eq(m.smoke, 2, "没道谢又是两次")
	S.cleanup(SLOT)


static func run_pick(t: TestCase) -> void:
	t.begin("AREA-04 只带装了包的：底下没拿的、放在盖上的都不算；蜂脾哪儿也带不走；半路不能回营")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	_walk(f, 1)
	var got := _prize(m)
	var rest := m.hives[0].items.item_count()
	t.check(not f.bee_go(), "得走回坡下")
	_walk(f, 0)
	t.check(f.bee_go(), "回营地")
	t.eq(m.taken, [got] as Array[StringName], "记的只有这件")
	t.check(rest > 0 and f.result.carried.all(func(i: ItemInstance) -> bool: return not BeeHive.is_comb(i.def)), "没有蜂脾")
	t.eq(f.result.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == got).size(), 1, "带回一件")
	S.cleanup(SLOT)


static func run_save(t: TestCase) -> void:
	t.begin("AREA-04 读档：箱里、盖上、火气、烟、名字都不变，接着玩一样算；主图没有这一套")
	var c := Base._content()
	var f := _flow(c)
	var m := _begin(f)
	_walk(f, 6)
	_lift(m)
	_lift(m)
	_heat(m, 5)
	m.puff()
	var s := RunSave.from_text(RunSave.to_text(m._run), c.items, c.enemies, c.sets)
	var again := BeeModule.of(s)
	t.eq(JSON.stringify(again.to_dict()), JSON.stringify(m.to_dict()), "一字不差")
	t.eq([again.fire, again.smoke, again.hive().lid.item_count(), again.signed], [1, 1, 2, m.signed], "火气、烟、盖上两块、名字")
	_back(m)
	_back(again)
	t.eq([again.fire, again.hive().combs.item_count()], [m.fire, m.hive().combs.item_count()], "放回去一样退")
	s.dispose()
	f.run.dispose()
	var r := f.begin(f.chapter_of(&"free_mode"), null, 3)
	t.check(BeeModule.of(r) == null, "废墟没有")
	S.cleanup(SLOT)


static func run_reopen(t: TestCase) -> void:
	t.begin("AREA-04 打赢雷鸣山径才开；去过一回要隔几趟；不算主线")
	var c := Base._content()
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	var has := func() -> bool: return f.available_chapters().any(func(ch: ChapterDef) -> bool: return ch.id == HERE)
	t.check(not has.call(), "没打赢没有")
	f = _flow(c)
	t.check(f.start_refusal(f.chapter_of(HERE), [], null) == "", "打赢了能去")
	_begin(f)
	_walk(f, 1)
	_walk(f, 0)
	t.check(f.bee_go(), "看一眼就回")
	f.resume()
	t.check(f.start_refusal(f.chapter_of(HERE), [], null) != "", "刚去过，得等")
	t.check(not f.meta.core_clears.has(HERE), "不算主线")
	S.cleanup(SLOT)
