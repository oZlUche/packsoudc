## RETURN-01【收拾】（docs/plans/2026-12-24-back-home.md）：每一类每种做法各走一次；五种要留的都挑得出来；仓库满了整张不动；
## 全部退回以后仓库、钱、尘和进来前一样；价钱和一件件做的一样；读档不重复入账
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "user://return_01"
const T := preload("res://core/meta/home_tidy.gd")
## 每一类放两件
const BROUGHT := {&"gear": [&"broadsword", &"knife"], &"material": [&"iron_ore", &"copper_ore"], &"food": [&"red_berry_cluster", &"red_berry_cluster"], &"treasure": [&"silver_goblet", &"silver_goblet"],
	&"bag": [&"fanny_pack", &"fanny_pack"], &"other": [&"bandage", &"bandage"]}


## 一份回了营的存档：棋盘上摆着 [param ids]（包先铺），图鉴都见过
static func _home(ids: Array, had: GameFlow = null) -> GameFlow:
	var f := had if had != null else NodeTrial.new_flow(PREFIX)
	f.meta = GameFlow.new_meta(f.meta_rules)
	f.home_done = {}
	Support.pass_tutorials(f)
	f.meta.extractions = T.NEED
	f.meta.commissions.gated = false
	f.meta.commissions.grants[String(Canteen.ID)] = true
	f.meta.commissions.grants[String(Alchemy.ID)] = true
	f.meta.funds = 50
	f.meta.dust = 7
	f.meta.board = GridInventory.new(Vector2i(14, 14), MetaState.BOARD_ID, false)
	for id: StringName in ids:
		var def := f.items.get_def(id)
		if def == null:
			push_error("没有 %s" % id)
			continue
		var it := ItemInstance.create(def, 0)
		it.uid = f.meta.allocate_uid()
		f.meta.codex[String(id)] = 99
		f.meta.board.try_add(it, true)
	return f


static func _all() -> Array:
	var ids := []
	for kind: StringName in BROUGHT:
		ids.append_array(BROUGHT[kind])
	return ids


static func _json(meta: MetaState) -> String:
	var d := meta.to_dict()
	d.erase("home_ways")
	d.erase("coach_done")     # 学会了「置入」，退回也算学过
	return JSON.stringify(d)


static func _piles(f: GameFlow) -> Dictionary:
	return T.piles(f.meta, f.tech_defs)


static func run_ways(t: TestCase) -> void:
	t.begin("每一类每种做法各走一次：价钱、尘和一件件做的一样；退回以后存档一字不差")
	var tried := 0
	var f := _home([])
	var other := _home([])
	for kind: StringName in T.KINDS:
		f = _home(BROUGHT[kind], f)
		var pile: Array = _piles(f)["piles"].get(kind, [])
		t.eq(pile.size(), 2, "%s 归成一摞" % kind)
		for way: StringName in T.ways_for(kind, pile, f.home_open()):
			tried += 1
			var tag := "%s %s" % [kind, way]
			f = _home(BROUGHT[kind], f)
			pile = _piles(f)["piles"][kind]
			var hand := _by_hand(other, BROUGHT[kind], kind, way)
			var before := _json(f.meta)
			var worth := T.worth(f.meta, pile, way, f.sell_ratio(), f.items)
			var got := f.tidy_home({kind: way})
			t.check(got["ok"] and f.meta.board.item_count() == 0, "%s 做完了" % tag)
			t.eq([f.meta.funds, f.meta.dust], [hand[0], hand[1]], "%s 和手动做的一样" % tag)
			t.eq([got["funds"], got["dust"]], [worth["funds"], worth["dust"]], "%s 先写的就是得到的" % tag)
			t.eq([f.meta.warehouse.item_count(), f.meta.canteen.store.item_count(), f.meta.rack.items().size()], hand[2], "%s 东西去了该去的地方" % tag)
			t.eq(f.meta.home_ways, {} if way == T.STORE else {String(kind): String(way)}, "%s 记住了" % tag)
			t.check(f.undo_home(), "%s 退得回" % tag)
			t.eq(_json(f.meta), before, "%s 退回以后一字不差" % tag)
			t.check(not f.undo_home(), "只退一次")
	t.check(tried >= 16, "走了 %d 种" % tried)


## 一件件手动做：返回 [钱, 尘, [仓库, 食材仓库, 包架件数]]
static func _by_hand(f: GameFlow, ids: Array, kind: StringName, way: StringName) -> Array:
	_home(ids, f)
	var uids: Array = f.meta.board.items().map(func(i: ItemInstance) -> int: return i.uid)
	for uid: int in uids:
		var it := f.meta.board.remove(uid)
		if kind == T.BAG:
			f.meta.put_bag(it)
		elif way == T.CANTEEN:
			f.meta.canteen.stash(it)
		else:
			f.meta.warehouse.try_add(it, true)
	if way == T.SELL and kind == T.BAG:
		for uid: int in uids:
			f.sell_bag(uid)
	elif way == T.SELL:
		f.sell_selected(uids)
	elif way == T.DUST:
		f.dissolve_items(uids)
	return [f.meta.funds, f.meta.dust, [f.meta.warehouse.item_count(), f.meta.canteen.store.item_count(), f.meta.rack.items().size()]]


static func run_keep(t: TestCase) -> void:
	t.begin("五种要留的都挑出来，别的都卖它们也只放仓库；凑够了的不再留")
	var f := _home([&"broadsword", &"broadsword", &"knife", &"iron_ore", &"iron_ore", &"iron_ore", &"copper_ore", &"iron_spear"])
	var by := {}
	for it: ItemInstance in f.meta.board.items():
		(by.get_or_add(it.def.id, []) as Array).append(it)
	(by[&"broadsword"][0] as ItemInstance).set_locked(true)
	f.meta.toggle_favorite(&"knife")
	f.meta.codex["iron_spear"] = 1
	var tech := TechDef.new()
	tech.id = &"t"
	var tier := TechTier.new()
	tier.items = {"iron_ore": 2}
	tech.tiers.assign([tier])
	f.tech_defs.append(tech)
	f.meta.tracked_tech = &"t"
	var top: ItemDef = null
	for id: StringName in f.items.ids():
		var d := f.items.get_def(id)
		if d.rarity >= T.LEGENDARY and T.kind_of(d) == T.GEAR and not d.is_unique() and top == null:
			top = d
	var great := ItemInstance.create(top, 0)
	great.uid = f.meta.allocate_uid()
	f.meta.codex[String(top.id)] = 9
	f.meta.board.try_add(great, true)
	var whys := {}
	for row: Dictionary in _piles(f)["keep"]:
		whys[row["why"]] = int(whys.get(row["why"], 0)) + 1
	t.eq(whys, {"locked": 1, "favorite": 1, "needed": 2, "first": 1, "legendary": 1}, "各挑出几件")
	var got := f.tidy_home({T.GEAR: T.SELL, T.MATERIAL: T.SELL})
	t.eq([got["sold"], got["stored"]], [3, 6], "只卖了不用留的：一把大剑、一块铁矿、一块铜矿")
	t.check(f.meta.warehouse.has_item(great.uid), "传说的在仓库")
	f.undo_home()
	f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(&"iron_ore"), 0), true)
	f.meta.warehouse.try_add(_with_uid(f, &"iron_ore"), true)
	t.eq((_piles(f)["keep"] as Array).filter(func(r: Dictionary) -> bool: return r["why"] == "needed").size(), 0 if f.meta.warehouse.items().size() >= 2 else 1, "仓库里有了就不再留")


static func _with_uid(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id), 0)
	it.uid = f.meta.allocate_uid()
	return it


static func run_hand_in(t: TestCase) -> void:
	t.begin("手上委托要交的也留：只留还差的那几件")
	var f := _home([&"iron_ore", &"iron_ore", &"iron_ore", &"iron_ore", &"iron_ore"])
	var picked: CommissionDef = null
	for d: CommissionDef in Commissions.defs():
		if picked == null and d.stages.size() > 0 and d.stages[0].goal == &"hand_in" and Commissions.hand_in_fits(d.stages[0], f.items.get_def(&"iron_ore")):
			picked = d
	if picked == null:
		t.uncovered("没有收铁矿的委托")
		return
	f.meta.commissions.entries[String(picked.id)] = {"state": "taken", "progress": 0}
	var need := Commissions.hand_in_need(f.meta, picked, 0)
	t.check(f.meta.commissions.taken().has(picked.id), "接着 %s" % picked.id)
	t.eq((_piles(f)["keep"] as Array).size(), mini(need, 5), "留 %d 件" % need)


static func run_full(t: TestCase) -> void:
	t.begin("仓库满了：说清差几格，整张不动，钱和尘也不动；腾出来就能收")
	var f := _home(_all())
	f.meta.warehouse.set_page_count(1)
	while f.meta.warehouse.try_add(_with_uid(f, &"copper_ore"), true):
		pass
	var before := _json(f.meta)
	var got := f.tidy_home({T.GEAR: T.STORE, T.TREASURE: T.SELL, T.MATERIAL: T.DUST})
	var cells := 0
	for id: StringName in BROUGHT[&"gear"] + BROUGHT[&"food"] + BROUGHT[&"other"]:
		cells += f.items.get_def(id).shape.cell_count()
	t.eq([got["ok"], got["short"]], [false, cells], "差几格")
	t.eq(_json(f.meta), before, "整张不动")
	t.check(f.home_done.is_empty() and f.meta.home_ways.is_empty(), "没做成，也没记住")
	for it: ItemInstance in f.meta.warehouse.items():
		f.meta.warehouse.remove(it.uid)
	t.check(f.tidy_home({})["ok"], "腾出来就能收")


static func run_undo(t: TestCase) -> void:
	t.begin("退回：六类混着做；动过收进去的东西、花掉了钱、离开这一页，就退不回；读档不重复入账")
	var ways := {T.GEAR: T.SELL, T.MATERIAL: T.DUST, T.FOOD: T.CANTEEN, T.TREASURE: T.SELL, T.BAG: T.SELL}
	var f := _home(_all())
	var before := _json(f.meta)
	t.check(f.tidy_home(ways)["ok"], "做完")
	var after := _json(f.meta)
	var read := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	var again := NodeTrial.new_flow(PREFIX + "_again")
	again.meta = read
	t.eq([again.meta.funds, again.meta.dust, again.meta.warehouse.item_count(), again.meta.has_pending_board()], [f.meta.funds, f.meta.dust, f.meta.warehouse.item_count(), false], "读回来就是做完的样子")
	t.check(not again.can_undo_home() and not again.tidy_home(ways)["ok"], "没有第二回")
	t.eq(again.meta.home_ways.size(), 5, "五摞的做法都记着，放仓库的不记")
	t.check(f.undo_home() and _json(f.meta) == before, "一次退回")
	f.tidy_home(ways)
	t.eq(_json(f.meta), after, "再做一次还是那样")
	var kept: ItemInstance = f.meta.warehouse.items()[0]
	f.meta.warehouse.remove(kept.uid)
	t.check(not f.can_undo_home(), "收进去的那件不在了")
	f.meta.warehouse.try_add(kept)
	t.check(f.can_undo_home(), "放回去又行了")
	f.meta.funds = 0
	t.check(not f.can_undo_home(), "钱花掉了")

	f = _home(_all())
	f.tidy_home(ways)
	f._go(GameFlow.Screen.META)
	t.check(not f.can_undo_home(), "离开这一页")
	f = _home(_all())
	f.meta.extractions = T.NEED - 1
	t.check(not HomeTidy.ready(f.meta) and not f.tidy_home({})["ok"], "不到 8 次成功撤离没有")
	f.meta.extractions = T.NEED
	f.meta.board = null
	t.check(not HomeTidy.ready(f.meta), "没带东西回来也没有")
	NodeTrial.remove_saves(f)


static func run_twenty(t: TestCase) -> void:
	t.begin("连做二十趟、能卖的全卖：该留的一件没卖；点击少七成以上")
	var f := _home([])
	var pool := f.items.ids().filter(func(id: StringName) -> bool: return not f.items.get_def(id).is_unique() and f.items.get_def(id).shape.cell_count() <= 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	var hands := 0
	for run in 20:
		var ids := []
		for i in 24:
			ids.append(pool[rng.randi() % pool.size()])
		f = _home(ids, f)
		for id: StringName in ids:
			f.meta.codex[String(id)] = rng.randi_range(1, 9)
		var keep: Array = _piles(f)["keep"]
		var n := f.meta.board.item_count()
		var got := f.tidy_home({T.GEAR: T.SELL, T.MATERIAL: T.SELL, T.FOOD: T.SELL, T.TREASURE: T.SELL, T.BAG: T.SELL, T.OTHER: T.SELL})
		if not got["ok"]:
			continue
		hands += n
		for row: Dictionary in keep:
			var uid: int = (row["inst"] as ItemInstance).uid
			if not f.meta.warehouse.has_item(uid) and f.meta.rack.get_item(uid) == null:
				bad += 1
	t.eq(bad, 0, "该留的一件没卖")
	t.check(hands > 200 and 20.0 * 2.0 <= 0.3 * hands, "手动至少点 %d 下，收拾点 40 下" % hands)
	NodeTrial.remove_saves(f)
