## QA-Recovery-Hints（修复线；作者 12-15「实际生成后再提示」「不把游戏内部流程暴露给玩家」；措辞按 P06-4 玩家提示表，Codex 12-15 裁定）：
## 出发页只说原章、物品与还可寻找几次；同章出发确定没有可寻地点时不出线索、不出标记，地图可操作后轻提示一次（只这一次出发、不重播）；
## 本趟真有线索、已是最后一次、还没拿到才接上最后机会的后果。
extends RefCounted

const R := preload("res://tests/run/test_p06_recovery.gd")
const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


static func _pos(run: RunState) -> Dictionary:
	var pos := {}
	for id in run.map.node_ids():
		pos[id] = Vector2(float(id % 5), floorf(float(id) / 5.0))
	return pos


## 合法的「余一次」：三次机会已扣两趟（两条不同的远征编号）
static func _last(f: GameFlow) -> void:
	f.meta.lost_pack["remaining"] = 1
	f.meta.lost_pack["charged_runs"] = ["run-qa-1", "run-qa-2"]


static func _reload(c, f: GameFlow) -> GameFlow:
	f.save()
	var g := Support.flow(c, R.PREFIX, 10000.0, null, true)
	g.settings.p06_entrust = true
	g.lost_pack_rules = f.lost_pack_rules
	return g if g.continue_run() else null


static func _lines(f: GameFlow) -> PackedStringArray:
	return P06Recovery.map_hint_lines(f.meta, f.run, f.items, _pos(f.run), P06Recovery.HINT_BASE)


static func _home(f: GameFlow) -> void:
	f.run.force_extract()
	f.resume()
	f.finish_result()


static func run_last_try(t: TestCase) -> void:
	t.begin("QA-Recovery-Hints：余一次 —— 出发页只说本章、还可寻找 1 次；没有可寻地点：不扣、无线索，轻提示一次（再取、读档不重播）；下趟真放下、余零、没拿到才说最后机会；读档不重扣，拿走消标")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var name_ := Names.of(l["def"] as ItemDef)
	_last(f)
	var note := P06Recovery.departure_note(f.meta, c.chapter, c.items)
	t.eq(note, UiText.t("lost_pack.depart") % [name_, 1], "出发页：本章、还可寻找 1 次")
	t.check(note.contains("还可寻找 1 次"), "出发页（中）保留数字")
	for bad in ["本趟", "到期", "最后", "线索", "放", "扣"]:
		t.check(not note.contains(bad), "出发页（中）不说「%s」" % bad)
	UiText.lang = "en"
	var en := P06Recovery.departure_note(f.meta, c.chapter, c.items)
	t.check(en.contains("Searches left: 1"), "出发页（英）：Searches left: 1")
	for bad in ["Last chance", "this trip", "placed", "for good"]:
		t.check(not en.contains(bad), "出发页（英）不说「%s」" % bad)
	UiText.lang = "zh"
	var danger: Variant = f.meta.lost_pack["danger"]
	f.meta.lost_pack["danger"] = 99     # 这一趟图上没有合适的点
	var run := R._again(c, f)
	t.eq([f.last_recovery, R._status(f), P06Recovery.placed_node(run)], ["no_location", ["waiting", 1], -1], "没有可寻地点：不扣，还是余一次")
	t.eq(_lines(f), PackedStringArray(), "没有线索、没有标记")
	t.check(f.no_sign_pending, "等地图可操作后轻提示")
	t.eq(f.take_no_sign(), UiText.t("lost_pack.no_sign") % [name_, 1], "轻提示：这趟没有X的线索。仍可寻找 1 次。")
	t.eq(f.take_no_sign(), "", "只给一次")
	UiText.lang = "en"
	t.check((UiText.t("lost_pack.no_sign") % [name_, 1]).contains("Searches left: 1"), "英文同一层意思")
	UiText.lang = "zh"
	var g := _reload(c, f)
	t.not_null(g, "读档")
	if g == null:
		Support.cleanup(R.PREFIX)
		return
	t.eq([R._status(g), P06Recovery.placed_node(g.run), _lines(g), g.take_no_sign()], [["waiting", 1], -1, PackedStringArray(), ""], "读档：还是余一次、无线索、不重播轻提示")
	_home(g)
	t.eq(R._status(g), ["waiting", 1], "撤离离章：还是余一次")
	t.eq(P06Recovery.departure_note(g.meta, c.chapter, c.items), UiText.t("lost_pack.depart") % [name_, 1], "下次出发前：还可寻找 1 次")
	g.meta.lost_pack["danger"] = danger     # 下一趟有地方放
	var run2 := R._again(c, g)
	var at := P06Recovery.placed_node(run2)
	t.check(at >= 0, "下一趟放下了")
	t.eq([g.last_recovery, R._status(g), g.no_sign_pending], ["placed", ["active", 0], false], "放下才扣：余零；不串用上一趟的轻提示")
	var lines := _lines(g)
	t.check(lines.size() >= 2 and String(lines[lines.size() - 1]) == UiText.t("lost_pack.hint_last"), "真有线索、最后一次、没拿到：线索之后接最后机会")
	t.check(UiText.t("lost_pack.hint_last").contains("最后一次机会") and UiText.t("lost_pack.hint_last").contains("离开本章前没拿到"), "最后机会（中）：后果只说这一件")
	UiText.lang = "en"
	var last_en := _lines(g)
	t.check(not last_en.is_empty() and String(last_en[last_en.size() - 1]).begins_with("Last chance"), "最后机会（英）")
	UiText.lang = "zh"
	var before := g.meta.to_dict()
	_lines(g)
	t.eq(g.meta.to_dict(), before, "线索只读")
	var h := _reload(c, g)
	t.not_null(h, "末次读档")
	if h == null:
		Support.cleanup(R.PREFIX)
		return
	t.eq([R._status(h), P06Recovery.placed_node(h.run), _lines(h)], [["active", 0], at, lines], "末次读档：原落点、不重扣、同样的线索")
	var inst := R._reach(h)
	t.check(inst != null and R._take(h.run, inst), "走到点上拿进背包")
	t.eq(_lines(h), PackedStringArray(), "拿走：消标、不再提醒")
	Support.cleanup(R.PREFIX)


static func run_compare(t: TestCase) -> void:
	t.begin("QA-Recovery-Hints 对照：三次放下只有区域一句；三次没有可寻地点轻提示「仍可寻找 3 次」；异章、关开关不轻提示；异章出发页按表")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var name_ := Names.of(l["def"] as ItemDef)
	t.eq(P06Recovery.departure_note(f.meta, c.chapter, c.items), UiText.t("lost_pack.depart") % [name_, 3], "三次：出发页还可寻找 3 次")
	var other := ChapterDef.new()
	other.id = &"elsewhere"
	var note := P06Recovery.departure_note(f.meta, other, c.items, [c.chapter])
	t.eq(note, UiText.t("lost_pack.depart_other") % [name_, Names.of(c.chapter)], "异章：遗失在那一章")
	t.check(note.contains("不影响寻找机会") and not note.contains("扣"), "异章：不讲扣次")
	var run := R._again(c, f)
	var lines := _lines(f)
	t.check(P06Recovery.placed_node(run) >= 0 and lines.size() == 1 and not String(lines[0]).contains("最后"), "三次、放下：只有区域一句")
	t.check(not f.no_sign_pending, "放下了：不轻提示")
	Support.cleanup(R.PREFIX)
	var l2 := R._lose(c)
	var g: GameFlow = l2["f"]
	g.meta.lost_pack["danger"] = 99
	R._again(c, g)
	t.eq([R._status(g), _lines(g), g.take_no_sign()], [["waiting", 3], PackedStringArray(), UiText.t("lost_pack.no_sign") % [name_, 3]], "三次、没有可寻地点：不扣、无线索、仍可寻找 3 次")
	Support.cleanup(R.PREFIX)
	var l3 := R._lose(c)
	var h: GameFlow = l3["f"]
	h.meta.lost_pack["chapter"] = "other_chapter"
	R._again(c, h)
	t.eq([h.last_recovery, h.no_sign_pending], ["other_chapter", false], "异章出发：不轻提示")
	Support.cleanup(R.PREFIX)
	var l4 := R._lose(c)
	var k: GameFlow = l4["f"]
	k.meta.lost_pack["danger"] = 99
	k.settings.p06_entrust = false
	R._again(c, k)
	t.eq([k.last_recovery, k.no_sign_pending], ["", false], "关着开关：不轻提示")
	Support.cleanup(R.PREFIX)


static func run_ledger_copy(t: TestCase) -> void:
	t.begin("QA-Recovery-Hints 第 4 条：到点、账单三种措辞按提示表 —— 不只说撤离、不保证下次出现、不说已成定局")
	var found := UiText.t("lost_pack.found")
	t.check(found.contains("装进背包") and found.contains("带出去") and not found.contains("撤离"), "到点：先装进背包，再设法带出去（不把撤离写成唯一途径）")
	var row := UiText.t("ledger.lost_pack_fmt") % "穿甲锥"
	t.check(row.contains("可回本章寻找") and not row.contains("下次"), "有新线索：可回本章寻找，不保证下次出现")
	t.check(UiText.t("ledger.lost_pack_pending").contains("之前遗失的物品") and UiText.t("ledger.lost_pack_pending").contains("没有新的线索"), "旧件仍待寻找：不算作本次新遗失")
	var bad := UiText.t("ledger.lost_pack_invalid")
	for word in ["损失", "保留", "重建", "没留"]:
		t.check(not bad.contains(word), "去向不明不说「%s」" % word)
	UiText.lang = "en"
	t.check(not UiText.t("lost_pack.found").contains("extract") and UiText.t("lost_pack.found").contains("get it out"), "英文到点：不只说撤离")
	t.eq(UiText.t("ledger.lost_pack_invalid"), "Item status unconfirmed.", "英文去向不明")
	UiText.lang = "zh"
