## CODEX-01、HINT-01 后补的四样：立个规矩、旧物、捎货、首领留下的大件 —— 遇到了百科才解开，第一次碰到时各说一句
extends RefCounted

const TF := preload("res://tests/ui/test_faction_specialty.gd")
const C1 := preload("res://tests/content/test_codex_01.gd")
const Cargos := preload("res://tests/ui/test_cargo_01_ui.gd")
const Trophy := preload("res://tests/run/test_trophy_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Star := preload("res://tests/ui/test_live_star_09.gd")
const NEW: Array[StringName] = [CodexMet.RULE, CodexMet.RELIC, CodexMet.CARGO, CodexMet.TROPHY]
const Link := preload("res://tests/run/test_link_01.gd")


static func _due(host: Node, id: StringName) -> bool:
	var note := host.find_child("FirstMetNote", true, false) as FirstMetNote
	return note != null and note.things.any(func(x: Array) -> bool: return x[0] == id)


static func run_met(t: TestCase) -> void:
	t.begin("HINT-02 · 四页都先藏着；打赢过首领、收着碎块、接下一件货、带回过大件，各解开自己那页")
	var c := C1._content()
	var f := C1._flow(c)
	var book := f.encyclopedia()
	for id in NEW:
		t.check(book.hidden(String(id)), "%s 还没遇到" % id)
	Relics._note(f.meta, "seen", "relic_plate_1")
	t.check(book.hidden("relics"), "藏着没找到的不算")
	f.meta.core_clears.append(&"free_mode")
	t.check(not book.hidden("rule_runs") and book.hidden("relics"), "打赢过首领：能立规矩")
	Relics.collect(f.meta, ItemInstance.create(f.items.get_def(&"relic_plate_1")))
	t.check(not book.hidden("relics"), "收了一块")
	f.meta.trophies["trophy_throne"] = 1
	t.check(not book.hidden("trophies"), "带回过一件")
	f.meta.cargo = {"id": "cargo_eggs", "chapter": "free_mode"}
	t.check(not book.hidden("cargo"), "接了一件")
	Support.cleanup(C1.PREFIX)


static func run_run(t: TestCase) -> void:
	t.begin("HINT-02 · 一局里手上有碎块、首领留下大件，当场就能查")
	var f := Trophy._won(t, Trophy._content())
	t.check(CodexMet.in_run(f.run).has(CodexMet.TROPHY) and not CodexMet.in_run(f.run).has(CodexMet.RELIC), "大件")
	f.run.storage.insert(ItemInstance.create(f.items.get_def(&"relic_map_2")))
	t.check(CodexMet.in_run(f.run).has(CodexMet.RELIC), "碎块")
	Support.cleanup(Link.PREFIX)


static func frame_cargo(t: TestCase, root: Window) -> void:
	t.begin("HINT-02 · 捎货：翻到那一栏说一句，接了就不说")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	Cargos._open(flow)
	flow._go(GameFlow.Screen.META)
	var meta = game.base()
	meta.show_tab("commissions")
	t.check(not _due(meta, CodexMet.CARGO), "别的栏不说")
	for n in root.find_children("*", "FirstMetNote", true, false):
		n.free()
	flow.settings.first_hints = true
	var p = meta.commission_panel()
	meta.close_guide()
	p.show_sub("cargo")
	t.check(_due(meta, CodexMet.CARGO), "说这一样")
	var note := meta.find_child("FirstMetNote", true, false) as FirstMetNote
	t.check(note != null and note.get_parent() == meta, "挂在整屏上，不挤进卡片里")
	p.last_sub = "story"
	TF._close(game)


static func frame_setup(t: TestCase, root: Window) -> void:
	t.begin("HINT-02 · 出征页：【这趟另外】里有「立个规矩」才说；背包里有碎块说旧物")
	var game = Star._game(root)
	var s = Star._kit_page(game)
	s.close_guide()
	for n in root.find_children("*", "FirstMetNote", true, false):
		n.free()
	s.show_page(2)
	t.check(not s._extras.row_ids().has(&"rule") and not _due(s, CodexMet.RULE), "没有这一行：不开口")
	s.show_page(1)
	s.close_guide()
	for n in root.find_children("*", "FirstMetNote", true, false):     # 占星师自带星轨仪，这一页会先说它；同时只说一句
		n.free()
	game.flow.meta.core_clears.append(s.chapter().id)
	game.flow.meta.pace = {}
	s.show_page(2)
	t.check(s._extras.row_ids().has(&"rule") and _due(s, CodexMet.RULE), "有了：准备说")
	t.eq(s._extras.head.is_visible_in_tree(), true, "指着【这趟另外】")     # DEPART-TIDY-01
	s.board.try_add(ItemInstance.create(game.flow.items.get_def(&"relic_plate_1")), true)
	var things := FirstMetNote.board_things(game.flow, s.board, s._board_view)
	t.eq(things[0][0] if not things.is_empty() else &"", CodexMet.RELIC, "碎块最先说")
	game.queue_free()
