## HIDDEN-02 停摆夹层：200 个种子的出现率与选址、里面不走钟、二选一、拨钟封顶、出口落点、坏档
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const SEEDS := 200


## 隐藏区重掷要和开局那次一样，所以这里不放后来才换上去的三种搜索点（SEARCH-01）
static func _chapter() -> ChapterDef:
	return preload("res://tests/run/p04_formal.gd").route_chapter(load("res://data/chapters/clockwork_hourglass.tres") as ChapterDef)


## 正式开局那条路：先开、再站上出生点；[param learned] = 以前进去过
static func _start(c: TestSupport.Content, seed_: int, learned := false, on := true) -> RunState:
	var r := RunState.start(_chapter(), seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], CS._character(c, &"marcus"))
	if r == null:
		return null
	r.library_enabled = on
	r.store_enabled = true
	r.loft_learned = learned
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func _copy(r: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)


static func run_seeds(t: TestCase) -> void:
	t.begin("HIDDEN-02 · 200 个种子：约四分之一有夹层，挂在普通搜索点上，大图一字不变")
	var c := CS._content()
	var hits := 0
	var made := 0
	var odd := []
	for i in SEEDS:
		var r := _start(c, i + 1)
		if r == null:
			continue
		made += 1
		var before := JSON.stringify(r.map.to_dict())
		var again := StillLoft.offer(r, false)
		if again != r.loft or JSON.stringify(r.map.to_dict()) != before:
			odd.append(i + 1)
		if not r.loft.is_empty():
			hits += 1
			var n := r.map.get_node(r.loft.node)
			var used: Array = [r.hourglass_station_node, r.clock_vent_node, r.travel.current_id] + r.locked_store.get("sites", [])
			if n.type != &"search" or n.id in used or n.content.get("guard", false) or r.loft.items.size() != 3:
				odd.append(i + 1)
			for id: String in r.loft.items:
				var d := r.items.get_def(StringName(id))
				if not d.has_tag(&"component") or d.rarity < 2 or not r.items.ids().has(StringName(id)):
					odd.append(i + 1)
		if i < 24:
			c.items.set_run_hidden([])     # 上一局还没收摊，它藏起来的器具别带进这一局
			var off := _start(c, i + 1, false, false)
			if JSON.stringify(off.map.to_dict()) != before or not off.loft.is_empty():
				odd.append(i + 1)
			off.dispose()
		r.dispose()
	t.eq(made, SEEDS, "都开得了局")
	t.check(hits >= 36 and hits <= 64, "出现 %d / %d" % [hits, SEEDS])
	t.eq(odd, [], "重掷一样、选址和零件合法、关着的局地图相同")
	var ruins := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], CS._character(c, &"marcus"))
	ruins.library_enabled = true
	ruins.pick_spawn(ruins.map.entry_ids[0])
	t.check(ruins.loft.is_empty(), "别的图没有")
	ruins.dispose()


## 有夹层的一局，人已经站在入口、点搜过了
static func _at_door(c: TestSupport.Content, learned := false) -> RunState:
	for i in range(1, 60):
		var r := _start(c, i, learned)
		if r != null and not r.loft.is_empty():
			var n := r.map.get_node(r.loft.node)
			n.state = MapNode.State.VISITED
			r.travel.current_id = n.id
			r.travel.history.append(n.id)
			return r
		if r != null:
			r.dispose()
	return null


static func run_inside(t: TestCase) -> void:
	t.begin("HIDDEN-02 · 里面：走动不扣倒计时，去了一边另一边锁上，读档也反悔不了；拨钟封顶、只有一次")
	var c := CS._content()
	var r := _at_door(c)
	var cd := CountdownModule.of(r)
	t.check(not StillLoft.can_enter(r), "没认出来进不去")
	t.check(StillLoft.notice(r) and not StillLoft.notice(r), "搜完认出来，只说一次")
	r.travel.clock.spend(4)
	var left := cd.left()
	var total := r.travel.clock.total
	t.check(StillLoft.enter(r) and not r.step_to(r.travel.available_moves()[0]), "进去之后大图走不了")
	t.check(not StillLoft.walk(r, StillLoft.CLOCK), "不能跳格")
	t.check(StillLoft.walk(r, StillLoft.FORK) and StillLoft.walk(r, StillLoft.CLOCK), "走到停住的钟")
	t.eq([r.travel.clock.total, cd.left()], [total, left], "走动不扣")
	var back := _copy(r)
	for s: RunState in [r, back]:
		t.check(StillLoft.walk(s, StillLoft.FORK) and not StillLoft.can_walk(s, StillLoft.CABINET), "发条柜锁上了（读档后同样）")
		t.check(StillLoft.walk(s, StillLoft.CLOCK), "退回来再过去还是这一边")
	t.eq(StillLoft.wind_gain(r), cd.limit() - left, "只走了几步：最多补满")
	t.check(StillLoft.wind(r) and cd.left() == cd.limit(), "拨回去，不超过开局的数")
	t.check(not StillLoft.wind(r) and not StillLoft.wind(_copy(r)), "只有一次，读档也一样")
	r.travel.clock.spend(3)
	t.eq(cd.left(), cd.limit() - 3, "之后照常走")
	t.eq(CountdownModule.of(_copy(r)).left(), cd.left(), "读档不丢")
	back.travel.clock.spend(10)
	var was := CountdownModule.of(back).left()
	t.check(StillLoft.wind(back) and CountdownModule.of(back).left() == was + 6, "用得多：正好 +6")
	back.dispose()
	r.dispose()


static func run_cabinet(t: TestCase) -> void:
	t.begin("HIDDEN-02 · 发条柜：挑一件扣一步倒计时，走战利品屏；只能挑一件；时间用完就什么都没有")
	var c := CS._content()
	var r := _at_door(c, true)
	var cd := CountdownModule.of(r)
	t.check(r.loft.found and StillLoft.enter(r), "以前进去过：不用认就能进")
	StillLoft.walk(r, StillLoft.FORK)
	StillLoft.walk(r, StillLoft.CABINET)
	var left := cd.left()
	var want: String = r.loft.items[1]
	t.check(not StillLoft.take(r, 3) and StillLoft.take(r, 1), "挑第二件")
	t.eq(cd.left(), left - 1, "搜索照扣一步")
	t.check(r.pending_loot != null and r.pending_loot.item_count() == 1 and String(r.pending_loot.items()[0].def.id) == want, "战利品里就是它")
	t.check(not StillLoft.walk(r, StillLoft.EXIT), "战利品没收完不走")
	r.pending_loot = null
	t.check(not StillLoft.take(r, 0) and not StillLoft.can_walk(_copy(r), StillLoft.CLOCK), "只有一件，钟那边锁着")
	r.dispose()
	var late := _at_door(c, true)
	var lc := CountdownModule.of(late)
	StillLoft.enter(late)
	StillLoft.walk(late, StillLoft.FORK)
	StillLoft.walk(late, StillLoft.CABINET)
	late.travel.clock.spend(lc.left() - 1)
	t.check(StillLoft.take(late, 0) and late.is_over() and late.pending_loot == null, "最后一步拿去搜：时间用完")
	late.dispose()


static func run_exit(t: TestCase) -> void:
	t.begin("HIDDEN-02 · 出口：落在走过或隔壁的普通点、比入口离撤离点近；没有合适的就回入口；走完合上")
	var c := CS._content()
	var far := 0
	var home := 0
	for i in range(1, 80):
		var r := _start(c, i, true)
		if r.loft.is_empty():
			r.dispose()
			continue
		var from: int = r.loft.node
		var beside := MapNavigator.available_moves(r.map, from)
		r.map.get_node(from).state = MapNode.State.VISITED
		r.travel.current_id = from
		r.travel.history.append(from)
		StillLoft.enter(r)
		for slot in [StillLoft.FORK, StillLoft.CLOCK, StillLoft.EXIT]:
			StillLoft.walk(r, slot)
		var to := StillLoft.exit_node(r)
		var total := r.travel.clock.total
		if to >= 0:
			far += 1
			var n := r.map.get_node(to)
			t.check(to != from and (n.is_visited() or to in beside) and NodeEvents.effective_type(n) in [&"search", &"rest", &"shop", &"battle"], "种子 %d 落点 %d 合法" % [i, to])
		else:
			home += 1
		t.check(StillLoft.depart(r) and r.travel.current_id == (to if to >= 0 else from), "种子 %d 到位" % i)
		t.eq(r.travel.clock.total, total, "出来不扣")
		t.check(r.loft.done and not StillLoft.can_enter(r), "合上了")
		r.dispose()
	t.check(far > 0, "有通到别处的（%d），有回入口的（%d）" % [far, home])
	var stuck := _at_door(c, true)
	for id in stuck.map.node_ids():
		if stuck.map.get_node(id).type == &"extract":
			stuck.map.get_node(id).type = &"core"
	StillLoft.enter(stuck)
	for slot in [StillLoft.FORK, StillLoft.CLOCK, StillLoft.EXIT]:
		StillLoft.walk(stuck, slot)
	t.eq(StillLoft.exit_node(stuck), -1, "没有合适的点")
	t.check(StillLoft.depart(stuck) and stuck.travel.current_id == stuck.loft.node, "回到入口")
	stuck.dispose()


static func run_saves(t: TestCase) -> void:
	t.begin("HIDDEN-02 · 存档：写出再读回一样；坏档和旧档当没有夹层")
	var c := CS._content()
	var r := _at_door(c, true)
	StillLoft.enter(r)
	StillLoft.walk(r, StillLoft.FORK)
	t.eq(StillLoft.read(r, JSON.parse_string(JSON.stringify(r.loft))), r.loft, "来回一样")
	var ok := r.loft.duplicate(true)
	for row in [["node", 99999], ["at", 7], ["at", StillLoft.CLOCK], ["at", true], ["side", 1], ["wound", 6], ["wound", 1.5], ["items", ["brass_gear"]],
			["items", ["brass_gear", "brass_gear", "mainspring"]], ["taken", "brass_gear"], ["entered", false], ["done", true], ["found", 1]]:
		var bad: Dictionary = ok.duplicate(true)
		bad[row[0]] = row[1]
		t.check(StillLoft.read(r, bad).is_empty(), "拒绝 %s=%s" % row)
	var old := r.to_dict()
	old.erase("loft")
	var copy := RunState.from_dict(old, r.chapter, r.items, r.enemies, r.sets)
	t.check(copy.loft.is_empty(), "旧档不补")
	copy.dispose()
	r.dispose()
