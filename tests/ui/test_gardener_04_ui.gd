## GARDENER-04 的界面：背包棋盘上菌袋下一格的三种预览、悬浮窗里的说明、地图上长格与寄生的提示
extends RefCounted

const U := preload("res://tests/ui/test_gardener_02_ui.gd")
const T := preload("res://tests/run/test_gardener_04.gd")


static func frame_board(t: TestCase, root: Window) -> void:
	t.begin("菌袋：背包棋盘画出下一格会怎样，走到新地方就提示")
	var game: Variant = U.open(root, {"fungus": 1, "parasite": 1, "spirit": 1})
	var m: Variant = game.base()
	var r: RunState = game.flow.run
	T._clear_board(r)
	m.close_gifts()
	var a := T._mother(r, Vector2i(0, 0))
	T._put(r, &"turnip", Vector2i(0, 0))
	m.close_gifts()
	m.toggle_bag()
	var view: Variant = m.bag_panel().board_view
	t.check(view.fungus_plans.is_valid(), "园丁的背包会画预览")
	t.eq(view.fungus_plans.call().map(func(p: Dictionary) -> StringName: return p["kind"]), [GardenerFungus.GROW], "前面空着：会长")
	view.queue_redraw()
	var tip := GardenerFungus.tip(r, a)
	t.check(tip.contains(Names.of(r.items.get_def(&"turnip"))) and tip.contains("60"), "悬浮窗写着伤害和是谁给的（%s）" % tip)
	m.toggle_bag()
	T._walk(r, 3)
	t.eq(FungusBag.is_fungus(a) and T._cells(a) == 5, true, "走三个新地方长了一格")
	var host := T._bag(r, &"bag_small", Vector2i(2, 1))
	t.eq(GardenerFungus.plans(r)[0]["kind"], GardenerFungus.HOST, "前面是普通包：会寄生")
	T._walk(r, 3)
	t.check(FungusBag.is_host(host), "再走三个，那只包变成菌袋")
	t.check(GardenerFungus.tip(r, host) != "", "寄生的包也有说明")
	U._done(game)


static func frame_spore_hover(t: TestCase, root: Window) -> void:
	t.begin("菌灵：停在悬浮窗里写着某一件的那一行，棋盘上亮出给它的那一件")
	var game: Variant = U.open(root, {"fungus": 1, "parasite": 1, "spirit": 1})
	var m: Variant = game.base()
	var r: RunState = game.flow.run
	T._clear_board(r)
	m.close_gifts()
	var a: ItemInstance = T._mother(r, Vector2i(0, 0))
	var seed_ := GardenerSeeds.make(r, &"turnip")
	t.check(r.board.try_add(seed_, true), "种子放得进 2×2 空菌袋")
	m.close_gifts()
	m.toggle_bag()
	var p: Variant = m.bag_panel()
	var view: Variant = p.board_view
	t.check(GardenerFungus.tip(r, a).contains("[url=spore:%d]" % seed_.uid), "悬浮窗那一行写着是这粒种子给的")
	p.tip._panel.body.meta_hover_started.emit("spore:%d" % seed_.uid)
	t.eq(view.spore_hot, seed_.uid, "停上去：棋盘亮出给它的那一件")
	p.tip.hide_tip()
	t.eq(view.spore_hot, -1, "窗被别的原因收掉：那一圈也灭")
	p.tip._panel.body.meta_hover_started.emit("spore:%d" % seed_.uid)
	t.eq(view.spore_hot, seed_.uid, "再停上去又亮")
	p.tip._panel.body.meta_hover_ended.emit("")
	t.eq(view.spore_hot, -1, "移开就灭")
	m.toggle_bag()
	U._done(game)
