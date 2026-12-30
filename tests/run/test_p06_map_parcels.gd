## P06-3 r2 每张地图一个遗失包裹（docs/collaboration/推进/发布/P06-3.md，C1～C5、C8～C11 的一线部分）：
## 先走一趟（A 带甲乙丙丁：甲托付、乙进匣、丙丁失败入 A 包；A 换尺寸撤离不变；B 失败自成一包；A 再败只留这次）、
## 同图替换 / 空损失清包 / 归属不明暂缓 / 重复与迟到结算、存读与旧档迁移、开关按出发状态收尾、写盘失败整笔重来、独有占用。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protection := preload("res://tests/run/test_p06_protection.gd")
const PREFIX := "p06_parcels"
const MAP_B := &"p06_parcel_map_b"


## A（free_mode）和 B（同一份内容、另一个图 id）
static func _maps(c: TestSupport.Content) -> Array[ChapterDef]:
	var b: ChapterDef = c.chapter.duplicate()
	b.id = MAP_B
	return [c.chapter, b] as Array[ChapterDef]


static func _flow(c: TestSupport.Content, keep: bool = false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 10000.0, null, keep)
	f.chapters = _maps(c)
	f.settings.p06_entrust = true
	return f


## 在 [param chapter] 开一局并出生（[param scale] 空 = 默认尺寸）
static func _go(f: GameFlow, c: TestSupport.Content, chapter: ChapterDef, seed_: int, scale: StringName = &"") -> RunState:
	var run := f.begin(chapter, NodeScreens._kit(c), seed_, [] as Array[int], null, [], null, scale)
	if run != null and run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	return run


static func _fail(f: GameFlow, run: RunState) -> RunResult:
	if not run.fail(&"p06_test"):
		return null
	f.resume()
	var r := f.result
	f.finish_result()
	return r


static func _extract(f: GameFlow, run: RunState) -> RunResult:
	if not run.force_extract():
		return null
	f.resume()
	var r := f.result
	f.store_all()
	f.finish_result()
	return r


static func _keys(parcel: Dictionary) -> Array:
	var out: Array = []
	for e in parcel.get("items", []):
		out.append(String((e as Dictionary)["key"]))
	return out


## 去向是 lost 的件数，与入包 + 不可保留 + 暂缓之和对得上
static func _routes(r: RunResult) -> Dictionary:
	var out := {P06MapParcels.TO_PARCEL: 0, P06MapParcels.TO_UNKEPT: 0, P06MapParcels.TO_HELD: 0}
	var routes: Dictionary = r.parcel_plan.get("routes", {})
	for inst in r.lost_items:
		var to := String((routes.get(inst.uid, {}) as Dictionary).get("to", "?"))
		out[to] = int(out.get(to, 0)) + 1
	return out


static func run_walkthrough(t: TestCase) -> void:
	t.begin("P06-3 r2 · 先走一趟：A 甲托付、乙进匣、丙丁失败入 A 包；A 换尺寸未开撤离包不变；B 失败自成一包；A 再败只留这次、B 不变；存读两图逐字节")
	var c = NodeScreens._content()
	var f := _flow(c)
	var maps := _maps(c)
	f.chapters = maps
	var a_map: ChapterDef = maps[0]
	var b_map: ChapterDef = maps[1]
	var run := _go(f, c, a_map, 1)
	var d1 := Protection._small(c)
	var d2 := Protection._small(c, [d1.id] if d1 != null else [])
	var d3 := Protection._small(c, [d1.id, d2.id] if d1 != null and d2 != null else [])
	var d4 := Protection._small(c, [d1.id, d2.id, d3.id] if d3 != null else [])
	if run == null or d4 == null:
		t.check(false, "开局、有四种 1×1")
		Support.cleanup(PREFIX)
		return
	var box: ItemInstance = null
	var messenger: ItemInstance = null
	for raw in run.storage.items():
		match (raw as ItemInstance).def.id:
			Protection.BOX:
				box = raw
			GameFlow.MESSENGER_ID:
				messenger = raw
	t.check(box != null and messenger != null and Protection._wear(run, messenger) and Protection._wear(run, box), "信使背囊和匣上棋盘")
	var jia := Entrust._on_ground(run, d1)
	var yi := Entrust._on_ground(run, d2)
	var bing := Entrust._on_ground(run, d3)
	var ding := Entrust._on_ground(run, d4)
	t.check(Protection._into(run, jia, box) and Protection._into(run, yi, box), "甲乙进匣")
	t.eq(f.remote_entrust(jia.uid, String(f.remote_entrust_plan(jia.uid)["key"])), "", "甲远程托付")
	var run1 := run.run_id
	var jia_key := P06MapParcels.key_of(run1, jia.uid)     # 保住的结算后换局外编号：先记下
	var yi_key := P06MapParcels.key_of(run1, yi.uid)
	var r1 := _fail(f, run)
	t.not_null(r1, "A 战败结算")
	if r1 == null:
		Support.cleanup(PREFIX)
		return
	var a1 := P06MapParcels.of(f.meta, a_map.id)
	t.eq(r1.parcel_done, P06MapParcels.DONE_CREATED, "A 生成包")
	var keys := _keys(a1)
	t.check(keys.has(P06MapParcels.key_of(run1, bing.uid)) and keys.has(P06MapParcels.key_of(run1, ding.uid)), "丙丁都在 A 包")
	t.check(not keys.has(jia_key) and not keys.has(yi_key), "甲（托付）乙（匣）不在包里")
	t.check(r1.safe_items.has(jia) and r1.sacrifice_items.has(yi), "甲归托付、乙归牺牲")
	var routes := _routes(r1)
	t.eq(int(routes[P06MapParcels.TO_PARCEL]) + int(routes[P06MapParcels.TO_UNKEPT]) + int(routes[P06MapParcels.TO_HELD]), r1.lost_items.size(), "每件遗失品只有一个去处（入包 %d / 不可保留 %d / 暂缓 %d）" % [routes[P06MapParcels.TO_PARCEL], routes[P06MapParcels.TO_UNKEPT], routes[P06MapParcels.TO_HELD]])
	t.eq(keys.size(), int(routes[P06MapParcels.TO_PARCEL]), "入包件数 = 包里条目数（没有排名和上限）")
	t.eq(String((r1.parcel_plan["routes"] as Dictionary).get(messenger.uid, {}).get("why", "")), P06MapParcels.UNKEPT_TRIAL, "试验配发的信使背囊不可保留")
	t.eq(P06MapParcels.of(f.meta, b_map.id), {}, "B 没有包")
	var snap_a := a1.duplicate(true)
	# 换尺寸再进 A，不开、成功撤离
	var run2 := _go(f, c, a_map, 2, &"large")
	t.check(run2 != null and run2.map_scale == &"large" and r1.scale_id != &"large", "A 换尺寸开局（%s → large）" % r1.scale_id)
	var r2 := _extract(f, run2) if run2 != null else null
	t.check(r2 != null and r2.is_extracted() and r2.parcel_plan.is_empty(), "A 撤离：不算包裹")
	t.eq(P06MapParcels.of(f.meta, a_map.id), snap_a, "A 包原样")
	# B 失败
	var run3 := _go(f, c, b_map, 3)
	var b_item := Entrust._on_ground(run3, d3) if run3 != null else null
	var r3 := _fail(f, run3) if run3 != null else null
	t.check(r3 != null and r3.parcel_done == P06MapParcels.DONE_CREATED, "B 生成自己的包")
	var b1 := P06MapParcels.of(f.meta, b_map.id)
	t.check(b_item != null and _keys(b1).has(P06MapParcels.key_of(run3.run_id if run3 != null else "", b_item.uid)), "B 包里有这次丢的那件")
	t.eq(P06MapParcels.of(f.meta, a_map.id), snap_a, "A 包不受 B 影响")
	var snap_b := b1.duplicate(true)
	# 再在 A 失败
	var run4 := _go(f, c, a_map, 4, &"small")
	var a_item := Entrust._on_ground(run4, d4) if run4 != null else null
	var run4_id := run4.run_id if run4 != null else ""
	var r4 := _fail(f, run4) if run4 != null else null
	t.check(r4 != null and r4.parcel_done == P06MapParcels.DONE_REPLACED, "A 再败：替换")
	var a2 := P06MapParcels.of(f.meta, a_map.id)
	t.eq(String(a2.get("event", "")), run4_id, "A 包只认这次失败")
	t.check(a_item != null and _keys(a2).has(P06MapParcels.key_of(run4_id, a_item.uid)), "A 包里有这次的那件")
	t.check(not _keys(a2).any(func(k: String) -> bool: return k.begins_with(run1 + "#")), "上一包的条目一条不剩")
	t.eq(P06MapParcels.of(f.meta, b_map.id), snap_b, "B 包原样")
	# 存读：两图都在、逐字节往返
	var back := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.check(back != null and back.map_parcels.keys().size() == 2, "读回两张图的包")
	t.eq(MetaSave.to_text(back) if back != null else "", MetaSave.to_text(f.meta), "存读逐字节相同")
	Support.cleanup(PREFIX)


## 一份合成的战败结果：[param insts] 都是 lost（来源 [param source]）
static func _result(run_id: String, insts: Array, source: String = "found") -> RunResult:
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.run_id = run_id
	r.ended_at = 1000
	for inst: ItemInstance in insts:
		r.lost_items.append(inst)
		r.destinations[inst.uid] = {"source": source, "target": "lost"}
	return r


static func _rid(ms: int) -> String:
	return "run-%x-0000abcd" % ms


static func _plain(c: TestSupport.Content, skip: Array = []) -> ItemDef:
	return Protection._small(c, skip)


static func _unique(c: TestSupport.Content) -> ItemDef:
	var ids: Array = c.items.all_ids()
	ids.sort()
	for id in ids:
		var d: ItemDef = c.items.get_def(id)
		if d != null and d.is_unique() and not d.is_bag and MetaState.keeps(d):
			return d
	return null


static func run_rules(t: TestCase) -> void:
	t.begin("P06-3 r2 · 规则：同图替换、合法空损失清包不留空包、归属不明暂缓不算空、重复事件不动、迟到的旧事件不覆盖、试验配发和券不入包")
	var c = NodeScreens._content()
	var meta := MetaState.new()
	var def := _plain(c)
	var A := &"map_a"
	var i1 := ItemInstance.create(def)
	i1.uid = 5
	var p1 := P06MapParcels.plan(_result(_rid(100), [i1]), meta, c.items, A)
	t.eq(P06MapParcels.commit(meta, p1), P06MapParcels.DONE_CREATED, "第一次：生成")
	t.eq(P06MapParcels.commit(meta, p1), P06MapParcels.DONE_DUPLICATE, "同一事件再来：不动")
	var i2 := ItemInstance.create(def)
	i2.uid = 7
	var later := P06MapParcels.plan(_result(_rid(300), [i2]), meta, c.items, A)
	t.eq(P06MapParcels.commit(meta, later), P06MapParcels.DONE_REPLACED, "更晚出发的失败：替换")
	var early := P06MapParcels.plan(_result(_rid(200), [i1]), meta, c.items, A)
	t.eq(P06MapParcels.commit(meta, early), P06MapParcels.DONE_STALE, "更早出发的迟到结算：不覆盖")
	t.eq(String(P06MapParcels.of(meta, A)["event"]), _rid(300), "包还是更晚那一次的")
	# 空损失
	var empty := P06MapParcels.plan(_result(_rid(400), []), meta, c.items, A)
	t.eq(P06MapParcels.commit(meta, empty), P06MapParcels.DONE_CLEARED, "合法空损失：清掉同图旧包")
	t.check(not meta.map_parcels.has(String(A)), "不留空包")
	t.eq(P06MapParcels.commit(meta, P06MapParcels.plan(_result(_rid(500), []), meta, c.items, A)), P06MapParcels.DONE_EMPTY, "没有包又空手：什么也不生成")
	t.check(not meta.to_dict().has(P06MapParcels.PATH_KEY), "没有包不写键")
	# 不可保留：试验配发、券
	var trial := ItemInstance.create(def)
	trial.uid = 9
	var pt := P06MapParcels.plan(_result(_rid(600), [trial], "trial"), meta, c.items, A)
	t.eq(String((pt["routes"][9] as Dictionary)["why"]), P06MapParcels.UNKEPT_TRIAL, "试验配发不可保留")
	t.eq(P06MapParcels.commit(meta, pt), P06MapParcels.DONE_EMPTY, "只有不可保留的：等于空损失")
	var ticket_def: ItemDef = null
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d != null and d.is_ticket():
			ticket_def = d
			break
	if ticket_def != null:
		var tk := ItemInstance.create(ticket_def)
		tk.uid = 11
		var pk := P06MapParcels.plan(_result(_rid(700), [tk]), meta, c.items, A)
		t.eq(String((pk["routes"][11] as Dictionary)["why"]), P06MapParcels.UNKEPT_WALLET, "券不入包")
	# 归属不明：独一道具别处已有 → 暂缓，同图旧包原样
	var i3 := ItemInstance.create(def)
	i3.uid = 3
	P06MapParcels.commit(meta, P06MapParcels.plan(_result(_rid(800), [i3]), meta, c.items, A))
	var before := P06MapParcels.of(meta, A).duplicate(true)
	var u := _unique(c)
	if u == null:
		t.check(false, "内容里有独一道具")
		return
	var held := ItemInstance.create(u)
	meta.warehouse.try_add(ItemInstance.create(u), true)
	held.uid = 4
	var ph := P06MapParcels.plan(_result(_rid(900), [held]), meta, c.items, A)
	t.eq(String((ph["routes"][4] as Dictionary)["why"]), P06MapParcels.HELD_UNIQUE, "独一道具仓库里已有：归属不明")
	t.eq(P06MapParcels.commit(meta, ph), P06MapParcels.DONE_HELD, "暂缓：不算空")
	t.eq(P06MapParcels.of(meta, A), before, "同图旧包原样")
	t.eq(meta.parcel_holds.size(), 1, "那件原样进暂缓区（不丢）")
	t.eq(String(((meta.parcel_holds[0]["items"] as Array)[0] as Dictionary)["item"]["def"]), String(u.id), "暂缓区里就是那件")
	# 去向认不出：整笔暂缓
	var odd := _result(_rid(1000), [])
	odd.destinations[99] = {"source": "found", "target": "mystery"}
	t.eq(P06MapParcels.commit(meta, P06MapParcels.plan(odd, meta, c.items, A)), P06MapParcels.DONE_HELD, "去向认不出：暂缓，不当空损失清包")
	t.eq(P06MapParcels.of(meta, A), before, "旧包还在")
	# 同一份清单里出现两次的同一件
	var twice := _result(_rid(1100), [i3, i3])
	var pw := P06MapParcels.plan(twice, meta, c.items, &"map_c")
	t.eq([(pw["entries"] as Array).size(), (pw["held"] as Array).size()], [1, 1], "同一件列两次：一次入包、一次暂缓")
	# 成功撤离、教程、切片
	var ok := _result(_rid(1200), [i1])
	ok.outcome = &"extracted"
	t.eq(P06MapParcels.plan(ok, meta, c.items, A), {}, "成功撤离：不算")
	var tut := ChapterDef.new()
	tut.id = &"tut"
	t.eq(P06MapParcels.map_of(tut, [tut]), &"", "教程章不参与")
	var sl := ChapterDef.new()
	sl.id = &"sl"
	sl.profile = &"slice"
	t.eq(P06MapParcels.map_of(sl, []), &"", "试玩切片不参与")
	t.eq(P06MapParcels.map_of(c.chapter, []), c.chapter.id, "正式地图用稳定定义 id")


static func run_item_state(t: TestCase) -> void:
	t.begin("P06-3 r2 · 一件：保留耐久、词条、品质、锁定、堆叠，清基石、临时赐福、本金、带进标记；不占编号；读写接口取整包先核事件")
	var c = NodeScreens._content()
	var def := _plain(c)
	var inst := ItemInstance.create(def)
	inst.uid = 12
	inst.state[ItemInstance.QUALITY_KEY] = 2
	inst.state[ItemInstance.LOCKED_KEY] = true
	inst.state[ItemInstance.STACK_KEY] = 3
	inst.state[WearProfile.CHARGES_KEY] = 4
	inst.state[ItemInstance.STONE_KEY] = true
	inst.state[TempLayers.MARK_KEY] = {"kind": "earth_guard"}
	inst.state[ItemInstance.BASIS_KEY] = 30
	inst.state[ItemInstance.RUN_IN_KEY] = true
	var e := P06MapParcels.entry_of("run-1-2", inst)
	var st: Dictionary = e["item"]["state"]
	t.eq([st.get(ItemInstance.QUALITY_KEY), st.get(ItemInstance.LOCKED_KEY), st.get(ItemInstance.STACK_KEY), st.get(WearProfile.CHARGES_KEY)], [2, true, 3, 4], "永久状态照旧")
	t.eq([st.has(ItemInstance.STONE_KEY), st.has(TempLayers.MARK_KEY), st.has(ItemInstance.BASIS_KEY), st.has(ItemInstance.RUN_IN_KEY)], [false, false, false, false], "局内临时层清掉")
	t.eq(int(e["item"]["uid"]), ItemInstance.NONE, "不占编号")
	t.check(inst.state.has(TempLayers.MARK_KEY), "原件不被改")
	var meta := MetaState.new()
	P06MapParcels.commit(meta, P06MapParcels.plan(_result(_rid(5), [inst]), meta, c.items, &"m"))
	var p := P06MapParcels.of(meta, &"m")
	t.eq(P06MapParcels.count_of(p), 3, "件数按堆叠算")
	var got := P06MapParcels.instances(p, c.items)
	t.check(got.size() == 1 and got[0].def == def and got[0].uid == ItemInstance.NONE and got[0].stack_count() == 3, "读出实物：同定义、未编号、同一摞")
	t.eq(P06MapParcels.take(meta, &"m", "别的事件"), {}, "事件对不上：不取")
	t.check(meta.map_parcels.has("m"), "包还在")
	t.eq(String(P06MapParcels.take(meta, &"m", _rid(5)).get("event", "")), _rid(5), "事件对上：取走整包")
	t.check(not meta.map_parcels.has("m"), "取走后没有包")


static func run_leave_marks(t: TestCase) -> void:
	t.begin("CHK-1225-182、183 · 进遗失包裹的还原移来的词条、被寄生的包和只管一局的记号；以前存下的包裹打开时也还原；侵蚀照旧")
	var c = NodeScreens._content()
	var shield := ItemInstance.create(c.items.get_def(&"round_shield"))
	MovedAffix.put(shield, 0, "flat", 5)
	shield.state["erosion"] = 2
	for key in [ItemInstance.STONE_KEY, ItemInstance.BENCHED_KEY, ItemInstance.BASIS_KEY, ItemInstance.RESERVED_KEY, ItemInstance.STAKED_KEY, TradeKits.TOUCHED, "merit_keep"]:
		shield.state[key] = 1
	var base: ItemDef = c.items.get_def(&"bag_small")
	var bag := ItemInstance.create(base)
	var board := GridInventory.new(Vector2i(9, 9), 1, true)
	t.check(board.place(bag, Vector2i(2, 2)), "摆下小包")
	FungusBag.infect(board, bag)
	t.check(FungusBag.grow(board, bag) and FungusBag.is_host(bag) and bag.def.cell_count() == base.cell_count() + 1, "被寄生，还长了一格")
	var meta := MetaState.new()
	P06MapParcels.commit(meta, P06MapParcels.plan(_result(_rid(9), [shield, bag]), meta, c.items, &"m"))
	var rows: Array = P06MapParcels.of(meta, &"m")["items"]
	t.eq(rows[0]["item"]["state"], {"erosion": 2}, "盾：只剩侵蚀")
	t.eq(rows[1]["item"]["state"], {}, "包：没有菌丝")
	t.check(MovedAffix.of(shield).size() > 0 and FungusBag.is_host(bag), "原件不被改")
	# 旧包裹：记号还在存档里
	var old := {"items": [{"key": "a", "item": shield.to_dict()}, {"key": "b", "item": bag.to_dict()}]}
	old = JSON.parse_string(JSON.stringify(old))
	for p: Dictionary in [P06MapParcels.of(meta, &"m"), old]:
		var got := P06MapParcels.instances(p, c.items)
		t.eq(got.size(), 2, "两件都读得出")
		t.eq([got[0].state.keys(), int(got[0].state["erosion"])], [["erosion"], 2], "盾还原")
		t.eq([got[1].state, got[1].def.shape.cells], [{}, base.shape.cells], "包还原")


static func run_unique(t: TestCase) -> void:
	t.begin("P06-3 r2 · 独有占用：任一张图的包、暂缓区、包架都算已有；同图结算时那张图的旧包不算")
	var c = NodeScreens._content()
	var u := _unique(c)
	if u == null:
		t.check(false, "内容里有独一道具")
		return
	var meta := MetaState.new()
	var inst := ItemInstance.create(u)
	inst.uid = 2
	P06MapParcels.commit(meta, P06MapParcels.plan(_result(_rid(10), [inst]), meta, c.items, &"x"))
	t.check(UniqueItems.owned(u.id, meta, null, c.items), "X 图包里有：算已有")
	t.check(not UniqueItems.can_give(u, meta, null, c.items), "商店、奖励不再给")
	t.check(not UniqueItems.owned_ids(meta, null, c.items, &"x").has(u.id), "跳过 X 图时不算")
	var again := ItemInstance.create(u)
	again.uid = 8
	t.eq(P06MapParcels.commit(meta, P06MapParcels.plan(_result(_rid(20), [again]), meta, c.items, &"x")), P06MapParcels.DONE_REPLACED, "同图再败丢了同一件独一：替换，不算冲突")
	var other := ItemInstance.create(u)
	other.uid = 9
	var py := P06MapParcels.plan(_result(_rid(30), [other]), meta, c.items, &"y")
	t.eq(String((py["routes"][9] as Dictionary)["why"]), P06MapParcels.HELD_UNIQUE, "Y 图又丢一件同样的独一：X 包里有，暂缓")


static func run_save(t: TestCase) -> void:
	t.begin("P06-3 r2 · 存读：没有记录不写键、不造包；读不懂的进历史；第一轮遗失行囊合法 waiting 按原图迁移一次、旧次数作废，其余进历史不复活")
	var c = NodeScreens._content()
	var def := _plain(c)
	var blank := MetaState.new().to_dict()
	t.check(not blank.has(P06MapParcels.PATH_KEY) and not blank.has(P06MapParcels.HOLDS_KEY) and not blank.has(P06MapParcels.HISTORY_KEY), "空档不写键")
	var m0 := MetaState.from_dict(JSON.parse_string(JSON.stringify(blank)), c.items)
	t.check(m0 != null and m0.map_parcels.is_empty() and m0.parcel_holds.is_empty() and m0.parcel_history.is_empty(), "旧档没键：没有包")
	var item := ItemInstance.create(def).to_dict()
	var legacy := {"key": "run-a-1#000003", "def": String(def.id), "item": item, "run_id": "run-a-1", "chapter": "free_mode",
		"node": 4, "danger": 2, "difficulty": 0, "lost_at": 77, "chances": 2, "status": "waiting"}
	var cases := [["waiting", "", ""], ["active", "", ""], ["active", "run-b", "legacy_active"], ["recovered", "", "legacy_recovered"], ["expired", "", "legacy_expired"]]
	for row in cases:
		var d := blank.duplicate(true)
		var lp := legacy.duplicate(true)
		lp["status"] = row[0]
		if row[1] != "":
			lp["active_run"] = row[1]
		d[P06MapParcels.LEGACY_KEY] = lp
		var m := MetaState.from_dict(JSON.parse_string(JSON.stringify(d)), c.items)
		if row[2] == "":
			var p := P06MapParcels.of(m, &"free_mode")
			t.check(P06MapParcels.count_of(p) == 1 and not p.has("chances") and m.parcel_history.is_empty(), "%s：迁到原图一包、旧次数作废" % row[0])
		else:
			t.check(m.map_parcels.is_empty() and m.parcel_history.size() == 1 and String(m.parcel_history[0]["why"]) == row[2], "%s：进历史（%s），不复活" % [row[0], row[2]])
		var out := m.to_dict()
		t.check(not out.has(P06MapParcels.LEGACY_KEY), "%s：旧键不再写回" % row[0])
		var m2 := MetaState.from_dict(JSON.parse_string(JSON.stringify(out)), c.items)
		t.eq(m2.to_dict(), out, "%s：再读一遍不变（只迁一次）" % row[0])
	# 原图已有更新的包：旧记录进历史
	var d2 := blank.duplicate(true)
	d2[P06MapParcels.LEGACY_KEY] = legacy.duplicate(true)
	d2[P06MapParcels.PATH_KEY] = {"free_mode": {"map": "free_mode", "event": "run-x", "started": 0, "at": 1, "items": [{"key": "run-x#000001", "item": item}]}}
	var m3 := MetaState.from_dict(JSON.parse_string(JSON.stringify(d2)), c.items)
	t.check(String(P06MapParcels.of(m3, &"free_mode")["event"]) == "run-x" and m3.parcel_history.size() == 1 and String(m3.parcel_history[0]["why"]) == "legacy_superseded", "原图有更新的包：旧行囊进历史，新包不动")
	# 读不懂的包
	var d4 := blank.duplicate(true)
	d4[P06MapParcels.PATH_KEY] = {"m": {"map": "other", "event": "e", "items": []}}
	var m4 := MetaState.from_dict(JSON.parse_string(JSON.stringify(d4)), c.items)
	t.check(m4.map_parcels.is_empty() and m4.parcel_history.size() == 1, "读不懂的包：不能开，原样进历史")


static func run_switch(t: TestCase) -> void:
	t.begin("P06-3 r2 · 开关：出发开着中途关掉照样入包；全程关着又没有包不新增；关着但同图有包照真实失败覆盖；中途开了也算（不因设置变化跳过）")
	var c = NodeScreens._content()
	var f := _flow(c)
	var a_map: ChapterDef = f.chapters[0]
	var d := _plain(c)
	var run := _go(f, c, a_map, 1)
	t.check(run != null and run.p06_parcel, "出发开着：记在这一局")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), a_map, c.items, c.enemies, c.sets) if run != null else null
	t.check(back != null and back.p06_parcel, "存读还在")
	f.settings.p06_entrust = false
	Entrust._on_ground(run, d)
	var r1 := _fail(f, run)
	t.check(r1 != null and r1.parcel_done == P06MapParcels.DONE_CREATED, "中途关掉：按出发状态入包")
	var snap := P06MapParcels.of(f.meta, a_map.id).duplicate(true)
	f.meta.map_parcels.clear()
	var run2 := _go(f, c, a_map, 2)
	t.check(run2 != null and not run2.p06_parcel and not run2.to_dict().has("p06_parcel"), "出发关着：不记、不写键")
	Entrust._on_ground(run2, d)
	var r2 := _fail(f, run2)
	t.check(r2 != null and r2.parcel_plan.is_empty() and f.meta.map_parcels.is_empty(), "全程关着又没有包：不新增")
	f.meta.map_parcels[String(a_map.id)] = snap
	var run3 := _go(f, c, a_map, 3)
	var it := Entrust._on_ground(run3, d)
	var id3 := run3.run_id
	var r3 := _fail(f, run3)
	t.check(r3 != null and r3.parcel_done == P06MapParcels.DONE_REPLACED and _keys(P06MapParcels.of(f.meta, a_map.id)).has(P06MapParcels.key_of(id3, it.uid)), "关着但同图有包：照真实失败覆盖")
	f.meta.map_parcels.clear()
	var run4 := _go(f, c, a_map, 4)
	f.settings.p06_entrust = true
	Entrust._on_ground(run4, d)
	var r4 := _fail(f, run4)
	t.check(r4 != null and r4.parcel_done == P06MapParcels.DONE_CREATED, "出发关着、结算时开着：也算")
	Support.cleanup(PREFIX)


static func run_write_fail(t: TestCase) -> void:
	t.begin("P06-3 r2 · 写盘失败：局外文件不变、这一局的档留着；重开后结算一次、只入一包；再结算一次是重复，不改")
	var c = NodeScreens._content()
	var f := _flow(c)
	var a_map: ChapterDef = f.chapters[0]
	var run := _go(f, c, a_map, 1)
	var it := Entrust._on_ground(run, _plain(c)) if run != null else null
	if it == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	t.check(f.save(), "存一次局内档（那件在档里）")
	var id := run.run_id
	var good := f.meta_path
	var disk_before := FileAccess.get_file_as_string(good)
	f.meta_path = "user://p06_no_such_dir/deeper/meta.json"
	t.check(run.fail(&"p06_test"), "战败")
	f.resume()
	t.eq(f.result.parcel_done if f.result != null else "", P06MapParcels.DONE_CREATED, "内存里算好了")
	t.eq(FileAccess.get_file_as_string(good), disk_before, "局外文件没动")
	t.check(RunSave.exists(f.save_path), "这一局的档留着")
	# 重开
	var f2 := _flow(c, true)
	t.check(not f2.meta.map_parcels.has(String(a_map.id)) and not f2.meta.settled_runs.has(id), "读回的局外：没有包、没结算过")
	t.check(f2.continue_run() and f2.run != null and not f2.run.is_over(), "继续那一局：回到失败前最后一次存档")
	t.check(f2.run != null and f2.run.run_id == id and f2.run.fail(&"p06_test"), "同一局再次失败")
	f2.resume()
	t.check(f2.result != null and f2.result.parcel_done == P06MapParcels.DONE_CREATED, "重新结算：入包")
	var p := P06MapParcels.of(f2.meta, a_map.id)
	t.check(String(p.get("event", "")) == id and _keys(p).has(P06MapParcels.key_of(id, it.uid)), "包是这一局的、有那件")
	t.check(not RunSave.exists(f2.save_path), "写成了才删这一局的档")
	var disk := MetaSave.read(c.items, f2.meta_path, f2.meta_rules)
	t.eq(disk.map_parcels if disk != null else {}, f2.meta.map_parcels, "盘上和内存一致")
	var snap := f2.meta.map_parcels.duplicate(true)
	t.check(bool(f2.meta.absorb(f2.result).get("duplicate", false)), "同一局再结算：重复")
	t.eq(P06MapParcels.commit(f2.meta, f2.result.parcel_plan), P06MapParcels.DONE_DUPLICATE, "包裹也认得是同一事件")
	t.eq(f2.meta.map_parcels, snap, "包不变")
	Support.cleanup(PREFIX)
