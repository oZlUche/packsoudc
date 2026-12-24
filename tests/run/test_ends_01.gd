## ENDS-01 手头的事：十一种跨趟的事各从没有走到头，纸上跟着变；排法、最多五行、收起放回、划线留到下次出发；
## 空的不出现、不写存档；旧存档打开就在；没碰过的、没开的图不提；出征页上点了、指着各去哪儿
extends RefCounted

const PREFIX := "user://ends_01"
const L := preload("res://core/run/loose_ends.gd")
const TF := preload("res://tests/ui/test_faction_specialty.gd")


#region 工具
static func _flow(all_maps: bool = true) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	f.meta.commissions.entries.clear()
	if all_maps:
		for id in EventChain.CHAPTERS:
			f.meta.grant_unlock(StringName("main:%s" % id))
		f.meta.grant_unlock(&"main:stranded_hulk")
	return f


static func _ids(rows: Array[Dictionary]) -> Array:
	return rows.map(func(r: Dictionary) -> String: return r["id"])


static func _of(f: GameFlow, id: String) -> Dictionary:
	for r in L.open_rows(f):
		if r["id"] == id:
			return r
	return {}


## 名字、下一步、图、页
static func _look(f: GameFlow, id: String) -> Array:
	var r := _of(f, id)
	return [] if r.is_empty() else [r["name"], r["next"], r["map"], r["tab"]]


static func _give(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id), f.meta.allocate_uid())
	f.meta.warehouse.try_add(it)
	return it


## 办完了：从手头下来，划着线；出发以后没有了
static func _struck(t: TestCase, f: GameFlow, id: String) -> void:
	t.check(not _ids(L.open_rows(f)).has(id), "%s 不在手头了" % id)
	t.eq(_ids(L.done_rows(f)), [id], "%s 划着线" % id)
	L.depart(f)
	t.eq(L.done_rows(f), [] as Array[Dictionary], "%s 下一趟消失" % id)


static func _done(f: GameFlow) -> void:
	NodeTrial.remove_saves(f)
#endregion


static func run_empty(t: TestCase) -> void:
	t.begin("ENDS-01 · 一件都没有：纸上没有行，存档里没有键")
	var f := _flow()
	t.eq(L.all_rows(f), [] as Array[Dictionary], "空的")
	t.check(not f.meta.to_dict().has("ends_off"), "不写键")
	t.eq(L.all_rows(null), [] as Array[Dictionary], "没有局面也不出错")
	_done(f)


static func run_letter(t: TestCase) -> void:
	t.begin("ENDS-01 · 信：捡到 → 去渡口投 → 送到林海 → 送完；丢了不写；没开的图不提；拿在手里也算")
	var f := _flow()
	var U := UndeliveredLetter
	f.meta.set_flag(U.FOUND, 1)
	t.eq(_look(f, "letter"), [], "没有信，不写")
	var letter := _give(f, U.LETTER)
	t.eq(_look(f, "letter"), ["湿了的信", "去冰封渡口投", U.FORD, ""], "设计稿的例子")
	f.meta.warehouse.remove(letter.uid)
	t.eq(_ids(L.open_rows(f, [U.LETTER])), ["letter"], "摆在出征棋盘上")
	_give(f, U.LETTER)
	f.meta.set_flag(U.FERRY, 1)
	t.eq(_look(f, "letter").slice(1), ["送到缠根林海", U.WOOD, ""], "过了渡口")
	L.depart(f)
	f.meta.set_flag(U.HOME, 1)
	_struck(t, f, "letter")
	_done(f)
	f = _flow(false)
	f.meta.set_flag(U.FOUND, 1)
	_give(f, U.LETTER)
	t.eq(_look(f, "letter").slice(1), ["", &"", ""], "渡口没开：只写名字")
	_done(f)


static func run_umbrella(t: TestCase) -> void:
	t.begin("ENDS-01 · 借来的伞：借了才写；伞或扣子在手里提醒带上；丢了只写名字；还了划线，没借成就下来")
	var f := _flow()
	var B := BorrowedUmbrella
	var umbrella := _give(f, B.LENT_UMBRELLA)
	t.eq(_look(f, "umbrella"), [], "没借过，不写")
	f.meta.set_flag(B.LENT, 1)
	t.eq(_look(f, "umbrella").slice(1), ["带着它去别的图", &"", ""], "下一段在哪不说")
	f.meta.warehouse.remove(umbrella.uid)
	t.eq([_look(f, "umbrella")[1], _of(f, "umbrella")["when"]], ["", L.OPEN], "丢了")
	t.eq(_ids(L.open_rows(f, [B.LENT_UMBRELLA])), ["umbrella"], "摆在出征棋盘上")
	_give(f, B.BUTTON)
	t.eq(_of(f, "umbrella")["art"], {"item": B.BUTTON}, "给了孩子，手里是扣子")
	L.depart(f)
	f.meta.set_flag(B.RETURNED, 1)
	_struck(t, f, "umbrella")
	_done(f)


static func run_cargo(t: TestCase) -> void:
	t.begin("ENDS-01 · 捎的货：接了就写；送到了划线；不带了、弄丢了直接下来")
	var f := _flow()
	f.meta.cargo = {"id": "cargo_eggs", "chapter": "thunder_ridge"}
	t.eq(_look(f, "cargo:cargo_eggs").slice(1), ["送到雷鸣山径", &"thunder_ridge", "commission_cargo"], "接了")
	L.depart(f)
	Cargo.give_up(f.meta)
	t.eq(L.all_rows(f), [] as Array[Dictionary], "不带了，不划线")
	f.last_cargo = {"id": "cargo_eggs", "end": "lost"}
	t.eq(L.all_rows(f), [] as Array[Dictionary], "丢了，不划线")
	L.won(f.meta, "cargo:cargo_eggs")
	_struck(t, f, "cargo:cargo_eggs")
	_done(f)


static func run_places(t: TestCase) -> void:
	t.begin("ENDS-01 · 修了一半的地方、落下的包裹：交过一点才写；差几件跟着少；取回来划线")
	var f := _flow()
	var mine := &"sunken_mine"
	f.meta.chapter_extractions[mine] = 1
	t.eq(L.open_rows(f), [] as Array[Dictionary], "没交过，不提")
	f.meta.mended = {"sunken_mine": {"given": [1, 0], "run": "a", "put": [0, 0], "day": ""}}
	t.eq(_look(f, "mend:sunken_mine").slice(1), ["去沉根矿井，还差 3 件", mine, ""], "交了一件")
	f.meta.mended = {"sunken_mine": {"given": [1, 0], "run": "b", "put": [1, 1], "day": ""}}
	t.eq(_look(f, "mend:sunken_mine")[1], "去沉根矿井，还差 1 件", "再交两件")
	L.depart(f)
	f.meta.mended = {"sunken_mine": {"given": [2, 2], "run": "c", "put": [0, 0], "day": "2026-12-24"}}
	_struck(t, f, "mend:sunken_mine")
	f.meta.map_parcels = {"frozen_ford": {"map": "frozen_ford", "event": "x", "items": []}}
	t.eq(_look(f, "parcel:frozen_ford"), ["遗失的包裹", "去冰封渡口取", &"frozen_ford", ""], "包裹")
	L.depart(f)
	f.meta.map_parcels = {}
	_struck(t, f, "parcel:frozen_ford")
	_done(f)


static func run_regulars(t: TestCase) -> void:
	t.begin("ENDS-01 · 三位老相识：没听他说过不写；听过写要什么；够了写去找他；每一段走完划线")
	var f := _flow()
	var smith := NpcDef.BLACKSMITH
	t.eq(L.open_rows(f), [] as Array[Dictionary], "没听过")
	for n in 3:
		f.meta.runs += Regulars.GAP
		t.check(Regulars.hear(f.meta, smith), "听他说第 %d 段" % (n + 1))
		var id := "regular:%s:%d" % [smith, n]
		var next: String = _look(f, id)[1]
		t.eq(next, ["给他两块钢锭", UiText.t("ends.carry") % Names.of(f.items.get_def(Regulars.BLADE)), "可以去找他了"][n], "第 %d 段" % (n + 1))
		if n == 0:
			_give(f, &"steel_ingot")
			_give(f, &"steel_ingot")
			t.eq(_look(f, id)[1], "可以去找他了", "两块齐了")
		elif n == 1:
			f.meta.regulars[String(smith)]["n"] = 1
		L.depart(f)
		Regulars.finish(f.meta, smith)
		_struck(t, f, id)
	Regulars.hear(f.meta, NpcDef.SHOPKEEPER)
	t.eq(_look(f, "regular:shopkeeper:0"), ["哈基姆", "在雷鸣山径打开两个宝箱（0/2）", &"thunder_ridge", ""], "店主第一段")
	f.meta.regulars["shopkeeper"]["n"] = 2
	t.eq(_look(f, "regular:shopkeeper:0").slice(1), ["下回遇见他时说", &"", ""], "只在路上遇得见，没有页可去")
	_done(f)


static func run_relics(t: TestCase) -> void:
	t.begin("ENDS-01 · 旧物：有一块起写；去还缺的那张图；齐了去拼；拼好划线")
	var f := _flow()
	for relic: StringName in Relics.ROWS:
		var maps: Array = Relics.ROWS[relic]["maps"]
		for i in maps.size():
			var it := ItemInstance.create(f.items.get_def(Relics.piece_id(relic, i)), f.meta.allocate_uid())
			t.check(Relics.collect(f.meta, it), "收下")
			var look := _look(f, "relic:%s" % relic)
			if i < 3:
				t.eq(look.slice(1), ["%d/4 块，去%s" % [i + 1, Names.of(f.chapter_of(maps[i + 1]))], maps[i + 1], "gallery"], "%s %d 块" % [relic, i + 1])
			else:
				t.eq(look.slice(1), ["四块齐了，去拼", &"", "gallery"], "齐了")
		L.depart(f)
		f.meta.relics["done"] = f.meta.relics.get("done", []) + [String(relic)]
		_struck(t, f, "relic:%s" % relic)
	_done(f)


static func run_camp(t: TestCase) -> void:
	t.begin("ENDS-01 · 营地里等着的：信、酿桶、苗圃；等时间的写还差几趟，到了写能收")
	var f := _flow()
	f.meta.letters = {"came": 1, "said": []}
	t.eq(_look(f, "watch:0").slice(1), ["等你回信", &"", "expedition"], "守夜人")
	L.depart(f)
	WatchLetters.reply(f.meta, f.items, 0)
	_struck(t, f, "watch:0")
	var barrel := f.meta.canteen.barrel
	barrel.sealed = {"kind": "berry_wine", "at": BrewBarrel.now(f.meta)}
	t.eq([_look(f, "brew").slice(1), _of(f, "brew")["when"]], [["再出征 2 趟能开", &"", "canteen"], L.WAIT], "封着")
	f.meta.commissions.perks[LogisticsDeals.RETURNS] = BrewBarrel.now(f.meta) + 2
	t.eq([_look(f, "brew")[1], _of(f, "brew")["when"]], ["能开桶了", L.NOW], "到时候了")
	L.depart(f)
	barrel.sealed = {}
	_struck(t, f, "brew")
	var nursery := f.meta.nursery
	nursery.fit(1)
	_give(f, &"dried_herbs")
	t.eq(Nursery.sow(f.meta, 0, Nursery.crops_in(&"herb")[0], f.items), "", "种下")
	var uid: int = nursery.growth.keys()[0]
	t.eq(_look(f, "nursery").slice(1), ["再出征 %d 趟熟" % nursery.left_of(uid), &"", "nursery"], "长着")
	for i in nursery.left_of(uid):
		Nursery.advance(f.meta, "run%d" % i)
	t.eq([_look(f, "nursery")[1], _of(f, "nursery")["when"]], ["有 1 份能收", L.NOW], "熟了")
	L.depart(f)
	t.check(not Nursery.harvest(f.meta, 0, f.items).is_empty(), "收了")
	_struck(t, f, "nursery")
	_done(f)


static func run_pages(t: TestCase) -> void:
	t.begin("ENDS-01 · 日志：收过一页起，只写几页，不写在哪；五页齐了划线，后两页另一行")
	var f := _flow()
	var all: Array = LogPages.PAGES.keys()
	L.depart(f)
	for i in all.size() - 1:
		f.meta.set_flag(LogPages.page_of(all[i]), 1)
		t.eq(_look(f, "pages:0"), ["巡路员的日志", "收了 %d/5 页" % (i + 1), &"", "codex"], "%d 页" % (i + 1))
	L.depart(f)
	f.meta.set_flag(LogPages.page_of(all[-1]), 1)
	_struck(t, f, "pages:0")
	f.meta.set_flag(LogPages.page_of(&"tangled_wood"), 1)
	t.eq(L.open_rows(f), [] as Array[Dictionary], "挎包没拿，后两页不提")
	f.meta.set_flag(LogPages.GIVEN, 1)
	t.eq(_look(f, "pages:1")[1], "收了 1/2 页", "后两页")
	L.depart(f)
	f.meta.set_flag(LogPages.page_of(&"stranded_hulk"), 1)
	f.meta.set_flag(LogPages.MENDED, 1)
	_struck(t, f, "pages:1")
	_done(f)


static func run_commissions(t: TestCase) -> void:
	t.begin("ENDS-01 · 委托排最前；要去的图、在营地办、可以点完成；办成划线，放弃不划")
	var f := _flow()
	f.meta.letters = {"came": 1, "said": []}
	var book := f.meta.commissions
	var kinds := {}
	for d in Commissions.defs():
		if d.stages.is_empty() or Commissions.needs_pick(d):
			continue
		book.entries = {String(d.id): {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "times": 0, "pick": "", "seq": 1}}
		var rows := L.open_rows(f)
		t.eq([rows[0]["id"], rows[1]["id"]], ["commission:%s" % d.id, "watch:0"], "%s 在最前" % d.id)
		t.check(rows[0]["next"] != "" and rows[0]["tab"] in ["commission_story", "commission_regular"], "%s：%s" % [d.id, rows[0]["next"]])
		kinds[rows[0]["next"].left(1)] = d
		if rows[0]["map"] != &"":
			t.check(String(rows[0]["next"]).contains(Names.of(f.chapter_of(rows[0]["map"]))), "写着那张图")
		L.depart(f)
		book.entries[String(d.id)]["state"] = CommissionBook.READY
		t.eq(_look(f, "commission:%s" % d.id)[1], "可以点完成了", "办成了")
		book.entries.clear()
		t.eq(L.done_rows(f), [] as Array[Dictionary], "放弃，不划线")
		book.entries[String(d.id)] = {"state": CommissionBook.DONE, "times": 1}
		t.eq(_ids(L.done_rows(f)), ["commission:%s" % d.id], "办完，划线")
	t.check(kinds.size() >= 2, "去图里的、在营地的都有")
	_done(f)


static func run_paper(t: TestCase) -> void:
	t.begin("ENDS-01 · 纸上最多五行；能做的在前、等时间的在后；收起一行还在【看全部】；存读一遍一样；坏档当没收起；下一步不超过十四个字")
	var f := _flow()
	var m := f.meta
	m.canteen.barrel.sealed = {"kind": "smoked_stout", "at": 0}
	m.letters = {"came": 1, "said": []}
	m.set_flag(&"event_page_ruins", 1)
	m.cargo = {"id": "cargo_eggs", "chapter": "clockwork_hourglass"}
	m.mended = {"sunken_mine": {"given": [1, 0], "put": [0, 0], "day": ""}, "clockwork_hourglass": {"given": [1], "put": [0], "day": ""}}
	for id in EventChain.CHAPTERS:
		m.chapter_extractions[id] = 1
	Regulars.hear(m, NpcDef.BLACKSMITH)
	var all := L.all_rows(f)
	t.eq(_ids(all), ["cargo:cargo_eggs", "regular:blacksmith:0", "mend:clockwork_hourglass", "mend:sunken_mine", "watch:0", "pages:0", "brew"], "排法")
	t.eq(_ids(L.paper(f)), _ids(all).slice(0, 5), "最多五行")
	for r in all:
		t.check(String(r["next"]).length() <= 14, "%s（%d 字）" % [r["next"], String(r["next"]).length()])
	L.set_off(f, "cargo:cargo_eggs", true)
	t.eq([_ids(L.paper(f)), L.all_rows(f).size()], [_ids(all).slice(1, 6), 7], "收起一行，后面的补上")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), f.items, m.rules)
	t.eq(back.ends_off, ["cargo:cargo_eggs"] as Array[String], "读回来")
	t.eq(m.to_dict().keys().filter(func(k: String) -> bool: return k.begins_with("ends")), ["ends_off"], "没出发过，只存收起了哪几行")
	L.set_off(f, "cargo:cargo_eggs", false)
	t.eq([_ids(L.paper(f)), m.to_dict().has("ends_off")], [_ids(all).slice(0, 5), false], "放回来")
	L.set_off(f, "cargo:cargo_eggs", true)
	Cargo.give_up(m)
	L.set_off(f, "brew", true)
	t.eq(m.ends_off, ["brew"] as Array[String], "没有了的那行从名单里去掉")
	for raw: Variant in [null, 3, {}, [1, null], "x"]:
		t.eq(L.from_save(raw), [] as Array[String], "坏档")
	L.depart(f)
	m.letters = {"came": 1, "said": [0]}
	var struck := L.done_rows(f)
	f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), f.items, m.rules)
	var again := L.done_rows(f)
	t.eq([_ids(struck), _ids(again)], [["watch:0"], ["watch:0"]], "关掉再开，划着的还在")
	for k: String in ["name", "map", "tab", "done"]:
		t.eq(str(again[0][k]), str(struck[0][k]), "读回来一样：%s" % k)
	t.eq(String(again[0]["art"]["tab"]), String(struck[0]["art"]["tab"]), "图也在")
	for raw: Variant in [null, 3, {}, [1, null, {}, {"id": 2}, {"id": "a", "name": "b", "art": 1}], "x"]:
		t.eq(L.last_from_save(raw), [] as Array[Dictionary], "坏档没有纸")
	_done(f)


static func run_trip(t: TestCase) -> void:
	t.begin("ENDS-01 · 真出发一趟：划了线的没有了；带着信出发也记得它")
	var f := _flow()
	f.meta.set_flag(UndeliveredLetter.FOUND, 1)
	f.meta.letters = {"came": 1, "said": []}
	L.depart(f)
	WatchLetters.reply(f.meta, f.items, 0)
	t.eq(_ids(L.done_rows(f)), ["watch:0"], "划着")
	var kit := LoadoutDef.new()
	kit.id = &"ends"
	kit.items = [&"bag_leather", UndeliveredLetter.LETTER] as Array[StringName]
	t.check(f.begin(f.chapter_of(&"free_mode"), kit, 7) != null, "出发")
	t.eq(_ids(f.meta.ends_last), ["letter"], "记下这一张纸")
	var disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f.meta_path))
	t.eq(_ids(L.last_from_save(disk.get("meta", disk).get("ends_last"))), ["letter"], "出发就写进存档")
	f.meta.set_flag(UndeliveredLetter.HOME, 1)
	t.eq(_ids(L.done_rows(f)), ["letter"], "回来划掉")
	NodeTrial.leave(f)
	_done(f)


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("ENDS-01 · 出征第三页：空的没有纸；有就写；指着亮那张图；点了挑好图、跳到营地；收起、看全部、放回")
	var game = TF._game(root, {})
	var f: GameFlow = game.flow
	f.meta.commissions.entries.clear()
	f.meta.grant_unlock(&"main:thunder_ridge")
	var s = TF._setup(game)
	s.show_page(2)
	f.meta.commissions.entries.clear()
	s._sync_loose()
	t.check(not s.loose.visible, "一件没有，纸不出现")
	f.meta.cargo = {"id": "cargo_eggs", "chapter": "thunder_ridge"}
	f.meta.letters = {"came": 1, "said": []}
	f.meta.set_flag(&"event_page_ruins", 1)
	f.meta.canteen.barrel.sealed = {"kind": "smoked_stout", "at": 0}
	f.meta.commissions.grants[String(Canteen.ID)] = 1     # 食堂开了
	s._sync_loose()
	t.check(s.loose.visible and s.loose.grid.get_child_count() == 4, "四行，没有【看全部】")
	var keys: Array = s.loose.grid.get_children().map(func(c: Node) -> Button: return c.get_child(0))
	keys[0].mouse_entered.emit()
	var lit: Array = s._map_list.get_children().filter(func(c: Node) -> bool: return c is MapPlaque and c.pointed)
	t.eq(lit.map(func(c: MapPlaque) -> String: return c.text), [Names.of(f.chapter_of(&"thunder_ridge"))], "只亮那一张")
	keys[0].mouse_exited.emit()
	t.check(s._map_list.get_children().all(func(c: Node) -> bool: return not (c is MapPlaque) or not c.pointed), "移开就灭")
	keys[0].pressed.emit()
	t.eq(s.chapter().id, &"thunder_ridge", "挑好了图")
	s.loose.grid.get_child(3).get_node("Put").pressed.emit()
	t.eq([f.meta.ends_off, s.loose.grid.get_child_count(), s.loose.grid.has_node("All")], [["brew"] as Array[String], 4, true], "收起酿桶，露出【看全部】")
	(s.loose.grid.get_node("All") as Button).pressed.emit()
	var sheet: LooseSheet = s.loose_sheet
	t.eq(sheet._list.get_child_count(), 4, "四行都在")
	sheet._list.get_child(3).get_node("Put").pressed.emit()
	t.eq([f.meta.ends_off, s.loose.grid.has_node("All")], [[] as Array[String], false], "放回来")
	t.check(s.escape() and s.loose_sheet == null, "Esc 合上")
	s.loose.grid.get_child(3).get_child(0).pressed.emit()
	t.eq(f.screen, GameFlow.Screen.META, "酿桶在营地")
	t.eq(game._base.page(), "canteen", "食堂那一页")
	TF._close(game)
