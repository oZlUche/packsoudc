## 作者 2026-12-05：有委托能点【完成】时，跟苗圃一样挂「可完成」小图 ——「委托」导航键、左列装着它的子键（剧情 / 告示栏）、委托页里同名页签；
## 点掉就摘
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")


static func _mark(b: Button) -> TextureRect:
	return b.get_node_or_null("ReadyMark") as TextureRect if b != null else null


static func _on(b: Button) -> bool:
	var m := _mark(b)
	return m != null and m.visible and m.texture != null


static func _finishable(f: GameFlow) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in f.meta.commissions.entries:
		var d := Commissions.def(StringName(id))
		if d != null and Commissions.finishable(f.meta.commissions, d):
			out.append(StringName(id))
	return out


static func run_count(t: TestCase) -> void:
	t.begin("作者 12-05 · 能【完成】的计数：剧情 / 告示栏分开数；营地报到那一步算，办成等点的算，接着在外面办的不算")
	var book := CommissionBook.new()
	t.eq(Commissions.finishable_count(book), 0, "空册：0")
	book.entries["greylamp_unsigned_letter"] = {"state": CommissionBook.READY, "times": 0}
	t.eq(Commissions.finishable_count(book, 1), 1, "办成等点：剧情 1")
	t.eq(Commissions.finishable_count(book, 0), 0, "告示栏 0")
	book.entries["note_x"] = {"state": CommissionBook.READY, "times": 0}
	book.notes["note_x"] = {"faction": "legion", "goal": "defeat_enemies", "count": 2}
	t.eq(Commissions.finishable_count(book, 0), 1, "纸条办成：告示栏 1")
	t.eq(Commissions.finishable_count(book), 2, "合计 2")
	book.entries["greylamp_unsigned_letter"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": []}
	t.eq(Commissions.finishable_count(book, 1), 0, "接着、还在外面办：不算")


static func frame_marks(t: TestCase, root: Window) -> void:
	t.begin("作者 12-05 · 委托能【完成】：「委托」导航键 + 左列「剧情」子键 + 页里「剧情」页签挂「可完成」小图；都点了【完成】摘掉")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	Support.pass_tutorials(f)
	f.meta.commissions.arrived["growers"] = 1
	f.meta.commissions.arrived["cartographers"] = 1
	f.sync_commissions()
	t.check(Commissions.finishable(f.meta.commissions, Commissions.def(&"growers_first_bed")), "《第一片地》停在营地报到：能【完成】")
	var s: Control = W178._screen(f, root)
	s.show_tab("commissions")
	var tab := (s._tab_btns as Dictionary).get("commissions", null) as Button
	var story := (s._comm_sub_btns as Dictionary).get("commission_story", null) as Button
	var regular := (s._comm_sub_btns as Dictionary).get("commission_regular", null) as Button
	t.check(_on(tab), "「委托」导航键挂小图")
	t.eq(tab.tooltip_text if tab != null else "", UiText.t("commission.done_mark"), "悬停写「可完成」")
	t.check(_on(story), "左列「剧情」挂小图")
	t.check(regular == null or not _on(regular), "左列「告示栏」没有能完成的：不挂")
	var p = s.commission_panel()
	var in_story := (p._sub_btns as Dictionary).get("story", null) as Button if p != null else null
	t.check(_on(in_story), "页里「剧情」页签也挂")
	for _k in 30:     # 把能完成的都点掉（点完可能接上下一份营地报到的，接着点）
		var left := _finishable(f)
		if left.is_empty():
			break
		p.finish(left[0])
	s._refresh()
	t.eq(_finishable(f), [] as Array[StringName], "都点完了")
	t.check(not _on(tab), "点了【完成】：导航键摘掉")
	t.check(not _on(story), "左列「剧情」摘掉")
	s.queue_free()
	W178._cleanup()
