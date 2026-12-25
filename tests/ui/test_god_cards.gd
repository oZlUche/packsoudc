## 神牌图鉴（万神院稿）：战绩怎么记、原牌和升级版并成一张、筛选、翻面、字不裸
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")
const PREFIX := "god_cards"


static func run_tally(t: TestCase) -> void:
	t.begin("神牌战绩：一局选几次只算一局；撤离、打赢首领撤离各记；不是神牌的不记；存档读回一样")
	var rules := LevelRules.load_rules()
	var book := {}
	var one := func(outcome: StringName, reason: StringName, cards: Array[Dictionary], cleared := false) -> void:
		var r := RunResult.new()
		r.outcome = outcome
		r.reason = reason
		r.boss_cleared = cleared
		r.cards = cards
		CardTally.add(book, r, rules)
	one.call(&"extracted", &"boss", [{"id": &"god_sun_noon", "count": 3}, {"id": &"card_carry", "count": 1}] as Array[Dictionary], true)
	one.call(&"extracted", &"extract", [{"id": &"god_sun_noon", "count": 1}] as Array[Dictionary])
	one.call(&"extracted", &"extract", [{"id": &"god_sun_noon", "count": 1}] as Array[Dictionary], true)     # CHK-1225-25：暂不撤离，从别的撤离点出去
	one.call(&"defeated", &"boss_lost", [{"id": &"god_sun_noon", "count": 1}] as Array[Dictionary])
	t.eq(CardTally.of(book, &"god_sun_noon"), [6, 4, 3, 2] as Array[int], "选 6 次、4 局、撤离 3、通关 2")
	t.eq(book.size(), 1, "只记神牌")
	t.eq(CardTally.from_save(JSON.parse_string(JSON.stringify(book))), book, "读回一样")


static func frame_window(t: TestCase, root: Window) -> void:
	t.begin("神牌图鉴：原牌升级版一张；筛选；翻面；开战绩才有排序；字不裸")
	var f := Support.flow(TestSupport.load_content("free_mode"), PREFIX)
	f.meta.card_tally = {"god_sun_sunbath_up": [2, 2, 1, 0], "god_sun_noon": [9, 4, 1, 1]}
	var host := Control.new()
	root.add_child(host)
	var w := GodCardsWindow.open(host, f, &"sun")
	var all := w.grid.get_child_count()
	t.eq(all, GodCardsWindow.groups(&"sun").size(), "一组一张")
	t.check(w.grid.get_children().all(func(c: Node) -> bool: return (c as GodCardTile).versions.size() <= 2), "最多两面")
	var tile := w.grid.get_node("God_god_sun_sunbath") as GodCardTile
	tile.pressed.emit()
	t.eq(tile.card(), &"god_sun_sunbath_up", "点一下翻到升级版")
	tile.pressed.emit()
	t.eq(tile.card(), &"god_sun_sunbath", "再点翻回来")
	w.filter = "used"
	w.refresh()
	t.eq(w.listed().map(func(e: Array) -> StringName: return e[0][e[1]]).size(), 2, "选过的两张")
	t.eq((w.grid.get_node("God_god_sun_sunbath") as GodCardTile).card(), &"god_sun_sunbath_up", "只选过升级版：翻在升级版那面")
	t.check(not w._sort_row.visible, "没开战绩没有排序")
	w.toggle_stats()
	w.sort_by = "picks"
	w.refresh()
	t.eq((w.grid.get_child(0) as GodCardTile).card(), &"god_sun_noon", "按次数：选得最多的在前")
	t.eq(Bare.audit(w, "god_cards"), [] as Array[String], "字不裸")
	w.close()
	host.free()
	Support.cleanup(PREFIX)
