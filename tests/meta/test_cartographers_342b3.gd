## 342 B3 第一步：地图协会 —— 教程后第一次正式探索结算时来营地，首单《把路画回来》营地一步办完、+10、开材料倾向；
## 《两条回路》改给地图协会；三份后续剧情到 25。456（作者 12-05 / 12-07）：出征倾向删了，「倾向」开了 = 资源点上自己选搜哪一种
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const CS := preload("res://tests/run/test_character_setup.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "carto_342b3"
const REDRAW := &"cartographers_redraw"


static func _done(book: CommissionBook, ids: Array) -> void:
	for id in ids:
		book.entries[String(id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}


static func run_content(t: TestCase) -> void:
	t.begin("342 B3 · 地图协会：首单开材料倾向、+10、营地一步；《两条回路》+ 两份新剧情到 25，许可单要前两份")
	var f := Commissions.faction(&"cartographers")
	t.not_null(f, "有地图协会")
	if f == null:
		return
	t.eq(f.arrives, Commissions.ARRIVES_FIRST_RUN, "第一次正式探索结算时来")
	t.eq(Commissions.opener_of(&"bias").id, REDRAW, "材料倾向由《把路画回来》开")
	var d := Commissions.def(REDRAW)
	t.eq([d.reputation, d.stages[0].goal, d.stages[0].where], [10, &"camp_report", CommissionStage.CAMP], "首单 +10，营地办理")
	var all := Commissions.of_faction(&"cartographers")
	t.eq(all.slice(4).map(func(c: CommissionDef) -> String: return String(c.id)), ["cartographers_ridge", "cartographers_glades", "cartographers_tilted_chart", "cartographers_small_places"], "COMM-01 到 COMM-03、PAGES-03：后来四份排在许可单后面，不影响到 25")
	var chain := all.slice(0, 4)
	var total := 0
	for c in chain:
		total += Commissions.reputation_of(c)
	t.eq(total, 25, "四份加起来 25")
	t.eq(chain.map(func(c: CommissionDef) -> String: return String(c.id)), ["cartographers_redraw", "legion_two_routes", "cartographers_verify_vein", "cartographers_permit"], "顺序")
	t.eq(Commissions.def(&"cartographers_permit").requires, [&"legion_two_routes", &"cartographers_verify_vein"] as Array[StringName], "许可单要两份后续")
	t.eq(f.permit, &"cartographers_permit", "许可单")
	t.check(Commissions.of_faction(&"legion").all(func(c: CommissionDef) -> bool: return c.id != &"legion_two_routes"), "后勤部队不再有《两条回路》")


static func run_arrival(t: TestCase) -> void:
	t.begin("342 B3 · 来营地：教程章、没走出起点的不算；第一次正式探索结算后列出来、首单自动接上、办理后开倾向")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var book := f.meta.commissions
	t.check(not Commissions.listed_factions().any(func(x: FactionDef) -> bool: return x.id == &"cartographers"), "一开始不列")
	f.sync_commissions()
	t.eq(book.state_of(REDRAW), "", "还没来：首单接不上")
	t.check(not f.bias_open(), "倾向没开")
	var s := f.begin_direct(c.chapter, 11)
	t.not_null(s, "开局")
	if s == null:
		Support.cleanup(PREFIX)
		return
	s.fail(&"time_out")     # 没走出起点就败退
	f._settle_run()
	t.check(not book.arrived.has("cartographers"), "空跑：不来")
	f.result = null
	f._settled = false
	var s2 := f.begin_direct(c.chapter, 12)
	if s2.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s2.map.entry_ids[0])
	var moves := s2.travel.available_moves()
	t.check(not moves.is_empty() and s2.travel.step_to(moves[0]), "走了一步")
	s2.fail(&"time_out")
	f._settle_run()
	t.eq(int(book.arrived.get("cartographers", -1)), f.meta.runs, "走过一步再败退：来了，记第几局")
	t.check(Commissions.listed_factions().any(func(x: FactionDef) -> bool: return x.id == &"cartographers"), "列出来了")
	f.sync_commissions()
	t.eq(book.state_of(REDRAW), CommissionBook.TAKEN, "首单自动接上")
	t.eq(book.state_of(&"legion_two_routes"), "", "后续要熟面")
	var got := f.report_commission(REDRAW)
	t.check(bool(got["done"]), "营地办理：办成")
	t.eq(book.rep_of(&"cartographers"), 10, "+10 到熟面")
	t.check(f.bias_open(), "材料倾向开了")
	t.eq(book.state_of(&"legion_two_routes"), CommissionBook.TAKEN, "熟面：《两条回路》自动接上")
	t.eq(book.state_of(&"cartographers_verify_vein"), CommissionBook.TAKEN, "《核实矿脉》自动接上")
	var back := MetaState.from_dict(f.meta.to_dict(), c.items, GameFlow.load_meta_rules())
	t.check(back != null and back.commissions.arrived == book.arrived, "存档往返：到的那一局还在")
	Support.cleanup(PREFIX)


static func run_old_save(t: TestCase) -> void:
	t.begin("342 B3 · 老档：设施照开，但材料倾向也要办成首单；切片没有倾向")
	var f := W178._flow()
	t.check(f.facility_open(&"smithy"), "老档铁匠铺照开")
	t.check(not f.facility_open(&"bias"), "老档倾向没开")
	f.meta.commissions.grants["bias"] = true
	t.check(f.facility_open(&"bias"), "办成后开")
	f.profile = SliceProfile.SLICE
	t.check(not f.facility_open(&"bias"), "切片没有")
	W178._cleanup()


static func run_run_save(t: TestCase) -> void:
	t.begin("456（作者 12-05）· 出征不再挑倾向：倾向没开 = 资源点随机，开了 = 资源点上自己选；跟着存档；老档的 material_bias 读到就忽略")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var ch := f.characters_for(c.chapter)
	var s := f.begin(c.chapter, null, 3, [] as Array[int], ch[0] if not ch.is_empty() else null)
	t.check(s != null and not s.resource_pick and not s.events.resource_pick, "倾向没开：资源点随机")
	f.run = null
	f.meta.commissions.grants["bias"] = true
	s = f.begin(c.chapter, null, 4, [] as Array[int], ch[0] if not ch.is_empty() else null)
	if s == null:
		t.check(false, "开得了局")
		Support.cleanup(PREFIX)
		return
	t.check(s.resource_pick and s.events.resource_pick, "倾向开了：资源点上自己选")
	if not s.map.entry_ids.is_empty() and s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	var d := s.to_dict()
	t.check(not d.has("material_bias") and not d.has("spawn_bias"), "不再存出征倾向、出生点偏向")
	d["material_bias"] = "plant"
	var back := RunState.from_dict(d, c.chapter, c.items, c.enemies)
	t.check(back != null and back.resource_pick, "存档往返；老档带着倾向也读得回来")
	Support.cleanup(PREFIX)


static func run_vein_goal(t: TestCase) -> void:
	t.begin("342 B3 · 《核实矿脉》：只认矿点（到访目标的 search_kind）")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var book := f.meta.commissions
	book.arrived["cartographers"] = 1
	_done(book, [REDRAW])
	book.rep["cartographers"] = 10
	f.sync_commissions()
	var s := f.begin_direct(c.chapter, 21)
	var mod := CommissionModule.of(s)
	var mine: MapNode = null
	var plain: MapNode = null
	for nid in s.map.node_ids():
		var n := s.map.get_node(nid)
		if String(n.content.get("search_kind", "")) == "mine":
			mine = n
		elif n.type == &"search" and plain == null:
			plain = n
	t.check(mine != null and plain != null, "图上有矿点也有普通搜索点")
	if mine != null and plain != null:
		t.check(mod.on_visit(plain).filter(func(r: Dictionary) -> bool: return String(r["id"]) == "cartographers_verify_vein").is_empty(), "普通搜索点不算")
		t.check(not mod.on_visit(mine).filter(func(r: Dictionary) -> bool: return String(r["id"]) == "cartographers_verify_vein").is_empty(), "矿点算")
	Support.cleanup(PREFIX)


static func frame_prep_page(t: TestCase, root: Window) -> void:
	t.begin("456（作者 12-05）· 第三屏不再列材料倾向：开没开都不给；开了的那一局资源点上自己选")
	Support.cleanup("char")
	var game = load(CS.GAME).instantiate()
	game.save_path = CS.SAVE
	game.meta_path = CS.META
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.new_run()
	var setup = game.base()
	t.eq(setup.last_page(), 2, "第三页就是最后一页")
	var at := -1
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			at = i
	t.check(at >= 0, "列着自由模式")
	if at < 0:
		game.queue_free()
		Support.cleanup("char")
		return
	setup.show_page(2)
	setup.choose_chapter(at)
	setup._sync_preview()
	t.check(setup.find_child("BiasPicker", true, false) == null, "456：第三屏没有材料倾向那一列")
	t.check(setup.preview().biases.is_empty(), "出生点不再带偏向")
	flow.meta.commissions.grants["bias"] = true
	setup._preview_key = ""     # 同一张图重算（倾向刚开）
	setup._sync_preview()
	var entries: Array = setup.preview().entry_ids()
	if not entries.is_empty():
		setup.pick_spawn(int(entries[0]))
	t.check(Support.depart(setup), "出发")
	t.check(flow.run != null and flow.run.resource_pick, "倾向开了：这一局资源点上自己选")
	game.queue_free()
	Support.cleanup("char")
