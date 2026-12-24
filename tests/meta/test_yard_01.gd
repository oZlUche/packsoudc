## YARD-01（docs/plans/2026-12-24-front-yard.md）：门前的院子 —— 十三样各怎么来、旧存档补发、摆转收读档、八种动静
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const T355 := preload("res://tests/meta/test_canteen_355.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const Yard := preload("res://core/meta/yard.gd")
const PREFIX := "yard_01"


static func _flow() -> GameFlow:
	var f := Support.flow(TestSupport.load_content("free_mode"), PREFIX)
	Support.pass_tutorials(f)
	return f


static func _reload(f: GameFlow) -> Yard:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, GameFlow.load_meta_rules()).yard


static func _id(y: Yard, kind: String) -> int:
	for p in y.pieces:
		if p["kind"] == kind:
			return p["id"]
	return y._add(kind)["id"]


static func run_earn(t: TestCase) -> void:
	t.begin("YARD-01 · 十三样各得到一次：差一点不给，够了给一样，再叫不多给；得到了不收回；木桶一开始就有两只")
	var f := _flow()
	var m := f.meta
	var y := m.yard
	y.counted = true
	t.eq(y.pieces.map(func(p: Dictionary) -> String: return p["kind"]), ["barrel", "barrel"], "两只木桶")
	t.check(not m.to_dict().has("yard"), "没动过：存档里没有")
	t.eq(y.sync(m), [] as Array[String], "什么都没做过")
	var pots := range(9).map(func(i: int) -> String: return "p%d" % i)
	var steps := [
		["bench", func() -> void: m.extractions = 0, func() -> void: m.extractions = 1],
		["line", func() -> void: m.extracted_faces.assign([&"a", &"b"]), func() -> void: m.extracted_faces.append(&"c")],
		["lamp", func() -> void: m.boss_kills = 0, func() -> void: m.boss_kills = 1],
		["garden", func() -> void: y.harvests = 9, func() -> void: y.harvests = 10],
		["mill", func() -> void: y.pots.assign(pots), func() -> void: y.pots.append("p9")],
		["scarecrow", func() -> void: m.feat_marks["spots"] = ["search", "chest", "herb", "den"], func() -> void: m.feat_marks["spots"].append("shelf")],
		["well", func() -> void: y.note_run(true, false, []), func() -> void: y.note_run(false, true, [])],
		["kennel", func() -> void: y.pets = 4, func() -> void: y.note_run(true, false, [ItemInstance.create(f.items.get_def(&"pet_ember_pup"), 0)])],
		["flag", func() -> void: m.commissions.rep["growers"] = 49, func() -> void: m.commissions.rep["growers"] = 50],
		["cart", func() -> void: m.feats.clear(), func() -> void: m.feats["last_cart"] = 1],
		["tree", func() -> void: m.runs = 49, func() -> void: m.runs = 50],
		["chair", func() -> void: m.flags.erase(String(LogPages.CHAIR)), func() -> void: m.set_flag(LogPages.CHAIR)],     # PAGES-03
	]
	for s: Array in steps:
		(s[1] as Callable).call()
		t.eq(y.sync(m), [] as Array[String], "%s：差一点" % s[0])
		(s[2] as Callable).call()
		t.eq(y.sync(m), [s[0]] as Array[String], "%s：够了" % s[0])
	t.eq([y.sync(m), y.pieces.size(), steps.size() + 1], [[] as Array[String], 14, Yard.PIECES.size()], "十三样都有了")
	m.commissions.rep["growers"] = 0
	y.sync(m)
	t.check(_reload(f).has("flag"), "声望掉了不收回")
	y.note_run(false, false, [ItemInstance.create(f.items.get_def(&"pet_ember_pup"), 0)])
	t.eq(y.pets, 5, "没撤离不算")
	t.eq([49, 50, 99, 100, 150, 200, 900].map(Yard.tree_stage), [0, 0, 0, 1, 2, 3, 3], "树每 50 次长一档，长三次")
	Support.cleanup(PREFIX)


static func run_counting(t: TestCase) -> void:
	t.begin("YARD-01 · 真的记得到：苗圃收一次、出发吃一锅、开一个搜索点；同样的食材换个摆法是同一道")
	var f := _flow()
	T355._open(f)
	f.sync_canteen()
	var berry := f.items.get_def(&"wild_berry")
	var leek := f.items.get_def(&"wild_scallion")
	var y := f.meta.yard
	y.note_pot([berry, leek, leek])
	y.note_pot([leek, berry])
	y.note_pot([berry])
	y.note_pot([])
	t.eq(y.pots, ["wild_berry+wild_scallion", "wild_berry"] as Array[String], "两道")
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		t.check(false, "开不了局")
		return
	var kinds := {}
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and kinds.size() < 2 and not kinds.has(Yard.spot_kind(n)):
			kinds[Yard.spot_kind(n)] = true
			s._tally_search(n)
	var well := MapNode.new()
	well.id = 9001
	well.type = &"search"
	PuzzleSpot.put(well, PuzzleSpot.WELL)
	s._tally_search(well)
	kinds["dry_well"] = true
	var marks: Dictionary = Feats.of_run(s, false).get("marks", {})
	var got: Array = marks.get("spots", [])
	t.eq([got.size(), got.all(func(k: String) -> bool: return kinds.has(k))], [kinds.size(), true], "开过的几种：%s" % [got])
	Support.cleanup(PREFIX)


static func run_backfill(t: TestCase) -> void:
	t.begin("YARD-01 · 旧存档按现有记录补发，只补一次；查不到的（苗圃收过几次）从现在开始记")
	var f := _flow()
	var m := f.meta
	m.runs = 120
	m.extractions = 30
	m.boss_kills = 2
	m.extracted_faces.assign([&"a", &"b", &"c"])
	m.feats["last_cart"] = 1
	m.commissions.rep["growers"] = 80
	m.feat_marks["chests"] = ["mimic"]
	var side := ""
	for ch in f.chapters:
		if SideAreas.is_side(ch):
			side = String(ch.id)
	if side == "":
		var area := (ContentPaths.load_asset("chapters", "empty_market") as ChapterDef)
		f.chapters = f.chapters + ([area] as Array[ChapterDef])
		side = String(area.id)
	for i in 5:
		m.history.append({"outcome": "extracted", "items": ["pet_ember_pup", "salve"], "chapter": side if i == 0 else "free_mode"})
	m.history.append({"outcome": "defeated", "items": ["pet_ember_pup"], "chapter": "free_mode"})
	for i in 10:
		var ids := ["wild_berry", "wild_scallion", "honey_jar", "meat_scrap"].filter(func(k: String) -> bool: return (i + 1) & (1 << ["wild_berry", "wild_scallion", "honey_jar", "meat_scrap"].find(k)) != 0)
		m.canteen.menus.append({"name": "m%d" % i, "cells": ids.map(func(k: String) -> Dictionary: return {"id": k, "x": 0, "y": 0, "rot": 0})})
	f.yard_sync()
	var want := Yard.PIECES.keys().filter(func(k: String) -> bool: return not k in ["garden", "scarecrow", Yard.CHAIR])
	t.eq(Yard.PIECES.keys().filter(m.yard.has), want, "够的都补上，只差小菜地、稻草人和坐过才有的椅子")
	t.eq([m.yard.pets, m.yard.areas, m.yard.harvests, m.feat_marks["spots"]], [5, 1, 0, ["chest"]], "补出来的数")
	f.yard_sync()
	t.eq([m.yard.pets, m.yard.pieces.size()], [5, 11], "再叫一次不重复补")
	t.eq(_reload(f).counted, true, "读档后也不再补")
	Support.cleanup(PREFIX)


static func run_layout(t: TestCase) -> void:
	t.begin("YARD-01 · 摆、转、收、读档：不出界不重叠，转了占格跟着变；读档照原样；坏数据留在棚子里；存不上照旧")
	var f := _flow()
	var y := f.meta.yard
	var bench := _id(y, "bench")
	var cart := _id(y, "cart")
	t.check(f.yard_put(bench, Vector2i(0, 0)), "长凳摆在左上")
	t.check(not f.yard_put(cart, Vector2i(2, 0)), "和长凳重叠：摆不下")
	t.check(not f.yard_put(cart, Vector2i(6, 0)), "出界")
	t.check(f.yard_put(cart, Vector2i(6, 1), 1), "转过来就放得下")
	t.eq(Yard.rect_of(f.meta.yard.piece(cart)), Rect2i(6, 1, 2, 3), "占两宽三高")
	t.check(f.yard_put(bench, Vector2i(0, 0), 1), "原地转，自己占的不算")
	t.eq(f.meta.yard.piece_at(Vector2i(0, 2)).get("kind", ""), "bench", "竖着的长凳")
	t.check(f.yard_put(1, Vector2i(3, 3)) and f.yard_put(1, Vector2i(-1, -1)), "木桶摆上又收起来")
	t.check(not f.yard_put(1, Vector2i(-1, -1)), "已经在棚子里")
	t.eq(_reload(f).to_dict(), f.meta.yard.to_dict(), "读档一样")
	var bad := Yard.from_dict({"pieces": [{"kind": "bench", "at": [7, 4], "rot": 0}, {"kind": "nothing"}, 3, {"kind": "barrel", "at": [0, 0]}, {"kind": "barrel", "at": [0, 0]}, {"kind": "barrel"}], "seen": ["x", "wind", "wind"], "pots": 5})
	t.eq([bad.pieces.size(), bad.pieces.filter(Yard.placed).size(), bad.seen], [3, 1, ["wind"] as Array[String]], "坏数据：出界、重叠的留在棚子里")
	var old := f.meta.yard.to_dict()
	var wall := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	DirAccess.make_dir_recursive_absolute(wall)
	t.check(not f.yard_put(bench, Vector2i(3, 3)), "存不上")
	t.eq(f.meta.yard.to_dict(), old, "院子照旧")
	t.check(not f.yard_seen("wind") and f.meta.yard.seen.is_empty(), "看见的也没记上")
	DirAccess.remove_absolute(wall)
	t.eq([f.yard_seen("wind"), f.yard_seen("wind"), f.yard_seen("nothing"), f.meta.yard.seen], [true, false, false, ["wind"] as Array[String]], "图鉴只记一次")
	Support.cleanup(PREFIX)


static func _now(y: Yard) -> Array:
	return y.happenings().map(func(h: Dictionary) -> String: return h["id"])


static func run_happen(t: TestCase) -> void:
	t.begin("YARD-01 · 八种动静：挨着才有，隔一格、只碰到角没有；旗杆四边要空；空院子有人扫地")
	t.eq(_now(Yard.new()), [Yard.SWEEP], "全空：扫地")
	for id: String in Yard.PAIRS:
		var y := Yard.new()
		var a := _id(y, Yard.PAIRS[id][0])
		var b := _id(y, Yard.PAIRS[id][1])
		y.place(a, Vector2i(0, 0), 0)
		var s := Yard.size_of(Yard.PAIRS[id][0], 0)
		if not y.place(b, Vector2i(s.x, 0), 0):     # 并排放不下就放下面
			y.place(b, Vector2i(0, s.y), 0)
		t.eq(_now(y), [id], "%s：挨着" % id)
		y.shelve(b)
		t.check(y.place(b, Vector2i(s.x, s.y), 0) and _now(y).is_empty(), "%s：只碰到角" % id)
		y.shelve(b)
		t.check(y.place(b, Vector2i(0, s.y + 1), 0) and _now(y).is_empty(), "%s：隔一格" % id)
	var open := Yard.new()
	var flag := _id(open, Yard.FLAG)
	open.place(flag, Vector2i(0, 0), 0)
	t.eq(_now(open), [Yard.WIND], "旗杆在角上：院子外面算空")
	open.place(1, Vector2i(1, 1), 0)
	t.eq(_now(open), [Yard.WIND], "斜对角有东西不碍事")
	open.place(1, Vector2i(1, 0), 0)
	t.eq(_now(open), [], "旁边有东西：没有风")
