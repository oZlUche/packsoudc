## PAWN-01 界面：拖上押台就押、拖回来就赎；钱不够压暗、按钮灰着、拖不动；押着的不能上秤、不能叠；撤离框里提醒
extends RefCounted

const P := preload("res://tests/run/test_pawn_01.gd")


static func _open(f: GameFlow, root: Window) -> Control:
	var s := P.shop(f, 11)
	var screen = load("res://ui/game/shop_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": s.node, "session": s})
	screen.merchant_view().global_position = Vector2(40, 40)
	screen._inv.board_view.global_position = Vector2(900, 40)
	screen.pawn_view().global_position = Vector2(40, 700)
	return screen


static func _centre(view: InventoryView, cell: Vector2i) -> Vector2:
	return view.global_position + view.cell_origin_px(cell) + Vector2.ONE * view.cell_px * 0.5


static func frame_drag(t: TestCase, root: Window) -> void:
	t.begin("PAWN-01 · 界面：拖上去押，拖回来赎")
	var f := P.flow()
	var screen = _open(f, root)
	var s: ShopSession = screen._session
	var sword := P.give(f, &"shortsword")
	f.run.storage.remove(sword.uid)
	t.check(f.run.board.try_add(sword, true), "【构造】短剑在包里")
	var money := f.run.wallet.balance
	var mine: InventoryView = screen._inv.board_view
	var tray: InventoryView = screen.pawn_view()
	var drag: DragLayer = screen.drag_layer()
	var acts: Array = screen._pawn_actions(sword)
	t.eq([acts.size(), acts[0].coin], [1, PawnBoard.offer_of(s, sword)], "悬停有【押】和价钱")
	drag._on_grab_requested(mine, sword.uid, mine.cell_origin_px(sword.origin) + Vector2.ONE * 4.0)
	drag.drop_at(_centre(tray, Vector2i.ZERO))
	screen._flush_pawn()
	t.check(tray.inventory.has_item(sword.uid) and f.run.wallet.balance > money, "押了，钱到手")
	t.check(not screen._allow_drop(sword, s.board) and not screen._allow_craft(sword), "押着的不能上秤、不能叠")
	t.check(screen._allow_drop(sword, f.run.board), "赎得起就拖得回来")
	var had := f.run.wallet.balance
	f.run.wallet.spend(had, &"test")
	t.check(not screen.can_redeem(sword.uid) and not screen._allow_drop(sword, f.run.board), "钱不够：压暗、拖不回来")
	t.check(not (screen._redeem_actions(sword.uid)[0] as ItemActions.Action).enabled, "【赎回】灰着")
	f.run.wallet.earn(had, &"test")
	drag._on_grab_requested(tray, sword.uid, tray.cell_origin_px(sword.origin) + Vector2.ONE * 4.0)
	screen._flush_pawn()
	t.eq(f.run.wallet.balance, had, "拿在手上还没算钱")
	screen.leave()
	t.check(tray.inventory.has_item(sword.uid) and f.run.wallet.balance == had, "手上拿着就走：回押台，不收钱")
	screen.queue_free()
	P.Support.cleanup(P.PREFIX)


static func frame_no_bump(t: TestCase, root: Window) -> void:
	t.begin("PAWN-01 · 界面：押台上不顶替")
	var f := P.flow()
	var screen = _open(f, root)
	var a := P.give(f, &"shortsword")
	screen.pawn(a.uid)
	var b := P.give(f, &"shortsword")
	var tray: InventoryView = screen.pawn_view()
	t.check(tray.inventory.any_locked([a.uid]) and tray.inventory.place_displacing(b, a.origin, a.rotation) == null, "压着别的放不下")
	t.eq(screen.redeem(a.uid), "", "双击赎回")
	screen.queue_free()
	P.Support.cleanup(P.PREFIX)
