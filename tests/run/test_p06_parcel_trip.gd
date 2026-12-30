## P06-4 r2 找到包裹并由玩家决定是否开启（docs/collaboration/推进/发布/P06-4.md，C6、C7、C10 的一线部分）：
## A 四趟不开且撤离包不变 → 第五趟空手开启后撤离 → 第六趟没有包；落点随局内档走、同趟读档不换；没到过、不在落点不能开；
## 开启一次提交（取包 + 本局容器 + 已开），局内或局外写不进整笔退回；开到一半断电读档补完；部分取出后再败只有取出的进新包。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protection := preload("res://tests/run/test_p06_protection.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "p06_trip"


static func _flow(c: TestSupport.Content, keep: bool = false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 10000.0, null, keep)
	f.settings.p06_entrust = true
	return f


static func _go(f: GameFlow, c: TestSupport.Content, seed_: int, scale: StringName = &"") -> RunState:
	var run := f.begin(c.chapter, NodeScreens._kit(c), seed_, [] as Array[int], null, [], null, scale)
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


## 站到落点上并算到过
static func _at_parcel(run: RunState) -> MapNode:
	var id := P06ParcelTrip.node_of(run)
	if id < 0:
		return null
	var node := run.map.get_node(id)
	SafeTests.stand_on(run, node)
	node.state = MapNode.State.VISITED
	return node


## 第一次在 A 失败：地上放两件（一件堆 3）
static func _seed_parcel(t: TestCase, f: GameFlow, c: TestSupport.Content) -> Dictionary:
	var run := _go(f, c, 1)
	var d1 := Protection._small(c)
	Entrust._on_ground(run, d1)
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d != null and d.stackable and MetaState.keeps(d) and not d.is_ticket():
			Entrust._on_ground(run, d).set_stack(3)
			break
	var r := _fail(f, run)
	t.check(r != null and r.parcel_done == P06MapParcels.DONE_CREATED, "A 战败生成包")
	return P06MapParcels.of(f.meta, c.chapter.id).duplicate(true)


static func run_six_trips(t: TestCase) -> void:
	t.begin("P06-4 r2 · A 四趟不开且撤离（换尺寸）包不变 → 第五趟空手开启再撤离 → 第六趟没有包；每趟各自放、可以同点")
	var c = NodeScreens._content()
	var f := _flow(c)
	var parcel := _seed_parcel(t, f, c)
	var nodes: Array = []
	for i in 4:
		var run := _go(f, c, 10 + i, [&"small", &"medium", &"large", &""][i])
		t.check(run != null and not run.parcel_trip.is_empty(), "第 %d 趟：出发时记下这张图的包" % (i + 2))
		var node := P06ParcelTrip.node_of(run)
		t.check(node >= 0 and NodeEvents.effective_type(run.map.get_node(node)) == &"search", "第 %d 趟：放在一个搜索点 / 资源点（%d）" % [i + 2, node])
		nodes.append(node)
		t.eq(f.parcel_open_why(), P06ParcelTrip.WHY_NOT_HERE, "第 %d 趟：站在出生点、没到过落点，不能开" % (i + 2))
		var r := _extract(f, run)
		t.check(r != null and r.is_extracted(), "第 %d 趟：未开撤离" % (i + 2))
		t.eq(P06MapParcels.of(f.meta, c.chapter.id), parcel, "第 %d 趟：包原样" % (i + 2))
	var run5 := _go(f, c, 20)
	var at := _at_parcel(run5)
	t.not_null(at, "第五趟有落点")
	t.eq(f.parcel_open_why(), "", "到过落点：能开")
	t.check(f.parcel_visible(), "露出「开启遗失包裹」")
	var count := P06MapParcels.count_of(parcel)
	t.eq(f.open_parcel(), "", "确认开启")
	t.check(not f.meta.map_parcels.has(String(c.chapter.id)), "局外的包没了（开了就算消耗）")
	t.check(run5.parcel_box != null and bool(run5.parcel_trip["opened"]), "本局容器、记已开")
	var n := 0
	for inst in run5.parcel_box.items():
		n += (inst as ItemInstance).stack_count()
	t.eq(n, count, "容器里件数和包一样（%d）" % count)
	t.eq(f.screen, GameFlow.Screen.LOOT, "开了给看容器")
	t.eq(f.parcel_open_why(), P06ParcelTrip.WHY_OPENED, "不能再开")
	var disk := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.check(disk != null and not disk.map_parcels.has(String(c.chapter.id)), "盘上的局外也没了")
	var saved := RunSave.read(c.items, c.enemies, c.sets, f.save_path)
	t.check(saved != null and bool(saved.parcel_trip.get("opened", false)) and saved.parcel_box != null and saved.parcel_box.item_count() == run5.parcel_box.item_count(), "局内档记着已开、容器原样")
	f.hide_overlay()
	t.check(f.can_reopen(), "收起后点当前点能回到容器")
	var r5 := _extract(f, run5)
	t.check(r5 != null and r5.is_extracted() and r5.parcel_plan.is_empty(), "空手撤离")
	var run6 := _go(f, c, 21)
	t.check(run6 != null and run6.parcel_trip.is_empty() and P06ParcelTrip.node_of(run6) < 0, "第六趟：没有包，不放")
	f.finish_result()
	Support.cleanup(PREFIX)


static func run_reload_and_cancel(t: TestCase) -> void:
	t.begin("P06-4 r2 · 同趟读档不换点；不在落点、没到过不能开；不开、看确认、取消都不动；开关关了照样能开；不露内容")
	var c = NodeScreens._content()
	var f := _flow(c)
	var parcel := _seed_parcel(t, f, c)
	f.settings.p06_entrust = false
	var run := _go(f, c, 30)
	var node := P06ParcelTrip.node_of(run)
	t.check(node >= 0, "开关关了照样放")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.check(back != null and P06ParcelTrip.node_of(back) == node, "存读：同一个点")
	t.eq(P06ParcelTrip.place(back), P06ParcelLocation.RESTORED, "再放一次：恢复原点、不重抽")
	t.eq(P06ParcelTrip.node_of(back), node, "还是那个点")
	var where := run.map.get_node(node)
	SafeTests.stand_on(run, where)
	t.eq(f.parcel_open_why(), P06ParcelTrip.WHY_NOT_HERE, "站上了但没到过：不能开")
	where.state = MapNode.State.VISITED
	var before := f.meta.to_dict()
	var run_before := run.to_dict()
	t.eq(f.parcel_open_why(), "", "到过：能开")
	f.parcel_visible()
	t.eq([f.meta.to_dict(), run.to_dict()], [before, run_before], "查看能不能开、露出操作：什么都不动")
	t.eq(P06MapParcels.of(f.meta, c.chapter.id), parcel, "包原样")
	t.eq(f.open_parcel(), "", "开关关着也能开")
	Support.cleanup(PREFIX)


static func run_save_fail(t: TestCase) -> void:
	t.begin("P06-4 r2 · 写不进：局外写不进、局内写不进都整笔退回（包还在、没有容器、没记已开、盘上也是开之前）；之后照样能开")
	var c = NodeScreens._content()
	var f := _flow(c)
	var parcel := _seed_parcel(t, f, c)
	var run := _go(f, c, 40)
	_at_parcel(run)
	t.check(f.save(), "先存一次")
	var good_meta := f.meta_path
	f.meta_path = "user://p06_no_such_dir/x/meta.json"
	t.eq(f.open_parcel(), P06ParcelTrip.WHY_SAVE_FAILED, "局外写不进：没开")
	f.meta_path = good_meta
	t.eq(P06MapParcels.of(f.meta, c.chapter.id), parcel, "包还在")
	t.check(run.parcel_box == null and not bool(run.parcel_trip["opened"]), "没有容器、没记已开")
	var saved := RunSave.read(c.items, c.enemies, c.sets, f.save_path)
	t.check(saved != null and not bool(saved.parcel_trip.get("opened", true)) and saved.parcel_box == null, "局内档退回开之前")
	var good_run := f.save_path
	f.save_path = "user://p06_no_such_dir/x/run.json"
	t.eq(f.open_parcel(), P06ParcelTrip.WHY_SAVE_FAILED, "局内写不进：没开")
	f.save_path = good_run
	t.eq(P06MapParcels.of(f.meta, c.chapter.id), parcel, "包还在")
	t.check(run.parcel_box == null and not bool(run.parcel_trip["opened"]), "没有容器、没记已开")
	t.eq(f.open_parcel(), "", "之后照样能开")
	Support.cleanup(PREFIX)


static func run_interrupted(t: TestCase) -> void:
	t.begin("P06-4 r2 · 开到一半断电：局内记着已开、局外还留着同一包 → 读档补完取走，只剩开之后一种状态")
	var c = NodeScreens._content()
	var f := _flow(c)
	_seed_parcel(t, f, c)
	var run := _go(f, c, 50)
	_at_parcel(run)
	var old_meta := f.meta.to_dict()
	t.eq(f.open_parcel(), "", "开了")
	MetaSave.write(MetaState.from_dict(old_meta, c.items, f.meta_rules), f.meta_path)     # 模拟局外那一步没写到
	var f2 := _flow(c, true)
	t.check(f2.meta.map_parcels.has(String(c.chapter.id)), "盘上局外还留着包（断电现场）")
	t.check(f2.continue_run(), "继续那一局")
	t.check(not f2.meta.map_parcels.has(String(c.chapter.id)), "补完：局外的包取走")
	var disk := MetaSave.read(c.items, f2.meta_path, f2.meta_rules)
	t.check(disk != null and not disk.map_parcels.has(String(c.chapter.id)), "盘上也取走了")
	t.check(f2.run != null and f2.run.parcel_box != null and f2.run.parcel_box.item_count() > 0, "容器还在局内")
	Support.cleanup(PREFIX)


static func run_partial_then_fail(t: TestCase) -> void:
	t.begin("P06-4 r2 · 开了拿一件、再败：新包只有真拿出来又丢了的那件（和这趟别的损失），容器里没拿的不进新包；独有扫描看得到容器")
	var c = NodeScreens._content()
	var f := _flow(c)
	_seed_parcel(t, f, c)
	var run := _go(f, c, 60)
	_at_parcel(run)
	t.eq(f.open_parcel(), "", "开了")
	var box := run.parcel_box
	var left_before := box.item_count()
	var taken: ItemInstance = box.items()[0]
	t.check(InventoryService.transfer_auto(box, taken.uid, run.storage), "拿一件到地上")
	var left: Array = box.items().map(func(i: ItemInstance) -> int: return i.uid)
	t.eq(left.size(), left_before - 1, "容器少一件")
	var r := _fail(f, run)
	t.check(r != null and r.parcel_done == P06MapParcels.DONE_CREATED, "再败：生成新包")
	var keys: Array = (P06MapParcels.of(f.meta, c.chapter.id).get("items", []) as Array).map(func(e: Dictionary) -> String: return String(e["key"]))
	t.check(keys.has(P06MapParcels.key_of(r.run_id, taken.uid)), "拿出来的那件在新包")
	t.check(not left.any(func(u: int) -> bool: return keys.has(P06MapParcels.key_of(r.run_id, u))), "容器里没拿的不在新包")
	t.eq(String(r.destinations.get(taken.uid, {}).get("source", "")), "parcel", "来源记作遗失包裹")
	Support.cleanup(PREFIX)


static func run_no_location(t: TestCase) -> void:
	t.begin("P06-4 r2 · 没有合法点：不放、不造坐标、不能开；未开再败照样按 3 覆盖")
	var c = NodeScreens._content()
	var f := _flow(c)
	_seed_parcel(t, f, c)
	var run := _go(f, c, 70)
	run.parcel_trip["place"] = {}
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if NodeEvents.effective_type(node) == &"search":
			node.content["event"] = "p06_test"     # 都挂上主事件：不能单独交互
	t.eq(P06ParcelTrip.place(run), P06ParcelLocation.NO_LOCATION, "没有合法点")
	t.eq(P06ParcelTrip.node_of(run), -1, "不造坐标")
	t.eq(f.parcel_open_why(), P06ParcelTrip.WHY_NONE, "不能开")
	Entrust._on_ground(run, Protection._small(c))
	var id_ := run.run_id
	var r := _fail(f, run)
	t.check(r != null and r.parcel_done == P06MapParcels.DONE_REPLACED and String(P06MapParcels.of(f.meta, c.chapter.id)["event"]) == id_, "没落点也按这次失败覆盖")
	Support.cleanup(PREFIX)


static func run_clue(t: TestCase) -> void:
	t.begin("P06-4 r2 · 地图协会线索：没到声望节点静默；调查只给大致范围；结案给准确点与相邻看得见的战斗数；查看不动档不动随机数；开了、包被换掉就没有")
	var c = NodeScreens._content()
	var f := _flow(c)
	_seed_parcel(t, f, c)
	var run := _go(f, c, 40)
	var node := P06ParcelTrip.node_of(run)
	t.check(node >= 0, "放上了")
	t.eq(f.parcel_clue(), {}, "协会没到调查：静默")
	f.meta.commissions.rep["cartographers"] = Commissions.INQUIRY_REP
	var got := f.parcel_clue()
	t.eq(got.get("level", ""), P06ParcelTrip.CLUE_SURVEY, "到调查：大致范围")
	t.eq(got.has("risk"), false, "调查不给附近风险")
	f.meta.commissions.rep["cartographers"] = Commissions.FINALE_REP
	# 相邻点手摆：一个精英、一个走过的战斗、其余随机 → 只算那一个精英
	var near := run.map.neighbors(node)
	for i in near.size():
		var nd := run.map.get_node(near[i])
		if nd.id == run.travel.current_id:
			continue
		nd.type = &"random"
	var marked := []
	for n in near:
		if n != run.travel.current_id and marked.size() < 2:
			marked.append(n)
	if marked.size() >= 1:
		run.map.get_node(marked[0]).type = &"elite"
	if marked.size() >= 2:
		run.map.get_node(marked[1]).type = &"battle"
		run.map.get_node(marked[1]).state = MapNode.State.VISITED
	var expect := {"battle": 0, "elite": 1 if marked.size() >= 1 else 0}
	var before := [f.meta.to_dict(), run.to_dict(), run.rng.to_dict() if run.rng != null else {}]
	got = f.parcel_clue()
	t.eq(got, {"level": P06ParcelTrip.CLUE_CASE, "node": node, "risk": expect}, "到结案：准确点 + 相邻没走过的战斗 / 精英数（随机、事件不算）")
	t.eq([f.meta.to_dict(), run.to_dict(), run.rng.to_dict() if run.rng != null else {}], before, "看线索：档和随机数都不动")
	for k in f.meta.map_parcels:
		f.meta.map_parcels[k]["event"] = "other_run"
	t.eq(f.parcel_clue(), {}, "局外那一包不是这一包：不给线索")
	Support.cleanup(PREFIX)
	f = _flow(c)
	_seed_parcel(t, f, c)
	f.meta.commissions.rep["cartographers"] = Commissions.FINALE_REP
	run = _go(f, c, 41)
	_at_parcel(run)
	t.eq(f.parcel_clue().get("level", ""), P06ParcelTrip.CLUE_CASE, "开之前有标记")
	t.eq(f.open_parcel(), "", "开启")
	t.eq(f.parcel_clue(), {}, "开了：标记清掉")
	Support.cleanup(PREFIX)


## 159 以前存下的包裹里可能还有打着捆的：开得了，成员换成这一局的编号，读档还对得上
static func run_old_bundle(t: TestCase) -> void:
	t.begin("CHK-1225-159 · 旧包裹里的一捆：开启后编号都是新的")
	var c := TestSupport.load_content()
	var f := _flow(c)
	_seed_parcel(t, f, c)
	var parcel := P06MapParcels.of(f.meta, c.chapter.id)
	var pile := ItemInstance.create(c.items.get_def(&"flint"))
	pile.state["bundle_members"] = [1, 2]
	pile.set_stack(3)
	(parcel["items"] as Array).append(P06MapParcels.entry_of("run-1-old", pile))
	f.meta.map_parcels[String(c.chapter.id)] = parcel
	var run := _go(f, c, 20)
	_at_parcel(run)
	t.eq(f.open_parcel(), "", "开了")
	var got: Array = run.parcel_box.items().filter(func(i: ItemInstance) -> bool: return i.state.has("bundle_members")) if run.parcel_box != null else []
	t.eq(got.size(), 1, "一捆")
	if got.size() == 1:
		var uids: Array = got[0].state["bundle_members"]
		t.check(uids.size() == 2 and not uids.has(1) and not uids.has(2) and uids[0] != uids[1], "成员是新编号")
		t.check(P06ParcelTrip.box_matches(run.parcel_box, parcel, c.items, run.parcel_trip[P06ParcelTrip.TX]["uids"]), "和局外那一包对得上")
