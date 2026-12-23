extends SceneTree
## FACTION-01 走一遍：出征页的专精一条 → 随队工匠压材料 → 勘探员的方位 → 随行救护在休息点换路。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行；图存在 user://faction01/
const TF := preload("res://tests/ui/test_faction_specialty.gd")
const OUT := "user://faction01/"
var game
var setup


class Quiet extends "res://tests/test_case.gd":
	pass


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 14) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + label + ".png")
	print("图：", label)


func prepare(faction: StringName, pick: StringName = &"") -> void:
	setup = TF._setup(game)
	setup.open_bar(setup.BAR_SPECIALTY)
	print("选 %s %s：%s" % [faction, pick, setup.choose_specialty(faction, pick)])


func depart() -> RunState:
	var run: RunState = TF._depart(Quiet.new(), game, setup)
	await process_frame
	await process_frame
	calm()
	return run


func calm() -> void:
	var b = game._base
	for c in root.find_children("*", "CoachOverlay", true, false):
		for i in 6:
			if is_instance_valid(c) and not c.is_queued_for_deletion():
				c.next()
	if b.has_method("_drop_level_pick"):
		b._drop_level_pick()
	if b.has_method("notice_layer"):
		b.notice_layer().visible = false


func finish(ok: bool) -> void:
	TF._end(Quiet.new(), game, ok)


## 指针停到某件道具上（棋盘视图按格子找）
func hover(uid: int) -> void:
	for v in root.find_children("*", "InventoryView", true, false):
		if v.is_visible_in_tree() and v.container() != null and v.container().get_item(uid) != null:
			var at: Vector2 = v.get_global_transform_with_canvas() * v.item_rect(uid).get_center()
			root.warp_mouse(at)
			return
	print("没找到这件")


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = TF._game(root, {"legion": 10, "cartographers": 25, "greylamp": 25})
	var flow: GameFlow = game.flow
	setup = TF._setup(game)
	setup.open_bar(setup.BAR_SPECIALTY)
	await shot("setup-none", 40)
	setup.choose_specialty(&"legion")
	await shot("setup-legion", 30)
	var run: RunState = await depart()
	for it: ItemInstance in run.board.items():
		if not run.board.acts_as_bag(it.def) and not LoanCase.is_loan(it):
			run.board.remove(it.uid)
	var ores: Array[ItemInstance] = []
	for i in 3:
		var ore := ItemInstance.create(run.items.get_def(&"iron_ore"))
		run.board.try_add(ore, true)
		ores.append(ore)
	game._base.toggle_bag()
	await shot("legion-bag", 40)
	hover(ores[0].uid)
	await shot("legion-ore-tip", 60)
	var spec := SpecialtyModule.of(run)
	print("压：", (spec.actions(ores[0])[0]["run"] as Callable).call())
	await shot("legion-packed", 30)
	hover(TF._first(run, &"legion_toolbox").uid)
	await shot("legion-box-tip", 60)
	finish(true)
	await shot("legion-result", 60)
	flow.finish_result()
	prepare(&"cartographers", &"shop")
	await shot("setup-survey", 30)
	run = await depart()
	print("指：", SpecialtyModule.of(run).hints)
	await shot("survey-map", 60)
	finish(true)
	flow.finish_result()
	game.queue_free()     # 换一份干净的存档
	await process_frame
	game = TF._game(root, {"greylamp": 25})
	flow = game.flow
	prepare(&"greylamp")
	var food := TF._bring(setup, &"ration")
	print("带口粮：", food, " 棋盘：", setup.board.items().map(func(i: ItemInstance) -> String: return String(i.def.id)))
	setup._refresh()
	await shot("setup-rescue", 30)
	run = await depart()
	await shot("rescue-map", 40)
	var rest: int = run.map.node_ids().filter(func(i: int) -> bool: return run.map.get_node(i).type == &"rest")[0]
	run.travel.current_id = rest
	run.events.handle(run.map.get_node(rest))
	flow.resume()
	calm()
	await shot("rescue-rest", 90)
	var opts: Array = flow.event_defs[&"rest_default"].options
	for o in opts:
		for c in o.requires:
			if c is RescueReady and c.kind == &"extract":
				print("给出去：", run.events.choose(opts.find(o)))
	print("指：", SpecialtyModule.of(run).hints)
	quit()
