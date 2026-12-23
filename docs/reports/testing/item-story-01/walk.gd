extends SceneTree
## ITEM-STORY-01 走一遍：真实开局 → 走路、打架、搜索、合成 → 撤离 → 营地仓库固定悬浮窗 → 带同一把再走一局战败托付。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行；图存在 user://story/
const LS := preload("res://tests/ui/test_live_star_09.gd")
const Support := preload("res://tests/run/flow_support.gd")
const OUT := "user://story/"


func _initialize() -> void:
	go.call_deferred()


func shot(label: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print("shot ", label)


func settle_picks(run: RunState) -> void:
	var lv := LevelModule.of(run)
	for i in 30:
		if lv.pending() > 0:
			lv.pick(0)


func tell(inst: ItemInstance) -> void:
	print("  %s：%s" % [Names.of(inst.def), " / ".join(ItemTooltip.story_lines(inst))])


## 只留背包，放一件自带的武器
func bare(run: RunState) -> void:
	for raw in run.board.items().duplicate():
		if not run.board.acts_as_bag(raw.def):
			run.board.remove(raw.uid)
	for i in 6:
		run.board.try_add(ItemInstance.create(run.items.get_def(&"bag_leather")), true)


## 真的走到各个点上；搜索点搜完，把翻出来的装备收进背包
func roam(flow: GameFlow, want: int) -> void:
	var run := flow.run
	for step in 60:
		if run.is_over() or run.item_story.size() >= want and run.item_sources.values().any(func(r): return r.source == "search" and ItemStory.tracks(run.items.get_def(StringName(r.def)))):
			return
		var next := -1
		for id: int in run.travel.available_moves():
			var n := run.map.get_node(id)
			if n.type in [&"core", &"extract"]:
				continue
			if next < 0 or not run.travel.arrivals.has(id):
				next = id
		if next < 0 or not flow.step_to(next):
			return
		for guard in 30:
			settle_picks(run)
			if flow.run != run or run.is_over() or not GameFlow.is_overlay(flow.screen):
				break
			if flow.screen == GameFlow.Screen.SEARCH and run.events.current_search != null:
				var ss := run.events.current_search
				while ss.can_search():
					ss.search()
			Support.settle_one(flow)
		for raw in run.storage.items().duplicate():
			if ItemStory.tracks(raw.def):
				run.storage.remove(raw.uid)
				if not run.board.try_add(raw, true):
					run.storage.admit(raw)


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var game = LS._game(root)
	var flow: GameFlow = game.flow
	flow.player_baseline = CombatantBaseline.with_hp(3000)
	var ch: ChapterDef = flow.chapters.filter(func(c: ChapterDef) -> bool: return c.id == &"free_mode")[0]
	var run := flow.begin(ch, null, 11)
	flow.pick_spawn(run.map.entry_ids[0])
	settle_picks(run)
	bare(run)
	var blade := ItemInstance.create(run.items.get_def(&"longsword"))
	run.board.try_add(blade, true)
	run.record_source(blade, "warehouse")
	roam(flow, 2)
	# 路上没翻出装备就在脚下开一处真的搜索点接着翻
	for tries in 12:
		if run.item_sources.values().any(func(r): return r.source == "search" and ItemStory.tracks(run.items.get_def(StringName(r.def)))):
			break
		var node := MapNode.new()
		node.id = 900 + tries
		node.type = &"search"
		run.events._open_search(node)
		var ss := run.events.current_search
		while ss != null and ss.can_search():
			ss.search()
		if ss != null:
			ss.leave()
		for guard in 10:
			if GameFlow.is_overlay(flow.screen):
				Support.settle_one(flow)
	# 真的合一件：第一张产物是装备、两样料都摆得下的配方
	var craft := CraftingModule.of(run)
	for r: RecipeDef in flow.recipes:
		if not ItemStory.tracks(run.items.get_def(r.output)) or r.inputs.size() != 2:
			continue
		var a := ItemInstance.create(run.items.get_def(r.inputs[0]))
		var b := ItemInstance.create(run.items.get_def(r.inputs[1]))
		if not run.board.try_add(a, true) or not run.board.try_add(b, true):
			run.board.remove(a.uid)
			continue
		var made := craft.fuse(a.uid, b.uid)
		print("合成 ", r.output, " ", made["ok"])
		if made["ok"]:
			break
		run.board.remove(a.uid)
		run.board.remove(b.uid)
	for raw in run.storage.items().duplicate():
		if ItemStory.tracks(raw.def):
			run.storage.remove(raw.uid)
			if not run.board.try_add(raw, true):
				run.storage.admit(raw)
	print("走了 %d 个点，打赢 %d 场" % [run.travel.arrivals.size(), int(run.tally["battles_won"])])
	var size_before := RunSave.to_text(run).length()
	var keep := run.item_story
	run.item_story = {}
	print("局内存档 %d 字节，其中刻痕 %d 字节（%d 件）" % [size_before, size_before - RunSave.to_text(run).length(), keep.size()])
	run.item_story = keep
	print("撤离：", run.force_extract())
	for i in 40:
		await process_frame
		if flow.result != null:
			break
	if flow.result == null:
		flow._settle_run()
	print("带回来的装备：")
	for inst in flow.result.carried:
		if ItemStory.tracks(inst.def):
			tell(inst)
	var with := MetaSave.to_text(flow.meta).length()
	var stories := {}
	for inst in flow.meta.board.items():
		if inst.state.has(ItemStory.KEY):
			stories[inst] = inst.state[ItemStory.KEY]
			inst.state.erase(ItemStory.KEY)
	var without := MetaSave.to_text(flow.meta).length()
	for inst in stories:
		inst.state[ItemStory.KEY] = stories[inst]
	print("营地存档 %d 字节，不带刻痕 %d；%d 件多 %d 字节，平均一件 %d" % [with, without, stories.size(), with - without, floori(float(with - without) / maxi(1, stories.size()))])
	# 进仓库：和玩家在置入页点「全部置入」同一个容器
	for inst in flow.meta.board.items().duplicate():
		if not inst.def.is_bag:
			flow.meta.board.remove(inst.uid)
			flow.meta.warehouse.try_add(inst, true)
	flow._go(GameFlow.Screen.META, {"result": flow.result})
	for i in 10:
		await process_frame
	var camp = game.base()
	camp.show_tab("warehouse")
	for i in 10:
		await process_frame
	var pick: ItemInstance = null
	for raw in flow.meta.warehouse.pages[0].items():
		if ItemStory.of(raw).size() == 4 or pick == null and ItemStory.tracks(raw.def):
			pick = raw
	if pick == null:
		print("仓库第一页没有装备")
		quit()
		return
	var view = camp.shelf().view
	var tip := HoverTip.ensure_for(view)
	# 真的把鼠标停上去：先是普通悬浮窗，停够时间自己固定
	var at: Vector2 = view.get_global_transform_with_canvas() * view.item_rect(pick.uid).get_center()
	root.warp_mouse(at)
	for i in 30:
		await process_frame
		if tip._panel.visible:
			break
	if not tip._panel.visible:
		tip._show_for(view, pick.uid, pick, view.item_rect(pick.uid).get_center())
	await shot("1-hover")
	print("没固定时窗里有刻痕：", tip._panel.story_body.visible)
	var t0 := Time.get_ticks_msec()
	while not tip._panel.pinned and Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	print("停着自己固定：", tip._panel.pinned)
	if not tip._panel.pinned:
		tip.pin(tip._panel)
	await shot("2-pinned")
	print("固定后窗里写着：", Glossary.strip_bbcode(tip._panel.story_body.text).replace("\n", " / "))
	quit()
