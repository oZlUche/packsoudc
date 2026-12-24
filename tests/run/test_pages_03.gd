## PAGES-03 小型区域里的四页：前七页没齐不出现；四处各捡一次，战败、空手离开也算；走完当场给看，没来得及看的回营补看；
## 图鉴捡到第一页以后才多出来；四页都有了门口多一把椅子，坐过进院子，只多一把
extends RefCounted

const P1 := preload("res://tests/run/test_pages_01.gd")
const FS := preload("res://tests/run/flow_support.gd")
const View := preload("res://ui/widgets/log_pages_view.gd")
const MARKET := &"empty_market"
const TEXTS := {
	&"empty_market": "「东西都摆着，没有人。我照着价牌放了钱。走出去回头看，钱不见了，多了一只苹果。」",
	&"moving_day": "「他问我住哪。我说路上。他想了想，把一把椅子绑在我背上，说路上也得坐。」",
	&"old_well": "「井底能听见上面的人说话。有人在喊一个名字，喊了很久。快到顶的时候才听出来，是我的。」",
	&"bee_slope": "「不急了。」",
}


## 七页都有、两次回营都弹过的存档
static func _flow(seven: bool = true) -> GameFlow:
	var f := P1._flow()
	for ch in f.chapters:
		if SideAreas.is_side(ch):
			f.meta.core_clears.append(ch.side_area.requires_core)
	if seven:
		for page: StringName in LogPages.PAGES.values() + LogPages.LATER.values():
			f.meta.set_flag(page)
		f.meta.set_flag(LogPages.GIVEN)
		f.meta.set_flag(LogPages.MENDED)
	return f


## 走一步，照 [param how] 收场
static func _trip(f: GameFlow, chapter: StringName, how: String) -> void:
	f.meta.side_waits.clear()
	f.begin(f.chapter_of(chapter), null, 7)
	var run := f.run
	if how != "stay":
		run.travel.step_to(run.travel.available_moves()[0])
	if how == "defeat":
		run.fail(&"defeat")
	else:
		if not run.leave_early(SideAreaDef.HOME):     # AREA-EVEN-01：先挑一件再走
			SidePick.take(run, 0)
			run.leave_early(SideAreaDef.HOME)
	f._flush()


static func _shown(f: GameFlow) -> StringName:
	return (f.last_payload["def"] as EventDef).id if f.screen == GameFlow.Screen.EVENT else &""


static func run_find(t: TestCase) -> void:
	t.begin("PAGES-03 前七页差一页就没有；齐了每处去一趟捡到自己那页，战败、空手离开都算，再去没有第二次")
	var f := _flow()
	var here := LogPages.SIDE.keys().filter(func(id: StringName) -> bool: return f.chapter_of(id) != null)
	t.check(here.size() >= 3, "已经做进来的小型区域 %s" % [here])
	for page: StringName in [&"event_page_ruins", &"event_page_hulk"]:
		f.meta.set_flag(page, 0)
		_trip(f, MARKET, "home")
		t.eq([f.screen, LogPages.found(f.meta, MARKET)], [GameFlow.Screen.RESULT, false], "差 %s：没有" % page)
		f.meta.set_flag(page)
	_trip(f, MARKET, "stay")
	t.check(not LogPages.found(f.meta, MARKET), "一步没走：没有")
	for i in here.size():
		var id: StringName = here[i]
		_trip(f, id, "defeat" if i % 2 == 0 else "home")
		t.eq(_shown(f), LogPages.page_of(id), "%s：走完先看见那页" % id)
		t.eq([f.event_defs[LogPages.page_of(id)].text, f.result.is_extracted()], [TEXTS[id], i % 2 == 1], "正文一字不改")
		f.close_briefing()
		t.eq([f.screen, f.last_payload.get("result")], [GameFlow.Screen.RESULT, f.result], "收起来以后是结算")
		f.finish_result()
		t.eq(f.screen, GameFlow.Screen.META, "回营不再弹")
		_trip(f, id, "home")
		t.eq(f.screen, GameFlow.Screen.RESULT, "再去：没有第二次")
	f.meta = MetaSave.read(f.items, f.meta_path, f.meta_rules)
	t.check(here.all(func(id: StringName) -> bool: return LogPages.found(f.meta, id)), "存读以后还在")
	FS.cleanup(P1.PREFIX)


static func run_late(t: TestCase) -> void:
	t.begin("PAGES-03 走完没来得及看就退出了：下次回营补看，只一次；小型区域的事件点不会被日志顶掉")
	var f := _flow()
	_trip(f, MARKET, "home")
	f.meta = MetaSave.read(f.items, f.meta_path, f.meta_rules)
	f.run = null
	f.show_meta()
	t.eq(_shown(f), LogPages.page_of(MARKET), "补看")
	f.close_briefing()
	f.show_meta()
	t.eq(f.screen, GameFlow.Screen.META, "只一次")
	for id: StringName in LogPages.SIDE:
		if f.chapter_of(id) != null and id != MARKET:
			f.meta.side_waits.clear()
			t.eq(LogPages.place(f.begin(f.chapter_of(id), null, 7), f.meta), -1, "%s 不往事件点上放" % id)
	FS.cleanup(P1.PREFIX)


static func run_journal(t: TestCase) -> void:
	t.begin("PAGES-03 图鉴：捡到第一页以前七行，以后按做进来的区域多出来；中英文齐")
	var f := _flow()
	var here := LogPages.SIDE.keys().filter(func(id: StringName) -> bool: return f.chapter_of(id) != null)
	var before: Array = View.rows(f)
	f.meta.set_flag(LogPages.page_of(&"old_well"))
	var rows: Array = View.rows(f)
	t.eq([before.size(), rows.size()], [7, 7 + here.size()], "多出几行")
	t.eq(rows.slice(7).map(func(r: Array) -> String: return r[1]), here.map(func(id: StringName) -> String: return TEXTS[id] if id == &"old_well" else ""), "没捡到的只写地方")
	for id: StringName in LogPages.SIDE:
		var def: EventDef = f.event_defs.get(LogPages.page_of(id), null)
		t.check(def != null and def.text == TEXTS[id] and def.titles.has("en") and def.texts.has("en") and def.options[0].labels.has("en"), "%s 中英文齐" % id)
	FS.cleanup(P1.PREFIX)


static func run_chair(t: TestCase) -> void:
	t.begin("PAGES-03 四页都有了：门口多一把椅子，坐过进棚子，只多一把；没坐不算院子的")
	var f := _flow()
	var pages := LogPages.SIDE.values()
	for page: StringName in pages.slice(1):
		f.meta.set_flag(page, LogPages.READ)
	t.check(not LogPages.chair_out(f.meta) and not f.yard_sit(), "差一页：没有椅子")
	f.meta.set_flag(pages[0], LogPages.READ)
	f.yard_sync()
	t.eq([LogPages.chair_out(f.meta), f.meta.yard.has("chair")], [true, false], "在门口，还没进院子")
	t.check(f.yard_sit(), "坐一下")
	t.check(not LogPages.chair_out(f.meta) and not f.yard_sit(), "门口的收走了，坐不了第二次")
	f.meta = MetaSave.read(f.items, f.meta_path, f.meta_rules)
	f.yard_sync()
	var mine: Array = f.meta.yard.pieces.filter(func(p: Dictionary) -> bool: return p["kind"] == "chair")
	t.eq(mine.size(), 1, "存读以后还是一把")
	t.check(f.yard_put(mine[0]["id"], Vector2i(7, 4)), "一格，院子角上也摆得下")
	FS.cleanup(P1.PREFIX)
