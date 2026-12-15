## P06-4 r2 接入二线 4B（docs/collaboration/推进/发布/P06-4.md#join-4b，acceptance#parcel-delivery）：
## 弹窗时记下的原请求原样交回，确认 / 重访先核存档槽，再交 [method P06ParcelOpen.decide]；OPEN 才由一线提交，RESTORE 只给看原容器，
## HOLD 暂缓，其余不动。两条交接路线：自然走到落点「暂不开启」→ 搜尽再开（对照先开再搜）；同一开包前存档分两路（零取撤离 /
## 拿一部分、存退再进返回原点再看）。另测旧窗口、连点、换档、换远征、当点不能操作、容器丢了。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Trip := preload("res://tests/run/test_p06_parcel_trip.gd")
const PREFIX := "p06_trip"


## 找一个能自然走到落点的种子（第一次在 A 失败已经生成包）：沿最短路真实 step_to，路上的战斗、事件、搜索照常结掉，到了停在搜索界面。
## 走不到的那一趟未开撤离（包原样留着）再换下一个种子
static func _natural(t: TestCase, f: GameFlow, c: TestSupport.Content, seeds: Array) -> RunState:
	for s in seeds:
		var run := Trip._go(f, c, s)
		var node := P06ParcelTrip.node_of(run)
		if node >= 0 and node != run.travel.current_id and Support.walk_to(f, node, GameFlow.Screen.SEARCH) and not run.is_over():
			t.eq(f.screen, GameFlow.Screen.SEARCH, "种子 %d：自然走到落点 %d，停在搜索界面" % [s, node])
			return run
		if not run.is_over():
			Trip._extract(f, run)
		else:
			f.finish_result()
	return null


static func _box_count(run: RunState) -> int:
	return P06ParcelTrip.box_count(run.parcel_box)


static func run_route_search(t: TestCase) -> void:
	t.begin("4B 接线 · 路线一：自然走到落点，「暂不开启」不动；搜尽再开，普通搜索与包裹独立；对照先开再搜，搜索次数照旧")
	var c = NodeScreens._content()
	for order in ["search_first", "open_first"]:
		var f := Trip._flow(c)
		var parcel := Trip._seed_parcel(t, f, c)
		var run := _natural(t, f, c, range(70, 110))
		t.not_null(run, "%s：找到能自然走到的一趟" % order)
		if run == null:
			Support.cleanup(PREFIX)
			continue
		var search := run.events.current_search
		t.not_null(search, "%s：落点是普通搜索点，搜索界面开着" % order)
		f.hide_overlay()
		t.eq(f.screen, GameFlow.Screen.MAP, "%s：收起回地图" % order)
		t.check(f.parcel_visible(), "%s：露出「开启遗失包裹」（%s）" % [order, f.parcel_open_why()])
		var req := f.parcel_request(P06ParcelOpen.CONFIRM)     # 确认框弹出那一刻
		var before := [f.meta.to_dict(), run.to_dict()]
		# 「暂不开启」：界面关掉，什么都不交
		t.eq([f.meta.to_dict(), run.to_dict()], before, "%s：弹出确认、暂不开启都不动" % order)
		var total := search.max_total() if search != null else 0
		if order == "search_first":
			while search != null and search.can_search():
				search.search()
			t.check(search.searches_done >= 1 and not search.can_search(), "搜到不能再搜（%d / %d 次；遇敌会提前收）" % [search.searches_done, total])
			Support.settle(f)     # 搜完收下、离开这一点的界面，回地图
			t.eq(f.screen, GameFlow.Screen.MAP, "回到地图")
			t.eq(f.open_parcel(req), "", "搜尽后照样能开（原请求）")
		else:
			var done := search.searches_done if search != null else -1
			t.eq(f.open_parcel(req), "", "先开")
			t.eq(String(f.last_parcel_decision["action"]), P06ParcelOpen.OPEN, "4B 判首次开启")
			f.hide_overlay()
			t.check(search != null and search.can_search() and search.searches_done == done, "开了包，普通搜索一次没少（已搜 %d / %d）" % [done, total])
			while search != null and search.can_search():
				search.search()
			t.check(search.searches_done > done, "开包后照样接着搜（%d → %d 次）" % [done, search.searches_done])
		t.eq(_box_count(run), P06MapParcels.count_of(parcel), "%s：容器件数和包一样" % order)
		t.check(not f.meta.map_parcels.has(String(c.chapter.id)), "%s：局外的包取走" % order)
		t.eq(f.parcel_clue(), {}, "%s：开了以后没有协会线索" % order)
		Support.cleanup(PREFIX)


static func run_stale(t: TestCase) -> void:
	t.begin("4B 接线 · 旧窗口、换档、换远征、不在当点、当点不能操作：不开、包与局内都原样；连点第二下只给看同一个容器")
	var c = NodeScreens._content()
	var f := Trip._flow(c)
	var parcel := Trip._seed_parcel(t, f, c)
	var run := Trip._go(f, c, 60)
	var at := Trip._at_parcel(run)
	var req := f.parcel_request(P06ParcelOpen.CONFIRM)
	var snap := func() -> Array: return [f.meta.to_dict(), run.to_dict()]
	var before: Array = snap.call()
	var cases := {
		"换档": func(r: Dictionary) -> void: r[P06ParcelTrip.SLOT] = f.settings.save_slot + 1,
		"别的远征": func(r: Dictionary) -> void: r[P06ParcelOpen.RUN] = String(run.run_id) + "x",
		"别的图": func(r: Dictionary) -> void: r[P06ParcelOpen.MAP] = "other_map",
		"别的包": func(r: Dictionary) -> void: r[P06ParcelOpen.EVENT] = "old_event",
		"别的点": func(r: Dictionary) -> void: r[P06ParcelOpen.NODE] = at.id + 1000,
	}
	for name in cases:
		var r := req.duplicate(true)
		(cases[name] as Callable).call(r)
		t.eq(f.open_parcel(r), P06ParcelTrip.WHY_STALE, "%s：旧请求不开" % name)
		t.eq(UiText.t(P06ParcelTrip.text_key(P06ParcelTrip.WHY_STALE)), UiText.t("parcel.stale"), "%s：提示「包裹状态已变化」" % name)
	t.eq(snap.call(), before, "以上都不动")
	f.screen = GameFlow.Screen.BATTLE
	t.eq(f.open_parcel(req), P06ParcelTrip.WHY_STALE, "战斗中：不开")
	t.eq(String(f.last_parcel_decision["reason"]), P06ParcelOpen.NOT_OPERABLE, "4B：当点不能操作")
	f.screen = GameFlow.Screen.MAP
	run.events.pending_battle = {"node": at.id}
	t.eq(f.open_parcel(req), P06ParcelTrip.WHY_STALE, "有一场等着开打：不开")
	run.events.pending_battle = {}
	t.eq(snap.call(), before, "也都不动")
	t.eq(P06MapParcels.of(f.meta, c.chapter.id), parcel, "包原样")
	t.eq(f.open_parcel(req), "", "原请求：开了")
	var box := run.parcel_box
	t.eq(f.open_parcel(req), P06ParcelTrip.WHY_STALE, "连点第二下（容器已经开着）：不再开")
	t.check(run.parcel_box == box and _box_count(run) == P06MapParcels.count_of(parcel), "没有第二份")
	f.hide_overlay()
	t.eq(f.open_parcel(req), "", "收起后再用同一个请求：给看")
	t.eq(String(f.last_parcel_decision["action"]), P06ParcelOpen.RESTORE, "4B：已开，同一个容器")
	t.check(run.parcel_box == box and _box_count(run) == P06MapParcels.count_of(parcel), "还是没有第二份")
	t.eq(String(run.parcel_trip.get(P06ParcelTrip.BOX, "")), P06ParcelOpen.container_of(run.run_id, String(c.chapter.id), String(parcel["event"])), "凭据：容器编号随局内档")
	Support.cleanup(PREFIX)


static func run_held(t: TestCase) -> void:
	t.begin("4B 接线 · 凭据在、容器没了：暂缓，不重建、不从历史补；提示「正在核对包裹」")
	var c = NodeScreens._content()
	var f := Trip._flow(c)
	Trip._seed_parcel(t, f, c)
	var run := Trip._go(f, c, 61)
	Trip._at_parcel(run)
	t.eq(f.open_parcel(), "", "开了")
	f.hide_overlay()
	var view := f.parcel_request(P06ParcelOpen.VIEW)
	run.parcel_box = null
	t.check(not f.open_parcel_box(view), "容器没了：不给看")
	t.eq(f.open_parcel(f.parcel_request(P06ParcelOpen.CONFIRM)), P06ParcelTrip.WHY_HELD, "再点开启：暂缓")
	t.eq(String(f.last_parcel_decision["reason"]), P06ParcelOpen.CONTAINER_MISSING, "4B：容器缺失")
	t.eq(UiText.t(P06ParcelTrip.text_key(P06ParcelTrip.WHY_HELD)), UiText.t("parcel.checking"), "提示「正在核对包裹」")
	t.check(run.parcel_box == null and not f.meta.map_parcels.has(String(c.chapter.id)), "没有补发")
	Support.cleanup(PREFIX)


static func run_route_branch(t: TestCase) -> void:
	t.begin("4B 接线 · 路线二：同一开包前存档分两路 —— 满包确认零取撤离 / 拿一部分、存退从盘上继续、回原点再看余量，再败只有拿出来的进新包")
	var c = NodeScreens._content()
	var f := Trip._flow(c, true)
	var parcel := Trip._seed_parcel(t, f, c)
	var run := Trip._go(f, c, 62)
	Trip._at_parcel(run)
	t.check(f.save(), "开包前存档")
	var run_disk := FileAccess.get_file_as_string(f.save_path)
	var meta_disk := FileAccess.get_file_as_string(f.meta_path)
	var count := P06MapParcels.count_of(parcel)
	# 一：塞满背包再开，零取撤离
	var bag: GridInventory = run.board
	var filler: ItemDef = Trip.Protection._small(c)
	var stuffed := 0
	while stuffed < 200 and bag.try_add(ItemInstance.create(filler, 0), true):
		stuffed += 1
	t.check(stuffed > 0, "背包塞满（%d 件）" % stuffed)
	t.eq(f.open_parcel(f.parcel_request()), "", "满包也能开")
	t.eq(_box_count(run), count, "容器装着全部 %d 件，没挤背包" % count)
	var r1 := Trip._extract(f, run)
	t.check(r1 != null and r1.is_extracted() and not f.meta.map_parcels.has(String(c.chapter.id)), "零取撤离：包没了，容器余物不进下一包")
	# 二：回到同一开包前存档
	var fa := FileAccess.open(f.save_path, FileAccess.WRITE)
	fa.store_string(run_disk)
	fa.close()
	fa = FileAccess.open(f.meta_path, FileAccess.WRITE)
	fa.store_string(meta_disk)
	fa.close()
	var f2 := Trip._flow(c, true)
	t.check(f2.continue_run(), "从开包前存档继续")
	var run2 := f2.run
	var back := P06MapParcels.of(f2.meta, c.chapter.id)
	t.check(String(back.get("event", "")) == String(parcel["event"]) and P06ParcelTrip.keys_of(back) == P06ParcelTrip.keys_of(parcel), "包还在（同一包、同样的键）")
	t.eq(f2.open_parcel(f2.parcel_request()), "", "开")
	var taken: ItemInstance = run2.parcel_box.items()[0]
	var took := taken.stack_count()
	t.check(InventoryService.transfer_auto(run2.parcel_box, taken.uid, run2.storage), "拿一件到地上")
	t.check(f2.save(), "存")
	var f3 := Trip._flow(c, true)
	t.check(f3.continue_run(), "退出再进：从盘上继续")
	var run3 := f3.run
	t.eq(_box_count(run3), count - took, "容器余量 %d" % (count - took))
	f3.hide_overlay()
	t.check(f3.open_parcel_box(f3.parcel_request(P06ParcelOpen.VIEW)), "站在原点：4B 判 RESTORE，给看余量")
	t.eq(String(f3.last_parcel_decision["action"]), P06ParcelOpen.RESTORE, "4B：同一个容器")
	t.check(not f3.meta.map_parcels.has(String(c.chapter.id)), "局外没有包")
	var r3 := Trip._fail(f3, run3)
	t.check(r3 != null, "再败")
	var keys: Array = (P06MapParcels.of(f3.meta, c.chapter.id).get("items", []) as Array).map(func(e: Dictionary) -> String: return String(e["key"]))
	t.check(keys.size() >= 1 and keys.size() <= 1 + stuffed, "新包只来自这趟实际损失")
	for inst in run3.parcel_box.items():
		t.check(not keys.has(P06MapParcels.key_of(r3.run_id, (inst as ItemInstance).uid)), "容器里没拿的 %s 不在新包" % (inst as ItemInstance).def.id)
	Support.cleanup(PREFIX)
