## 图书馆几页自己的规则：图鉴的条件叠着用、陈列柜摆换撤和存档、成就分类不漏
extends RefCounted

const Support := preload("res://tests/ui/test_run_records_261.gd")


static func frame_codex_filters(t: TestCase, root: Window) -> void:
	t.begin("图书馆 · 图鉴：大类、稀有度、点没点亮、按名字找叠着用；没点亮的按名字找不到")
	var f := Support._flow()
	f.meta.codex["knife"] = 1
	var screen = Support._screen(f, root)
	screen.open_shelf("codex")
	var c: LibraryCodex = screen._codex
	var seen := func() -> Array: return c.tiles.filter(func(x: CodexTile) -> bool: return x.visible).map(func(x: CodexTile) -> StringName: return x.def.id)
	c.pick_category("weapon")
	t.check((seen.call() as Array).has(&"knife") and c.tiles.all(func(x: CodexTile) -> bool: return not x.visible or x.def.tags.has(&"weapon")), "武器类里全是武器")
	c.show_page("lit")
	t.eq(seen.call(), [&"knife"], "武器 + 已点亮：只剩那一把")
	c.pick_rarity(5)
	t.eq(seen.call(), [], "再叠神话：没有")
	c.pick_rarity(-1)
	c.show_page("all")
	c.pick_category("all")
	c.query = Names.of(f.items.get_def(&"knife"))
	c.refilter()
	t.check((seen.call() as Array).has(&"knife") and c.tiles.all(func(x: CodexTile) -> bool: return not x.visible or x.lit), "按名字找：只出点亮的")
	c.show_page("cores")
	t.check(not c.item_page.visible and c.books["cores"].visible, "翻到见闻：换掉道具那块")
	c.pick_category("food")
	t.check(c.item_page.visible and c.shown == "all", "点大类：回到道具")
	for x in c.tiles:
		t.check(LibraryCodex.CATS.any(func(r: Array) -> bool: return r[0] != "all" and LibraryCodex.in_category(x.def, r[0])), "%s 有大类" % x.def.id)
	screen.free()
	Support._cleanup()


static func frame_showcase(t: TestCase, root: Window) -> void:
	t.begin("图书馆 · 陈列柜：摆、换、撤，一件只摆一处，没点亮的摆不上；存读往返")
	var f := Support._flow()
	for id in ["knife", "bandage"]:
		f.meta.codex[id] = 1
	var ids := f.meta.codex.keys().filter(func(id) -> bool: return f.items.get_def(StringName(String(id))) != null)
	var one := StringName(String(ids[0]))
	var two := StringName(String(ids[-1]))
	var screen = Support._screen(f, root)
	screen.open_shelf("keepsakes")
	var s: LibraryShowcase = screen.showcase()
	s.start_picking(0)
	t.check(s.wall_ids().has(one), "挑展品：列着点亮过的")
	t.check(s.put(0, one) and s.picking == -1, "摆上，回到展柜")
	t.check(not s.put(1, one), "同一件不摆两处")
	t.check(not s.put(1, &"no_such_item"), "没点亮的摆不上")
	if two != one:
		t.check(s.put(0, two), "换一件")
		t.eq(f.meta.showcase, [two] as Array[StringName], "换掉了原来那件")
	var back := MetaState.from_dict(f.meta.to_dict(), f.items, GameFlow.load_meta_rules())
	t.eq(back.showcase, f.meta.showcase, "存读往返")
	s.take_down(0)
	t.check(f.meta.showcase.is_empty() and not f.meta.to_dict().has("showcase"), "撤下；空的不写进档")
	screen.free()
	Support._cleanup()


static func frame_achievement_groups(t: TestCase, root: Window) -> void:
	t.begin("图书馆 · 成就：四类加起来就是全部")
	var f := Support._flow()
	var screen = Support._screen(f, root)
	screen.open_shelf("achievements")
	var a: LibraryAchievements = screen._achievements
	var n := 0
	for g: Array in LibraryAchievements.GROUPS.slice(1):
		a.show_group(g[0])
		t.check(not a.rows.is_empty(), "%s 有成就" % g[0])
		n += a.rows.size()
	t.eq(n, f.achievement_defs.size(), "一枚不漏")
	screen.free()
	Support._cleanup()


static func frame_record_pack(t: TestCase, root: Window) -> void:
	t.begin("图书馆 · 出征记录：出发时的背包照原样摆、点开看大图；打出伤害最多的几件记进对局记录；老局没记就不摆这一块")
	var f := Support._flow()
	Support._run(f.meta, 5)
	Support._run(f.meta, 6)
	var log_: GDScript = load("res://core/meta/gallery_log.gd")
	var run := RunState.new()
	run.gallery = {"depart": {"size": [8, 6], "rows": [["knife", 2, 1, 0], ["gone_item", 0, 0, 0]]}}
	log_.commit(f.meta, run, {"items": [{"ref": "knife", "dmg": 120}, {"ref": "bandage"}], "enemies": []})
	t.eq(f.meta.history[0]["dmg"], [["knife", 120]], "只记打出过伤害的")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, GameFlow.load_meta_rules())
	t.eq([back.history[0]["depart"]["rows"].size(), int(back.history[0]["dmg"][0][1])], [2, 120], "存读还在")
	var screen = Support._screen(f, root)
	screen.open_shelf("records")
	var win: RunRecordsWindow = screen.records_window()
	var key := win.find_child("Depart", true, false) as Button
	t.not_null(key, "有背包图")
	var board := DepartPack.board_of(f.meta.history[0]["depart"], f.items)
	t.eq([board.item_count(), board.items()[0].origin], [1, Vector2i(2, 1)], "照原位摆，删掉的道具空着")
	key.pressed.emit()
	var sheet: Node = screen.find_child("GallerySheet", true, false)
	t.not_null(sheet, "点开大图")
	sheet.call("close")
	win.show_detail(1)
	t.check(win.find_child("Depart", true, false) == null and win.find_child("Pack", true, false) == null, "没记的那局不摆")
	screen.free()
	Support._cleanup()
