## STEWARD-01【照上回再来】：没出过征没有这颗键；不缺两次点击就出发；缺一件、缺两件列差额、挑替代、断开的联动；
## 角色换过照记录选回来；包照上回摆；不花钱、不动锁着的；存读后记录还在；预设要花钱的不重买
extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "steward1"


## 一份「上回」：灰烬地带自由图，带 [param ids]（按序往空处摆），摆完取消、东西都回仓库
static func ready_trip(game: Node, ids: Array) -> void:
	var f: GameFlow = game.flow
	var m := f.meta
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	for item in m.warehouse.items():
		m.warehouse.remove(item.uid)
	m.grant(ids.map(func(id): return f.items.get_def(id)))
	s.show_page(1)
	for item in m.warehouse.items():
		s.carry_in(item.uid)
	s._record_trip()
	m.last_character = s.character().id
	m.history = [{"outcome": "extracted", "character": s.character().id, "chapter": s.chapter().id, "scale": s.scale_id,
		"difficulty": s.difficulty().id}]
	s.cancel()


static func carried_ids(s: Node) -> Array:
	var out: Array = s.carried().map(func(i): return String(i.def.id))
	out.sort()
	return out


static func first(m: MetaState, id: StringName) -> ItemInstance:
	for item in m.warehouse.items():
		if item.def.id == id:
			return item
	return null


static func frame_never_departed(t: TestCase, root: Window) -> void:
	t.begin("STEWARD-01 · 没出过征没有这颗键")
	var game = Fixture._game(root, PREFIX, false)
	game.base().cancel()
	t.check(game.flow.screen == GameFlow.Screen.META and game.base().expedition_board().quick_btn == null, "没有这颗键")
	game.free()
	Support.cleanup(PREFIX)


static func frame_two_clicks(t: TestCase, root: Window) -> void:
	t.begin("STEWARD-01 · 不缺东西：点一下照上回摆好，再点一下出发")
	var game = Fixture._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	var m := f.meta
	ready_trip(game, [&"ration", &"knife", &"whetstone"])
	t.eq((m.last_trip["carry"] as Array).size(), 3, "记下三件")
	t.check(not (m.last_trip["bags"] as Array).is_empty(), "记下带的包")
	var kept := m.last_trip.duplicate(true)
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), f.items)
	t.check(back != null and back.last_trip == kept, "存读后上回的记录还在")
	var funds := m.funds
	var tickets := m.tickets.duplicate()
	game.base().expedition_board().quick_btn.pressed.emit()
	var s = game.base()
	t.check(f.screen == GameFlow.Screen.SETUP and s._page == 2 and s.repeat_sheet == null, "第一下：停在出发前，没有差额单")
	var at := {}
	for item in s.carried():
		at[String(item.def.id)] = [[item.origin.x, item.origin.y], item.rotation]
	for row in kept["carry"]:
		t.eq(at.get(row["id"]), [row["origin"], row["rot"]], "%s 在原位" % row["id"])
	t.check(not s.needs_spawn(), "出生点也选好了")
	t.check(Support.depart(s) and f.run != null, "第二下：出发")
	t.check(m.funds == funds and m.tickets == tickets, "没花钱没用券")
	t.eq(m.last_trip, kept, "又记一遍，和上回一样")
	game.free()
	Support.cleanup(PREFIX)


static func frame_short(t: TestCase, root: Window) -> void:
	t.begin("STEWARD-01 · 缺一件、缺两件：差额单、断开的联动、挑替代、回去整理")
	var game = Fixture._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	var m := f.meta
	ready_trip(game, [&"knife", &"whetstone", &"ration"])
	# 磨刀石挨着小刀，拿走它小刀那条联动就断了
	m.warehouse.remove(first(m, &"whetstone").uid)
	game.base().expedition_board().quick_btn.pressed.emit()
	var s = game.base()
	var sheet: RepeatSheet = s.repeat_sheet
	t.check(sheet != null and s._repeat.missing.size() == 1 and String(s._repeat.missing[0]["row"]["id"]) == "whetstone", "缺一件：弹差额单，写的是它")
	if sheet == null:
		return
	t.eq(s._repeat.missing[0]["links"], [Names.of(f.items.get_def(&"knife"))] as Array[String], "小刀的联动会断")
	t.eq(carried_ids(s), ["knife", "ration"], "其余照摆")
	sheet.go_key.pressed.emit()
	t.check(s.repeat_sheet == null and s._page == 2 and not s.needs_spawn(), "带现有的出发：关窗，停在出发前")
	s.cancel()
	# 缺两件：再拿走口粮，仓库里有一件锁着的和一件能顶的
	m.warehouse.remove(first(m, &"ration").uid)
	m.grant([f.items.get_def(&"vegetable_soup"), f.items.get_def(&"ration")])
	var locked := first(m, &"ration")
	locked.set_locked(true)
	game.base().expedition_board().quick_btn.pressed.emit()
	s = game.base()
	sheet = s.repeat_sheet
	t.eq(s._repeat.missing.map(func(e): return e["why"]).size(), 2, "缺两件")
	var food := -1
	for i in s._repeat.missing.size():
		if s._repeat.missing[i]["row"]["id"] == "ration":
			food = i
	t.check(food >= 0 and s._repeat.missing[food]["why"] == RepeatTrip.LOCKED and m.warehouse.has_item(locked.uid), "锁着的不动，写明锁着")
	t.check(not sheet.pick_key.disabled, "有能顶的：键亮着")
	sheet.pick()
	var subs: Array[ItemInstance] = s._repeat.subs(food)
	t.check(not subs.is_empty() and not subs.has(locked), "列出能顶的，没有锁着的")
	if not subs.is_empty():
		var uid := subs[0].uid
		sheet.toggle(food, uid)
		t.check(s.board.has_item(uid) and not m.warehouse.has_item(uid), "点一下换上")
		sheet.toggle(food, uid)
		t.check(not s.board.has_item(uid) and m.warehouse.has_item(uid), "再点一下放回仓库")
		sheet.toggle(food, uid)
	var total := m.warehouse.item_count()
	var out: int = s.carried().size()
	sheet.tidy_key.pressed.emit()
	t.check(f.screen == GameFlow.Screen.META and game.base().page() == "warehouse", "回去整理：到仓库页")
	t.eq(m.warehouse.item_count(), total + out, "带上的都放回仓库")
	game.free()
	Support.cleanup(PREFIX)


static func frame_changed(t: TestCase, root: Window) -> void:
	t.begin("STEWARD-01 · 角色换过照记录选回来；角色用不了就换成能用的并说明；要花钱的预设不重买")
	var game = Fixture._game(root, PREFIX, true)
	var f: GameFlow = game.flow
	var m := f.meta
	ready_trip(game, [&"ration"])
	var was := String(m.last_trip["character"])
	var others: Array = f.characters.filter(func(c): return String(c.id) != was)
	m.last_character = others[0].id
	f.new_run(true)
	var s = game.base()
	t.check(String(s.character().id) == was and s._repeat.notes.is_empty(), "选回上回的角色")
	s.cancel()
	var shut: Array = others.filter(func(c): return not s._characters.has(c) or s.lock_reason(c) != "")
	m.last_trip["character"] = String(shut[0].id) if not shut.is_empty() else "gone"
	f.new_run(true)
	s = game.base()
	t.check(s.character() != null and s.repeat_sheet != null and s._repeat.notes.size() >= 1, "用不了：换一个并说明 %s" % [s._repeat.notes])
	s.cancel()
	m.last_trip["character"] = was
	f.new_run(true)
	s = game.base()
	var paid: Array = s._preset_list().filter(func(d): return d.is_paid())
	s.cancel()
	t.check(not paid.is_empty(), "有要花钱的预设")
	if not paid.is_empty():
		m.funds = 9999
		m.last_trip["preset"] = String(paid[0].id)
		f.new_run(true)
		s = game.base()
		t.check(s.preset() == null and m.funds == 9999 and s._repeat.notes.size() == 1, "没有重买，写在差额里")
		s.cancel()
	game.free()
	Support.cleanup(PREFIX)
