## QA-Recovery-Hints（修复线；作者 12-15「实际生成后再提示」「不把游戏内部流程暴露给玩家」）：
## 出发页（地图还没生成）最后一次也只说在这一章、还有几次，不先说结果，也不讲放置 / 扣次的内部流程；
## 地图实际生成、真放下且余零之后，线索才说最后一次、本趟可取、离章到期。没放下不出线索（措辞待 Codex 定）。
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
	t.begin("QA-Recovery-Hints：余一次出发 —— 出发页不先说结果、不讲内部流程；没放下：不扣、没有线索，读档、离章照旧；下趟真放下、余零才由线索说最后一次和离章到期，读档不重扣，拿走消标")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var name_ := Names.of(l["def"] as ItemDef)
	_last(f)
	var note := P06Recovery.departure_note(f.meta, c.chapter, c.items)
	t.eq(note, UiText.t("lost_pack.depart") % [name_, 1], "出发页：生成前只说在这一章、还有 1 次")
	for bad in ["本趟", "到期", "放不下", "不扣", "放在图上", "放到图上"]:
		t.check(not note.contains(bad), "出发页（中）不说「%s」" % bad)
	UiText.lang = "en"
	var en := P06Recovery.departure_note(f.meta, c.chapter, c.items)
	t.check(en.contains("tries left: 1"), "出发页（英）：还有 1 次")
	for bad in ["expires", "this trip", "placed", "no try"]:
		t.check(not en.contains(bad), "出发页（英）不说「%s」" % bad)
	UiText.lang = "zh"
	var danger: Variant = f.meta.lost_pack["danger"]
	f.meta.lost_pack["danger"] = 99     # 这一趟图上没有合适的点
	var run := R._again(c, f)
	t.eq([f.last_recovery, R._status(f), P06Recovery.placed_node(run)], ["no_location", ["waiting", 1], -1], "没放下：不扣，还是余一次")
	t.eq(_lines(f), PackedStringArray(), "没放下：不出线索（不说最后一次、不说到期）")
	var g := _reload(c, f)
	t.not_null(g, "读档")
	if g == null:
		Support.cleanup(R.PREFIX)
		return
	t.eq([R._status(g), P06Recovery.placed_node(g.run), _lines(g)], [["waiting", 1], -1, PackedStringArray()], "读档：还是没放、余一次、没有线索")
	_home(g)
	t.eq(R._status(g), ["waiting", 1], "撤离离章：不到期，还是余一次")
	t.eq(P06Recovery.departure_note(g.meta, c.chapter, c.items), UiText.t("lost_pack.depart") % [name_, 1], "下次出发前：还有 1 次")
	g.meta.lost_pack["danger"] = danger     # 下一趟有地方放
	var run2 := R._again(c, g)
	var at := P06Recovery.placed_node(run2)
	t.check(at >= 0, "下一趟放下了")
	t.eq([g.last_recovery, R._status(g)], ["placed", ["active", 0]], "放下才扣：余零")
	var lines := _lines(g)
	t.check(lines.size() >= 2 and String(lines[lines.size() - 1]) == UiText.t("lost_pack.hint_last"), "生成、放下、余零之后：线索最后一句说最后一次、本趟可取、离章到期")
	t.check(UiText.t("lost_pack.hint_last").contains("最后一次") and UiText.t("lost_pack.hint_last").contains("到期"), "那一句（中）写明最后一次与离章到期")
	UiText.lang = "en"
	var last_en := _lines(g)
	t.check(not last_en.is_empty() and String(last_en[last_en.size() - 1]).contains("Last try") and String(last_en[last_en.size() - 1]).contains("expires"), "那一句（英）同样")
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
	t.eq(_lines(h), PackedStringArray(), "拿走：消标")
	Support.cleanup(R.PREFIX)


static func run_compare(t: TestCase) -> void:
	t.begin("QA-Recovery-Hints 对照：三次机会放下只说区域、不说最后一次 / 到期；三次放不下没有线索；异章出发页不变")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var name_ := Names.of(l["def"] as ItemDef)
	t.eq(P06Recovery.departure_note(f.meta, c.chapter, c.items), UiText.t("lost_pack.depart") % [name_, 3], "三次：出发页还有 3 次")
	var other := ChapterDef.new()
	other.id = &"elsewhere"
	t.eq(P06Recovery.departure_note(f.meta, other, c.items, [c.chapter]), UiText.t("lost_pack.depart_other") % [name_, Names.of(c.chapter)], "异章：照旧")
	var run := R._again(c, f)
	var lines := _lines(f)
	t.check(P06Recovery.placed_node(run) >= 0 and lines.size() == 1 and not String(lines[0]).contains("到期") and not String(lines[0]).contains("最后一次"), "三次、放下：只有区域一句")
	Support.cleanup(R.PREFIX)
	var l2 := R._lose(c)
	var g: GameFlow = l2["f"]
	g.meta.lost_pack["danger"] = 99
	R._again(c, g)
	t.eq([R._status(g), _lines(g)], [["waiting", 3], PackedStringArray()], "三次、放不下：不扣、没有线索")
	Support.cleanup(R.PREFIX)
