## USE-01（docs/plans/2026-12-24-what-is-it-for.md）：一件东西哪里用得到 —— 悬浮窗的图标行、展开、跳转、仓库筛选
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Camp := preload("res://tests/ui/test_camp_tidy_01.gd")
const PICKS := 60


static func _full() -> GameFlow:
	var f := Camp.all_open()
	f.smith_recipes = SmithRecipeDef.load_all()
	return f


## 开得差不多的营地：科技点了一半，接着两份交货的委托，一份菜谱、一份酿酒方子，带着冻鱼
static func _camp() -> GameFlow:
	var f := _full()
	for i in f.tech_defs.size():
		if i % 2 == 0:
			f.meta.tech_levels[String(f.tech_defs[i].id)] = 1
	f.meta.facility_levels[Smithy.ID] = 2
	f.meta.canteen.menus.append({"name": "试菜", "cells": [{"id": "wild_honey", "at": [0, 0], "rot": 0}]})
	f.meta.canteen.barrel.recipes["honey_mead"] = [{"id": "wild_honey", "x": 0, "y": 0, "rot": 0}]
	f.meta.commissions.entries.clear()
	for d in Commissions.defs():
		if d.stages[0].goal == &"hand_in" and f.meta.commissions.entries.size() < 2:
			f.meta.commissions.entries[String(d.id)] = {"state": "taken", "progress": 0}
	f.meta.cargo = {"id": String(Cargo.FISH), "chapter": "x"}
	return f


## 把这一种放进空仓库，到各页自己的规矩里试一遍
static func _by_hand(f: GameFlow, def: ItemDef, got: Dictionary) -> Dictionary:
	var m := f.meta
	var out := {}
	var one := ItemInstance.create(def, 0)
	one.uid = m.allocate_uid()
	m.warehouse.try_add(one)
	for row in f.item_uses()._found(def)["rows"]:
		if row["kind"] != ItemUses.COMMISSION or row["tracked"]:     # 没接的委托不在这张表里
			got["%s:%s" % [row["kind"], row["id"]]] = true
	var note := func(kind: StringName, id: StringName) -> void: out["%s:%s" % [kind, id]] = true
	for r in f.smith_recipes:
		if Smithy.knows(m, r) and r.level <= Smithy.level(m) and Smithy.line_keys(r).any(func(k: String) -> bool: return Smithy.line_choices(m, r, k).has(one)):
			note.call(ItemUses.CHARM if r.group == SmithRecipeDef.CHARM else ItemUses.SMITHY, r.id)
	for d in f.tech_defs:
		if TechService.prereqs_met(m, d) and TechService.can_submit(m, d, def):
			note.call(ItemUses.TECH, d.id)
	for id in m.commissions.taken():
		var c := Commissions.def(id)
		if c.stages[0].goal == &"hand_in" and Commissions.hand_in_choices(m, c, 0).has(one):
			note.call(ItemUses.COMMISSION, id)
	if Alchemy.can_dissolve(one):
		note.call(ItemUses.ALCHEMY, &"")
	if def.id == &"wild_honey":     # 写进菜谱、方子的那一种
		note.call(ItemUses.CANTEEN, &"0")
		note.call(ItemUses.BREW, &"honey_mead")
	else:
		if BrewBarrel.accepts(def):
			note.call(ItemUses.BREW, &"")
		if m.canteen.stash(ItemInstance.create(def, 0)):
			note.call(ItemUses.CANTEEN, &"")
	if Cargo.icy(def):
		note.call(ItemUses.CARGO, Cargo.FISH)
	m.warehouse.remove(one.uid)
	for it: ItemInstance in m.canteen.store.items():
		m.canteen.store.remove(it.uid)
	return out


static func run_matches(t: TestCase) -> void:
	t.begin("USE-01 · 抽 60 种：列出来的和各页自己认的逐条一致；一处都没有的没有图标")
	var f := _camp()
	var ids: Array = f.items.ids(true)
	Ids.sort(ids)
	var stuff := ids.filter(func(id: Variant) -> bool: return [&"material", &"component", &"ingredient"].any(func(tag: StringName) -> bool: return f.items.get_def(StringName(String(id))).tags.has(tag)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1224
	var table: Array[String] = []
	var lit := 0
	for i in PICKS:
		var from: Array = stuff if i % 2 == 0 else ids     # 一半从材料、零件、食材里抽
		var pick: Variant = from[rng.randi_range(0, from.size() - 1)]
		stuff.erase(pick)
		ids.erase(pick)
		var def := f.items.get_def(StringName(String(pick)))
		var got := {}
		var want := _by_hand(f, def, got)
		var a := want.keys()
		var b := got.keys()
		a.sort()
		b.sort()
		t.eq(b, a, "%s" % def.id)
		lit += int(not b.is_empty())
		table.append("| %s | %s | %s |" % [def.display_name, "、".join(b), "一致" if a == b else "不一致"])
	t.check(lit * 2 > PICKS, "多数有用处（%d）" % lit)
	var file := OS.get_environment("USE_01_TABLE")
	if file != "":
		FileAccess.open(file, FileAccess.WRITE).store_string("\n".join(table) + "\n")


static func run_rows(t: TestCase) -> void:
	t.begin("USE-01 · 展开：追踪的在最前，做得起的在差料的前面，最多六条；差几份和料补上以后对得上；没见过的只说一句")
	var f := _camp()
	var honey := f.items.get_def(&"wild_honey")
	var got := f.item_uses().rows_of(honey)
	t.check(got["rows"].any(func(r: Dictionary) -> bool: return r["kind"] == ItemUses.CANTEEN and r["name"] == "试菜" and r["short"] == 1), "菜谱：差一份")
	t.check(got["rows"].any(func(r: Dictionary) -> bool: return r["kind"] == ItemUses.BREW and r["id"] == &"honey_mead"), "酿酒方子")
	f.meta.canteen.stash(ItemInstance.create(honey, 0))
	t.check(f.item_uses().rows_of(honey)["rows"].any(func(r: Dictionary) -> bool: return r["name"] == "试菜" and r["short"] == 0), "有了就齐了")
	var best := {}
	var wide: ItemDef = null
	for id in f.items.ids(true):
		var def := f.items.get_def(StringName(String(id)))
		var n: int = f.item_uses()._found(def)["rows"].size()
		if n > int(best.get("n", 0)):
			best["n"] = n
			wide = def
	f.meta.funds = 100000
	var tracked := &""
	for row in f.item_uses()._found(wide)["rows"]:
		if row["kind"] == ItemUses.TECH:
			tracked = row["id"]
	f.meta.tracked_tech = tracked
	for i in 6:
		f.meta.warehouse.admit(ItemInstance.create(wide, 0))
	var rows: Array = f.item_uses().rows_of(wide)["rows"]
	t.eq(rows.size(), ItemUses.MOST, "%s 用处最多（%d），列六条" % [wide.id, best["n"]])
	t.eq(f.item_uses().rows_of(wide)["rest"], int(best["n"]) - ItemUses.MOST, "余下的报个数")
	if tracked != &"":
		t.check(rows[0]["tracked"], "追踪的最前")
	var last := [0]
	for row in rows:
		if row["tracked"] or row["id"] == &"":
			continue
		var now := int(int(row["short"]) > 0 or int(row["funds"]) > 0)
		t.check(now >= last[0], "做得起的在前")
		last[0] = now
		if row["kind"] == ItemUses.SMITHY:
			var why := Smithy.can_forge(f.meta, SmithRecipeDef.find(f.smith_recipes, row["id"]), f.items)
			t.eq(why == UiText.t("smithy.missing"), int(row["short"]) > 0, "差不差和铁匠铺说的一样：%s" % row["id"])
	var fresh := _full()
	var locked := fresh.smith_recipes.filter(func(r: SmithRecipeDef) -> bool: return not Smithy.knows(fresh.meta, r))
	t.check(not locked.is_empty(), "新营地有没学会的配方")
	for r: SmithRecipeDef in locked:
		for key in r.inputs:
			var out := fresh.item_uses().rows_of(fresh.items.get_def(StringName(String(key))))
			t.check(out["more"] and not out["rows"].any(func(x: Dictionary) -> bool: return x["id"] == r.id), "%s 不剧透，只说还有别的用处" % r.id)


static func _tip(s: Control) -> HoverTip:
	var tips := s.find_children("*", "HoverTip", true, false)
	return tips[0] if not tips.is_empty() else null


static func frame_tip(t: TestCase, root: Window) -> void:
	t.begin("USE-01 · 悬浮窗：图标行 0.05 秒内出来；固定后展开；每种用处点一次都到得了；不在营地不展开；三档字号都放得下")
	var f := _camp()
	UseRows.source = f.item_uses
	f.meta.warehouse.set_page_count(8)
	for id in f.items.ids(true):     # 仓库塞得满满的
		f.meta.warehouse.admit(ItemInstance.create(f.items.get_def(StringName(String(id))), 0))
	print("USE-01 仓库里 %d 件" % f.meta.warehouse.items().size())
	var s: Control = W178._screen(f, root)
	var slow := 0
	var goes := {}
	for id in f.items.ids(true):
		var def := f.items.get_def(StringName(String(id)))
		var t0 := Time.get_ticks_usec()
		var rows: Array = f.item_uses().kinds_of(def)
		slow = maxi(slow, Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		var full: Array = f.item_uses().rows_of(def)["rows"]
		var took := Time.get_ticks_usec() - t0
		if took > int(goes.get("ms", 0)):
			goes["ms"] = took
			goes["who"] = String(def.id)
		for row in full:
			if row["id"] != &"" or row["kind"] == ItemUses.ALCHEMY:
				goes.get_or_add(row["kind"], [def, row])
		t.check(rows.size() > 0 or full.is_empty(), "图标和展开说的是一回事")
	print("USE-01 最慢的一种：图标 %d 微秒、展开 %d 微秒（%s）" % [slow, goes["ms"], goes["who"]])
	t.check(slow < 50000 and int(goes["ms"]) < 250000, "最慢的一种：图标 %d 微秒、展开 %d 微秒" % [slow, goes["ms"]])     # 展开只在点开时算一次；全套四份一起跑时会慢几倍
	var tip := HoverTip.new()
	s.add_child(tip)
	var land := {ItemUses.SMITHY: "smithy", ItemUses.CHARM: "smithy", ItemUses.TECH: "tech", ItemUses.CANTEEN: "canteen", ItemUses.BREW: "canteen",
		ItemUses.ALCHEMY: "alchemy", ItemUses.COMMISSION: "commissions", ItemUses.CARGO: "commissions"}
	for kind in ItemUses.KINDS:
		t.check(goes.has(kind), "有东西用得到：%s" % kind)
		if not goes.has(kind):
			continue
		s.show_tab("expedition")
		var row: Dictionary = goes[kind][1]
		tip.show_kind(goes[kind][0], Vector2(300, 100))
		t.check(tip._panel.uses.icons().has(kind), "图标亮着：%s" % kind)
		tip.pin(tip._panel)
		var line := tip._panel.uses.get_node_or_null("Use_%s_%s" % [kind, row["id"]])
		t.check(line != null and tip._panel.uses.icons().is_empty(), "展开成一列：%s" % kind)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		line.gui_input.emit(click)
		t.eq(s.page(), land[kind], "点了到那一页：%s" % kind)
		match kind:
			ItemUses.SMITHY, ItemUses.CHARM:
				t.eq(s._smithy._open, row["id"], "那一张开着")
			ItemUses.TECH:
				t.eq(s.tech_panel().selected(), row["id"], "那一项选中")
			ItemUses.BREW:
				t.check(s._canteen.brew.visible, "酿桶那一面")
			ItemUses.CARGO:
				t.eq(s._commissions.sub(), "cargo", "捎货那一栏")
	var honey := f.items.get_def(&"wild_honey")
	for size: StringName in GameSettings.TEXT_SIZES:
		UiTheme.with_text_size(size, func() -> void:
			var big := HoverTip.new()
			s.add_child(big)
			big.show_kind(honey, Vector2(300, 100))
			big.pin(big._panel)
			var uses := big._panel.uses
			t.check(uses.get_child_count() >= 2 and uses.get_combined_minimum_size().x <= HoverTip.scaled(HoverTip.MAX_WIDTH) + 1.0, "%s 放得下" % size)
			big.queue_free())
	s.queue_free()
	UseRows.follow = Callable()     # 离开营地
	var away := HoverTip.new()
	root.add_child(away)
	away.show_kind(honey, Vector2(300, 100))
	away.pin(away._panel)
	t.check(away._panel.uses.visible and not away._panel.uses.icons().is_empty(), "局内：只有图标行，固定了也不展开")
	away.queue_free()
	UseRows.source = Callable()


static func frame_filter(t: TestCase, root: Window) -> void:
	t.begin("USE-01 · 仓库筛选【眼下用得到】：追踪的科技、接下的委托、摆法册里的；交掉、换追踪跟着变；清除一起清；存档照旧")
	var f := _camp()
	var target: TechDef = null
	for d in f.tech_defs:
		if TechService.prereqs_met(f.meta, d) and TechService.needed(f.meta, d).values().any(func(n: int) -> bool: return n > 0):
			target = d
			break
	var ore := StringName(String(TechService.needed(f.meta, target).keys()[0]))
	f.meta.tracked_tech = target.id
	f.meta.tech_levels[String(MetaState.LayoutBook.TECH)] = 1
	f.meta.layout_book.pages.append({"name": "一", "rows": [{"id": "shortsword", "origin": [0, 0], "rot": 0}]})
	for id: StringName in [ore, &"shortsword", &"honey_mead"]:
		f.meta.warehouse.admit(ItemInstance.create(f.items.get_def(id), 0))
	var s: Control = W178._screen(f, root)
	s.show_tab("warehouse")
	var tools: WarehouseTools = s.warehouse_tools()
	var shelf: WarehousePages = s.shelf()
	var pass_ := func(id: StringName) -> bool: return shelf.matches(ItemInstance.create(f.items.get_def(id), 0))
	tools.now_btn.button_pressed = true
	tools.now_btn.pressed.emit()
	t.check(shelf.filtering() and pass_.call(ore) and pass_.call(&"shortsword") and not pass_.call(&"honey_mead"), "只露用得到的")
	var c := Commissions.def(f.meta.commissions.taken()[0])
	t.check(f.items.ids(true).any(func(id: Variant) -> bool: return Commissions.hand_in_fits(c.stages[0], f.items.get_def(StringName(String(id)))) and pass_.call(StringName(String(id)))), "委托要的也算")
	f.meta.tracked_tech = &""
	f.meta.layout_book.pages.clear()
	f.meta.changed.emit()
	t.check(not pass_.call(&"shortsword") and tools.now_btn.button_pressed, "没人要了就灰掉，筛选还开着")
	tools.clear()
	t.check(not shelf.filtering() and not tools.now_btn.button_pressed, "清除：一起清")
	var before := JSON.stringify(f.meta.to_dict())
	f.item_uses().rows_of(f.items.get_def(ore))
	t.eq(JSON.stringify(f.meta.to_dict()), before, "查一遍什么也不动")
	var back := MetaState.from_dict(JSON.parse_string(before), f.items)
	f.meta = back
	t.check(not f.item_uses().kinds_of(f.items.get_def(ore)).is_empty(), "读档以后照查")
	s.queue_free()
