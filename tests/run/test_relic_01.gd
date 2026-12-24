## RELIC-01 拼起来的旧物（docs/plans/2026-12-24-broken-relics.md）：四件各只有一种拼法；一趟最多一块、四趟内必出、有了的不再出、
## 战败丢了能再出；碎块回营进陈列室；拼到一半存读不变；四样便利各一次；什么都没拼时老样子
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const N2 := preload("res://tests/run/test_note_02.gd")
const Comm := preload("res://tests/run/test_comm_01.gd")
const RUINS := &"free_mode"


static func _id(relic: StringName, i: int) -> String:
	return String(Relics.piece_id(relic, i))


static func _give_all(meta: MetaState, relic: StringName) -> void:
	for i in 4:
		Relics._note(meta, "have", _id(relic, i))


static func _done(meta: MetaState, relic: StringName) -> void:
	_give_all(meta, relic)
	for i in 4:
		Relics.put(meta, relic, i, ItemShape.min_of(Relics.home_cells(relic, i)), 0)


## 一种摆法画成一串字：每格是哪块、往哪连；转四次取最小的，转过来的就算同一种
static func _face(laid: Array) -> String:
	var faces: Array[String] = []
	for r in 4:
		var rows: Array[String] = []
		for i in laid.size():
			for c: Vector2i in laid[i]:
				var at := c
				for k in r:
					at = Vector2i(3 - at.y, at.x)
				var to := (laid[i][c] as Array).map(func(d: int) -> int: return (d + r) % 4)
				to.sort()
				rows.append("%d%d:%d%s" % [at.y, at.x, i, to])
		rows.sort()
		faces.append("|".join(rows))
	faces.sort()
	return faces[0]


static func _solve(relic: StringName, i: int, all: Dictionary, laid: Array, out: Dictionary) -> void:
	if i == 4:
		out[_face(laid)] = true
		return
	for rot in 4:
		for y in 4:
			for x in 4:
				var one := Relics.laid(relic, i, Vector2i(x, y), rot)
				if not one.keys().all(func(c: Vector2i) -> bool: return Rect2i(0, 0, 4, 4).has_point(c) and not all.has(c)):
					continue
				var next := all.duplicate()
				next.merge(one)
				if Relics.joined(next):
					_solve(relic, i + 1, next, laid + [one], out)


static func run_one_way(t: TestCase) -> void:
	t.begin("四件各只有一种拼法（整张桌子转过来算同一种）；16 块形状和道具表一致；每块的图都在")
	var c := TestSupport.load_content("free_mode")
	var charted := GameFlow.load_chapters().map(func(ch: ChapterDef) -> StringName: return ch.id)
	for relic: StringName in Relics.ROWS:
		var out := {}
		_solve(relic, 0, {}, [], out)
		t.eq(out.size(), 1, "%s 一种" % relic)
		for i in 4:
			var def := c.items.get_def(Relics.piece_id(relic, i))
			t.not_null(def, "%s_%d 在道具表里" % [relic, i + 1])
			if def == null:
				continue
			t.eq(Relics._sorted(def.shape.cells_rotated(0)), Relics._sorted(Relics.shape_of(relic, i).cells_rotated(0)), "形状一致")
			t.check(def.is_unique() and not c.items.ids(true).has(def.id), "不进随机来源，也不混在道具图鉴里")
			t.eq(def.description, "", "说明留空")
			t.check(charted.has(Relics.map_of(relic, i)), "%s 有这张图" % Relics.map_of(relic, i))
		t.eq((Relics.ROWS[relic]["maps"] as Array).filter(func(m: StringName) -> bool: return (Relics.ROWS[relic]["maps"] as Array).count(m) > 1).size(), 0, "四块在四张不同的图")


static func run_table(t: TestCase) -> void:
	t.begin("桌子：没有的块放不上、压着和出桌放不下；拼错不算好；拼到一半存读不变；拼好就锁住")
	var c := TestSupport.load_content("free_mode")
	var m := MetaState.new()
	t.check(not m.to_dict().has("relics"), "什么都没有：没有存档键")
	t.check(not Relics.put(m, Relics.PLATE, 0, Vector2i.ZERO, 0), "没有的块放不上")
	_give_all(m, Relics.PLATE)
	t.check(Relics.put(m, Relics.PLATE, 0, Vector2i.ZERO, 0), "第一块")
	t.check(not Relics.put(m, Relics.PLATE, 1, Vector2i(1, 0), 0), "压着")
	t.check(not Relics.put(m, Relics.PLATE, 1, Vector2i(3, 1), 0), "出桌")
	t.check(Relics.put(m, Relics.PLATE, 1, Vector2i(1, 1), 1), "转着也能放")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), c.items)
	var on := Relics.on_table(back, Relics.PLATE)
	t.eq([on.size(), int(on[1][0]), int(on[1][1]), int(on[1][2])], [2, 1, 1, 1], "拼到一半，读回来还在")
	t.eq(Relics.count(back, Relics.PLATE), 4, "碎块也在")
	t.check(Relics.lift(back, Relics.PLATE, 0) and not Relics.lift(back, Relics.PLATE, 0), "拿下来一次")
	for relic: StringName in Relics.ROWS:
		var one := MetaState.new()
		_done(one, relic)
		t.check(Relics.has(one, relic), "%s 拼好" % relic)
		t.check(not Relics.lift(one, relic, 0) and not Relics.put(one, relic, 0, Vector2i.ZERO, 0), "锁住")
		t.check(Relics.has(MetaState.from_dict(JSON.parse_string(JSON.stringify(one.to_dict())), c.items), relic), "读回来还是好的")
	var bad := {0: [0, 0, 2], 1: [1, 1, 0], 2: [0, 1, 0], 3: [2, 1, 0]}
	t.check(not Relics.solved(Relics.PLATE, bad), "转反了：铺满也不算")


static func _begin(f: GameFlow, s: int) -> RunState:
	return f.begin(f.chapter_of(RUINS), null, s)


static func _hidden(run: RunState) -> Array:
	return run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).content.has(Relics.NODE_KEY))


static func run_place(t: TestCase) -> void:
	t.begin("出：最深一层搜索点里最多一块；四趟内必出；出过没带回来先出别的，别的都有了再出它；有了的不出；读档不变")
	var f := S.flow(TestSupport.load_content("free_mode"), "relic_01")
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	var gap := 0
	var runs_with := 0
	for s in range(1, 25):
		var run := _begin(f, s)
		if run == null:
			t.check(false, "种子 %d 开得了局" % s)
			break
		var at := _hidden(run)
		t.check(at.size() <= 1, "最多一块")
		if at.is_empty():
			gap += 1
			t.check(gap <= 3, "种子 %d：连着没出不过三趟" % s)
		else:
			gap = 0
			runs_with += 1
			t.check(Relics.spots(run).has(at[0]) or run.map.get_node(at[0]).type == &"search", "在搜索点")
			var deepest := run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"search" and run.map.get_node(id).tier > run.map.get_node(at[0]).tier)
			t.check(deepest.all(func(id: int) -> bool: return run.map.get_node(id).content.has(PuzzleSpot.KEY) or run.map.get_node(id).content.has("search_finds")), "最深一层")
			t.eq(Relics.map_of(Relics.piece_of(StringName(run.map.get_node(at[0]).content["relic"]))["relic"], Relics.piece_of(StringName(run.map.get_node(at[0]).content["relic"]))["i"]), RUINS, "只出这张图的")
		var again := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, f.items, f.enemies, f.sets)
		if again != null:
			t.eq(_hidden(again), at, "读档不变")
		Relics.after_run(f.meta, run)
	t.check(runs_with >= 8, "24 趟出了 %d 趟" % runs_with)
	f.meta.relics = {"seen": [_id(Relics.PLATE, 0)]}
	t.eq(Relics.missing(f.meta, RUINS), [Relics.piece_id(Relics.MAP, 3)] as Array[StringName], "丢过一次的先让没出过的")
	Relics._note(f.meta, "have", _id(Relics.MAP, 3))
	t.eq(Relics.missing(f.meta, RUINS), [Relics.piece_id(Relics.PLATE, 0)] as Array[StringName], "别的有了，丢的再出")
	Relics._note(f.meta, "have", _id(Relics.PLATE, 0))
	f.meta.relics["dry"] = {String(RUINS): 9}
	for s in range(1, 9):
		t.eq(_hidden(_begin(f, s)), [], "都有了：不出")
	S.cleanup("relic_01")


static func run_home(t: TestCase) -> void:
	t.begin("搜出来、带回来：头一次搜就翻出来，只一次；撤离进陈列室不进仓库；战败丢了以后还会出")
	for out in [true, false]:
		var f := N2._camp("legion", "one_search")
		f.meta.relics = {"dry": {String(RUINS): 3}}
		var r := Comm._run(f, RUINS, 3)
		r.wallet.earn(500, &"test")     # 撤离点要收费
		var at: Array = r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).type == &"search")
		t.eq(_hidden(r), at, "欠了三趟：一定有")
		var want := StringName(String(r.map.get_node(at[0]).content["relic"]))
		r.map.get_node(at[0]).content["search_curve"] = [0.0]     # 不碰上遭遇
		t.check(not r.events.peek_search(r.map.get_node(at[0])).has(want) and _hidden(r) == at, "偷看不动它")
		var ses := r.events._search_session(r.map.get_node(at[0]))
		ses.search()
		t.eq(ses.found.count(want), 1, "头一次就翻出来")
		t.check(not r.map.get_node(at[0]).content.has("relic"), "只一次")
		r.board.try_add(ItemInstance.create(f.items.get_def(&"bag_leather")), true)
		var it := ItemInstance.create(f.items.get_def(want))
		t.check(r.board.try_add(it, true), "装上")
		if out:
			t.check(N2._leave_at(f, r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).type == &"extract")[0]), "撤离")
		else:
			r.fail(&"defeat")
			f._settle_run()
		var p := Relics.piece_of(want)
		t.eq(Relics.have(f.meta, p["relic"], p["i"]), out, "回来 = 收着，战败 = 没有")
		t.eq(f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return Relics.is_piece(i.def)).size(), 0, "不进仓库")
		t.check(not f.meta.codex.has(String(want)), "道具图鉴的数不变")
		t.eq(Relics.dry(f.meta, RUINS), 0, "出过了，从头数")
		if not out:
			f.meta.relics["have"] = Relics.piece_ids().filter(func(id: StringName) -> bool: return id != want).map(func(id: StringName) -> String: return String(id))
			t.eq(Relics.missing(f.meta, RUINS), [want] as Array[StringName], "丢了的还会出")
		S.cleanup(N2.SLOT)


static func run_plate(t: TestCase) -> void:
	t.begin("大盘：出发前那顿多 3 步；空锅还是空的")
	var f := N2._camp("legion")
	t.eq(f.plate_meal({"count": 2, "satiety": 5}), {"count": 2, "satiety": 5}, "没拼好：原样")
	_done(f.meta, Relics.PLATE)
	t.eq(int(f.plate_meal({"count": 2, "satiety": 5})["satiety"]), 8, "多 3 步")
	t.eq(f.plate_meal({"count": 0}), {"count": 0}, "没吃：没有")
	S.cleanup(N2.SLOT)


static func run_map(t: TestCase) -> void:
	t.begin("地图：没拼好看不了；一张图看一个，换一个不行；存读还在；回来以后又能看")
	var c := TestSupport.load_content("free_mode")
	var m := MetaState.new()
	t.check(not Relics.peek(m, "a", 3), "没拼好")
	_done(m, Relics.MAP)
	t.check(Relics.peek(m, "a", 3) and not Relics.peek(m, "a", 4), "只一个")
	t.eq(Relics.peeked(MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), c.items), "a"), 3, "读回来还在")
	m.commissions.perks[LogisticsDeals.RETURNS] = Relics._trip(m) + 1
	t.eq(Relics.peeked(m, "a"), -1, "下一趟重新挑")


static func _late(done: bool) -> RunState:
	var f := N2._camp("legion")
	if done:
		_done(f.meta, Relics.CLOCK)
	var r := Comm._run(f, RUINS, 3)
	r.wallet.earn(500, &"test")
	r.travel.clock.total = CountdownModule.of(r).limit() - 1
	return r


static func run_clock(t: TestCase) -> void:
	t.begin("钟：归零还能再走一步，走到撤离点来得及撤；走到别处就到头；存读接得上；没拼好照旧当场结束")
	var r := _late(false)
	r.step_to(2)
	t.eq(r.phase, RunState.Phase.DEFEATED, "没拼好：当场结束")
	r = _late(true)
	r.step_to(2)
	t.eq([CountdownModule.of(r).left(), r.phase], [0, RunState.Phase.ON_MAP], "归零还在")
	CountdownModule.of(r).evaluate_status()
	t.eq(r.phase, RunState.Phase.ON_MAP, "多看一眼不花掉")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(CountdownModule.of(r).to_dict()))
	CountdownModule.of(r).restore(kept)
	if not r.events.pending.is_empty():
		r.events.choose(-1)
	t.check(r.step_to(3), "走到收费撤离点")
	t.eq(r.phase, RunState.Phase.ON_MAP, "站在撤离点上还没完")
	t.check(r.try_extract(), "撤得了")
	r = _late(true)
	r.step_to(2)
	if not r.events.pending.is_empty():
		r.events.choose(-1)
	r.step_to(1)
	t.eq(r.phase, RunState.Phase.DEFEATED, "走到别处：到头")
	S.cleanup(N2.SLOT)


static func run_mirror(t: TestCase) -> void:
	t.begin("镜子：一趟一次，只翻不对称的；东西还是那件；放不下就灰着；存读形状不变；翻过的回了营地也不变")
	var c := TestSupport.load_content("free_mode")
	var f := N2._camp("legion")
	var r := Comm._run(f, RUINS, 3)
	r.board.clear()
	for x in [0, 3]:
		r.board.place(ItemInstance.create(c.items.get_def(&"bag_leather")), Vector2i(x, 0), 0)
	var odd: ItemDef = null
	for id: StringName in c.items.ids():
		var d := c.items.get_def(id)
		if d.shape != null and Relics.lopsided(d.shape) and not d.is_bag and not d.stackable and d.shape.size_rotated(0) <= Vector2i(3, 3) and d.shape.size_rotated(0).y <= 3:
			odd = d
			break
	t.not_null(odd, "有左右不一样的东西")
	if odd == null:
		return
	var it := ItemInstance.create(odd)
	t.check(r.board.place(it, Vector2i(0, 0), 0), "放上")
	t.eq(Relics.flip_why(r, it), "no", "没拼好：没有这一项")
	_done(f.meta, Relics.MIRROR)
	var square := ItemInstance.create(c.items.get_def(&"flint"))
	r.board.place(square, Vector2i(5, 2), 0)
	t.eq(Relics.flip_why(r, square), "no", "翻了一样的不给")
	t.eq(Relics.flip_why(r, it), "", "能翻")
	var before := it.uid
	t.check(Relics.flip(r, it), "翻")
	t.eq(Relics._sorted(it.def.shape.cells_rotated(0)), Relics._sorted(Relics.flipped(odd.shape).cells_rotated(0)), "左右对调")
	t.eq([it.uid, it.def.id, r.board.get_item(before) == it, Relics.is_flipped(it.def)], [before, odd.id, true, true], "还是那件")
	t.eq(Relics._sorted(odd.shape.cells_rotated(0)), Relics._sorted(c.items.get_def(odd.id).shape.cells_rotated(0)), "表里的没动")
	t.check(not Relics.is_flipped(c.items.get_def(odd.id)), "别的同款没翻")
	t.check(not Relics.can_flip(r) and not Relics.flip(r, it), "一趟一次")
	var again := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, f.items, f.enemies, f.sets)
	t.not_null(again, "读档")
	if again != null:
		var same := again.board.get_item(before)
		t.check(same != null and Relics.is_flipped(same.def), "读回来还翻着")
		if same != null:
			t.eq([same.origin, same.rotation], [it.origin, it.rotation], "原来的位置")
		again.meta = f.meta
		t.check(not Relics.can_flip(again), "也用过了")
	Relics.turn_over(it)
	t.check(not Relics.is_flipped(it.def) and not it.state.has(Relics.FLIP_KEY), "再翻就是原样")
	S.cleanup(N2.SLOT)


static func run_same(t: TestCase) -> void:
	t.begin("什么都没拼：同一个种子，除了那块碎块，地图逐点一样")
	var f := S.flow(TestSupport.load_content("free_mode"), "relic_01")
	for s in [1, 2, 3]:
		f.meta.relics = {"dry": {String(RUINS): 3}}
		var a := _begin(f, s)
		var da: Dictionary = a.to_dict()["map"]
		f.meta.relics = {"have": Relics.piece_ids().map(func(id: StringName) -> String: return String(id))}
		var b := _begin(f, s)
		for id in a.map.node_ids():
			a.map.get_node(id).content.erase("relic")
		a.map.layout_meta.erase("relic")
		t.eq(JSON.stringify(a.to_dict()["map"]), JSON.stringify(b.to_dict()["map"]), "种子 %d" % s)
		t.check(da.size() > 0, "有地图")
	S.cleanup("relic_01")
