extends SceneTree
## NOTE-02 走一遍：告示栏上的新纸条 → 出征页的货捆 → 图上的返程路标 → 休息点留餐食 → 撤离确认 → 结算 → 铁匠铺两种报价 → 委托页换一张。
## 复制到 tools/ 下，用 xvfb-run godot -s 运行；图存在 user://note02/。局内用固定地图 rest_two_exits
const TF := preload("res://tests/ui/test_faction_specialty.gd")
const U := preload("res://tests/ui/test_note_02_ui.gd")
const N2 := preload("res://tests/run/test_note_02.gd")
const J := preload("res://tests/run/test_joint_01.gd")
const OUT := "user://note02/"
var game


class Quiet extends "res://tests/test_case.gd":
	pass


func _initialize() -> void:
	go.call_deferred()


func shot(label: String, wait: int = 40) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OUT + label + ".jpg", 0.85)
	print("图：", label)


func calm() -> void:
	var b = game._base
	for c in root.find_children("*", "CoachOverlay", true, false):
		for i in 6:
			if is_instance_valid(c) and not c.is_queued_for_deletion():
				c.next()
	if b.has_method("_drop_level_pick"):
		b._drop_level_pick()


## 营地里弹的介绍都点掉
func dismiss() -> void:
	for k in 12:
		await process_frame
		for b in root.find_children("*", "BaseButton", true, false):
			if is_instance_valid(b) and b.is_visible_in_tree() and "text" in b and (String(b.text) in ["知道了", "返回"]):
				b.pressed.emit()
				break


func states(flow: GameFlow) -> void:
	for nid in flow.meta.commissions.in_hand():
		print("  ", Names.of(Commissions.def(nid)), "：", flow.meta.commissions.state_of(nid))


func trip(flow: GameFlow, lose: bool) -> void:
	var setup = TF._setup(game)
	TF._bring(setup, &"dried_fruit")
	setup.show_page(1)
	await dismiss()
	if not lose:
		await shot("setup-parcel", 60)
	var run: RunState = TF._depart(Quiet.new(), game, setup)
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(1)
		TF.Support.skip_opening_pick(game.base(), run)
	await process_frame
	calm()
	var cm := CommissionModule.of(run)
	print("货捆在包里：", cm.holds_parcel(), "，路标：", cm.ways())
	if not lose:
		await shot("map-way", 60)
	run.travel.step_to(2)
	flow.resume()
	calm()
	if not lose:
		await shot("rest-option", 120)
	run.events.choose(U.rest_option(flow))
	print("留下餐食，还有：", run.board.items().map(func(i: ItemInstance) -> String: return Names.of(i.def)))
	if not lose:
		await shot("rest-left", 60)
	flow.resume()
	calm()
	var to := cm.exit_of(&"note_2") if not lose else 3
	run.wallet.earn(500, &"test")
	if lose:
		for it: ItemInstance in run.board.items():
			if SecondNotes.is_parcel(it):
				run.board.remove(it.uid)
	run.travel.step_to(to)
	flow.resume()
	calm()
	if not lose:
		await shot("extract", 60)
	print("撤离：", flow.extract())
	flow.resume()
	for i in 150:
		await process_frame
	for b in root.find_children("*", "BaseButton", true, false):     # 翻到第二页
		if b.is_visible_in_tree() and not b.disabled and "text" in b and String(b.text).contains("继续"):
			b.pressed.emit()
			break
	for i in 150:
		await process_frame
	for sc in root.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 100000
	await shot("result-lost" if lose else "result", 20)
	states(flow)


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = TF._game(root, {})
	var flow: GameFlow = game.flow
	J._open_all(flow.meta, 60)
	var book := flow.meta.commissions
	for g in ["alchemy", "canteen", "smithy"]:
		book.grants[g] = true
	U.hold(flow, ["legion", "cartographers", "greylamp"])
	var i := 3
	for fid in ["growers", "society", "pantheon"]:
		i += 1
		book.notes["note_%d" % i] = SecondNotes.note_of(fid, N2._orig(fid))
		book.pins[i - 4] = "note_%d" % i
	book.note_seq = i
	flow.show_meta()
	await process_frame
	var base = game.base()
	base.show_tab("commissions")
	base.commission_panel().show_sub("regular")
	await dismiss()
	await shot("board", 60)
	await trip(flow, false)
	for nid in book.ready():
		var before := book.rep_of(Commissions.def(nid).faction)
		var fid := Commissions.def(nid).faction
		flow.claim_commission(nid)
		print("【完成】声望 ", fid, " ", before, " → ", book.rep_of(fid))
	flow.finish_result()
	flow.store_all()
	for nid in [&"note_4", &"note_5", &"note_6"]:
		print("接 ", nid, "：", flow.take_commission(nid))
	book.rep["pantheon"] = 0
	base = game.base()
	base.show_tab("commissions")
	base.commission_panel().show_sub("regular")
	await dismiss()
	await shot("swap", 60)
	print("换：", flow.swap_commission(&"note_6"))
	states(flow)
	flow.smith_recipes = SmithRecipeDef.load_all()
	flow.meta.tech_levels["smithy"] = 3
	flow.derive_techs()
	base.show_tab("smithy")
	var p = base.smithy_panel()
	p.open_recipe(&"smith_shortsword")
	p.recipe_scroll().mode_key(StandardCraft.MODE_DUST).pressed.emit()
	p.recipe_scroll().mode_key(StandardCraft.MODE_REAL).pressed.emit()
	await shot("smithy", 30)
	states(flow)
	for nid in book.in_hand():
		Commissions.abandon(book, nid) if book.state_of(nid) == CommissionBook.TAKEN else Commissions.claim(flow.meta, Commissions.def(nid), flow.items)
	U.hold(flow, ["legion"])
	await trip(flow, true)
	quit()
