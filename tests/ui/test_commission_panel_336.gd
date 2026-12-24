## 336 W1：基地「委托」页 —— 左列三方的键、右边任务卡；按「接下」接单、卡上换成「暂缓」「放弃」；字都在羊皮纸条上不裸；
## 结算屏的委托段落写一句
extends RefCounted

const W1 := preload("res://tests/run/test_commissions_w1_336.gd")

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")
const ResultScreenScript := preload("res://ui/game/result_screen.gd")


static func _keys_text(n: Node, out: Array[String]) -> Array[String]:
	if n is Button:
		out.append((n as Button).text)
	for c in n.get_children():
		_keys_text(c, out)
	return out


static func frame_commission_tab(t: TestCase, root: Window) -> void:
	t.begin("336 W1 · 委托页：三方剧情单一起钉在板上；有《两条回路》（342 B3：地图协会的）的卡（342 B2：自动接上、不能暂缓放弃）；字不裸")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	W1.unlock(f.meta.commissions)     # 342 B2：原型单前面的剧情记成办成
	t.check(f.commissions_visible(), "没有教程章：委托页露出来")
	var s: Control = W178._screen(f, root)
	t.check((s._tab_btns as Dictionary).has("commissions"), "有「委托」页签")
	s.show_tab("commissions")
	s._commission_guide()
	t.eq(f.meta.flag(&"guide_commission_story"), 1, "剧情委托首次打开标记说明")
	var p = s.commission_panel()
	t.not_null(p, "委托页建好了")
	if p == null:
		s.queue_free()
		W178._cleanup()
		return
	t.not_null(p.find_child("StoryGrid", true, false), "342 B2 A 告示板：三方剧情单一起钉在板上（不再有阵营键）")
	t.check(p.find_child("Card_greylamp_unsigned_letter", true, false) != null and p.find_child("Card_society_copy_recipe", true, false) != null, "几方的剧情单都在这一页")
	p.show_faction(&"legion")
	var card: Node = p.find_child("Card_legion_two_routes", true, false)
	t.not_null(card, "地图协会页有《两条回路》")
	t.eq(f.meta.commissions.state_of(&"legion_two_routes"), CommissionBook.TAKEN, "342 B2：剧情进基地就自动接上")
	var keys := _keys_text(card, [] as Array[String]) if card != null else [] as Array[String]
	t.check(not keys.has(UiText.t("commission.pause")) and not keys.has(UiText.t("commission.abandon")), "342 B2：剧情卡没有「暂缓」「放弃」")
	p.show_faction(&"society")
	var take: Button = p.find_child("Take_society_copy_recipe", true, false) as Button
	t.check(take != null and take.disabled, "配方实验没选配方：「接下」灰着")
	t.eq(Bare.audit(p, "commission336"), [] as Array[String], "字不裸")
	var open_card := p.find_child("Card_society_copy_recipe", true, false) as Control
	var taken_card := p.find_child("Card_legion_two_routes", true, false) as Control
	t.check(open_card != null and taken_card != null and open_card.self_modulate != taken_card.self_modulate, "作者 2026-12-03：没接的和接着的纸色不同")
	var key_row := open_card.find_child("Keys", true, false) as Control if open_card != null else null
	var foot: Control = key_row.get_parent() if key_row != null else null
	t.check(foot != null and foot.get_index() == foot.get_parent().get_child_count() - 1 and foot.get_parent().get_child(foot.get_index() - 1).name == "Push" and foot.find_child("Reward", true, false) != null, "作者 2026-12-03：键在纸条最下面，上面一块撑开的空；报酬在键左边")
	var grid: Node = p.find_child("StoryGrid", true, false)
	var ranks: Array = []
	for c in grid.get_children():
		ranks.append(int(p.status_of(Commissions.def(StringName(String(c.name).trim_prefix("Pinned_Card_"))))))
	var sorted_ranks := ranks.duplicate()
	sorted_ranks.sort()
	t.eq(ranks, sorted_ranks, "作者 2026-12-03：能完成的在前、接着的其次、没接的最后")
	s.queue_free()
	W178._cleanup()


static func frame_result_section(t: TestCase, _root: Window) -> void:
	t.begin("336 W1 · 结算屏：这一局委托有动静就多一段，写谁办成了、还差几处；没动静不加")
	var m := MetaState.new()
	t.is_null(ResultScreenScript.commission_panel({}, m), "没动静：不加段落")
	m.commissions.entries["greylamp_unsigned_letter"] = {"state": CommissionBook.DONE, "times": 1}
	var done_got := {"tracked": [{"id": "greylamp_unsigned_letter", "stage": 0}], "rows": [{"id": "greylamp_unsigned_letter", "stage": 0, "key": "1/uid:3"}]}
	t.eq(ResultScreenScript.commission_rows(done_got, m).size(), 0, "作者 12-04：已结案的不另写「办成」")
	var idle := {"tracked": [{"id": "greylamp_unsigned_letter", "stage": 0}], "rows": []}
	m.commissions.entries["greylamp_unsigned_letter"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": []}
	t.eq(ResultScreenScript.commission_rows(idle, m).size(), 0, "作者 12-04：这一局没进展的不列")
	m.commissions.entries["greylamp_unsigned_letter"] = {"state": CommissionBook.READY, "times": 0}
	var got := {"tracked": [{"id": "greylamp_unsigned_letter", "stage": 0}], "rows": [{"id": "greylamp_unsigned_letter", "stage": 0, "key": "1/uid:3"}]}
	var rows: Array[Dictionary] = ResultScreenScript.commission_rows(got, m)
	t.eq(rows.size(), 1, "一单一条")
	t.eq(String(rows[0]["state"]) if not rows.is_empty() else "", "ready", "办成了等点【完成】")
	var box: VBoxContainer = ResultScreenScript.commission_panel(got, m)
	t.not_null(box, "有段落")
	if box != null:
		t.not_null(box.find_child("Row_greylamp_unsigned_letter", true, false), "一单一行")
		var nm := box.find_child("Row_greylamp_unsigned_letter", true, false).get_child(1) as Label
		t.check(nm.autowrap_mode != TextServer.AUTOWRAP_OFF and nm.tooltip_text == "", "测试 v10.72：长名字折行写全，不截省略号、不用引擎自带提示")
		var sheet := ResultScreenScript.side_sheet(null, ScoreRules.load_rules(), 0, "", got, m)
		t.eq(Bare.audit(sheet, "result336"), [] as Array[String], "字不裸")
		var sb := sheet.get_theme_stylebox("panel") as StyleBoxTexture
		t.check(sb != null and sb.texture == UiTheme.art_cached("inset"), "作者 12-04 选 D：底是刻进石板的凹槽")
		var stamp := sheet.find_child("Stamp", true, false)
		t.check(stamp != null and (stamp.get_child(0) as Label).text == UiText.t("result.com_ready"), "盖「已完成」章")
		sheet.free()
		box.free()


static func run_single_stage(t: TestCase) -> void:
	t.begin("作者 12-04：每份委托只有一件事 —— 写好的委托都只有一步（要多步就拆成连环委托）")
	var multi: Array[String] = []
	var dir := "res://data/authoring/commissions/"
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + f))
		if d is Dictionary and ((d as Dictionary).get("stages", []) as Array).size() != 1:
			multi.append(f)
	t.eq(multi, [] as Array[String], "都只有一步")
