## SCAV-MOVE-01：拾荒者【拆东补西】【物尽其用】
extends RefCounted

const Ledger := preload("res://tests/run/test_p02_ledger.gd")
const Roles := preload("res://core/run/role_rules.gd")
const Transfer := preload("res://core/run/salvage_transfer.gd")


## 一局站在出生点的拾荒者，身上只有一块 9×9 的空棋盘
static func _run(retain := 0) -> RunState:
	var r: RunState = Ledger.Preview._run(Ledger.Base._content(), 5)
	r.pick_spawn(r.map.entry_ids[0])
	r.character_id = &"scavenger"
	for it: ItemInstance in r.board.items():
		if not it.def.is_bag:
			r.board.remove(it.uid)
	var home := r.board
	r.board = GridInventory.new(Vector2i(9, 9), home.id)
	LevelModule.of(r).taken["card_scavenger_transfer"] = 1
	if retain > 0:
		LevelModule.of(r).taken["card_scavenger_retain"] = retain
	return r


## 放上一件带这几条词条的（没有 = 没词条）
static func _put(r: RunState, id: StringName, ids: Array[String] = [], src := "loot") -> ItemInstance:
	var it := ItemInstance.create(r.items.get_def(id))
	if not ids.is_empty():
		it.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": src, "slots": ids.size(), "rolls": ids.map(func(k: String) -> Dictionary:
			return {"id": k, "value": ItemAffixes.value_of(StringName(k), it.def, ItemAffixes.rules(), ItemAffixes.stat_for(it.def, src))})}
	r.board.try_add(it)
	return it


static func _at(rows: Array[Dictionary], id: String, at: int) -> Dictionary:
	for row in rows:
		if row["gain"]["id"] == id and int(row["target_index"]) == at:
			return row
	return {}


static func _damage(r: RunState, it: ItemInstance) -> int:
	return r.compile_player(true).item_of(it.uid).stats.total_int_of(BattleStats.DAMAGE)


static func run_options(t: TestCase) -> void:
	t.begin("SCAV-MOVE-01 · 哪些能移、移到哪")
	var r := _run()
	var from := _put(r, &"grand_magus_staff", ["flat", "edge"])
	var to := _put(r, &"bone_spear", ["pct"])
	var shield := _put(r, &"tower_shield", ["flat"])
	var rows := ScavengerRun.options(r, from, to)
	t.check(not _at(rows, "flat", 0).is_empty() and not _at(rows, "flat", 1).is_empty(), "数值条：盖住第一条、放进空位都行")
	t.check(not _at(rows, "edge", 1).is_empty(), "贴边也在词条表里，也能移")
	t.eq(ScavengerRun.options(r, from, shield).size(), 0, "武器的词条不能移给盾")
	t.eq(ScavengerRun.options(r, from, from).size(), 0, "不能移给自己")
	var spaced := _put(r, &"bone_broadsword", ["room"])
	t.check(_at(ScavengerRun.options(r, from, spaced), "edge", 1).is_empty(), "已有留白的，贴边不能再占空位（复杂条上限）")
	t.check(not _at(ScavengerRun.options(r, from, spaced), "edge", 0).is_empty(), "盖住留白就行")
	t.eq(ScavengerRun.sources(r).has(from), true, "列得出能取的装备")
	LevelModule.of(r).taken.erase("card_scavenger_transfer")
	t.eq(ScavengerRun.sources(r).size(), 0, "没有这张牌就没有入口")
	r.dispose()


static func run_table(t: TestCase) -> void:
	t.begin("SCAV-MOVE-01 · 能移什么看词条表")
	var old := ItemAffixes.rules()
	var rules := old.duplicate(true)
	rules["candidates"]["pct"]["exclusive"] = true
	ItemAffixes.set_rules_for_test(rules)
	t.check(not Transfer.is_ordinary("pct") and Transfer.is_ordinary("flat") and not Transfer.is_ordinary("nothing"), "来源独占的不算普通词条，表里没有的也不算")
	ItemAffixes.set_rules_for_test(old)


static func run_take(t: TestCase) -> void:
	t.begin("SCAV-MOVE-01 · 移入、再移先恢复、读档还在")
	var r := _run()
	var a := _put(r, &"battle_axe", ["flat"])
	var b := _put(r, &"broadsword", ["flat"])
	var to := _put(r, &"bone_spear", ["pct"])
	var kept := JSON.stringify(to.state[ItemAffixes.KEY])
	var row := _at(ScavengerRun.options(r, a, to), "flat", 0)
	var want := ScavengerRun.numbers(r, to, row)
	t.check(not to.state.has(MovedAffix.KEY), "看数值不留下东西")
	t.eq(want[0], _damage(r, to), "预览的「前」就是现在")
	var ground := r.storage.items().size()
	t.check(ScavengerRun.take(r, a.uid, to.uid, 0, 0)["ok"], "移过去")
	t.check(r.board.get_item(a.uid) == null, "原件没了")
	t.eq(r.storage.items().size(), ground, "没有物尽其用，什么零件都不留")
	t.eq(_damage(r, to), want[1], "移完的伤害和预览一样")
	t.eq(JSON.stringify(to.state[ItemAffixes.KEY]), kept, "原有词条一个字没改")
	t.eq(Transfer.preview(to, _put(r, &"battle_axe"), r.items, [], 0).map(func(x: Dictionary) -> String: return x["gain"]["id"]), ["pct"], "移来的取不走，取到的是原来那条")
	t.check(ScavengerRun.take(r, b.uid, to.uid, 0, 1)["ok"], "再移一条，这次放空位")
	var live: Array = MovedAffix.live(to, r.board)["rolls"]
	t.eq(live.map(func(x: Dictionary) -> String: return x["id"]), ["pct", "flat"], "先恢复原来那条，只留一次移入")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(to.to_dict())), r.items)
	t.eq(JSON.stringify(back.state), JSON.stringify(to.state), "存读以后还在，一字不差")
	r.dispose()


static func run_faith(t: TestCase) -> void:
	t.begin("SCAV-MOVE-01 · 改信停用、恢复无信照用")
	var r := _run()
	var from := _put(r, &"battle_axe", ["flat"])
	var to := _put(r, &"scimitar")
	var plain := _damage(r, to)
	ScavengerRun.take(r, from.uid, to.uid, 0, 0)
	var more := _damage(r, to)
	t.check(more > plain, "没有词条的也能移入，伤害变高")
	MovedAffix.suspend(r.board, true)
	t.eq(_damage(r, to), plain, "信着神的时候不算")
	t.check(r.board.layout_copy().has_meta(MovedAffix.OFF_META), "试摆的副本也停着")
	RoleRun.of(r).faith_changed(r)
	t.eq(_damage(r, to), more, "无信时照用")
	r.dispose()


static func run_retain(t: TestCase) -> void:
	t.begin("SCAV-MOVE-01 · 物尽其用")
	var kept := 0
	var r := _run(2)
	var to := _put(r, &"tower_shield")
	for i in 40:
		r.run_seed = i
		var from := _put(r, &"brass_plating", ["flat"])
		var row: Dictionary = ScavengerRun.options(r, from, to)[0]
		if i == 0:
			t.eq(int(row["chance"]), 50, "二级 50%")
			t.eq(row["parts"], [&"metal_clasp", &"metal_clasp"], "铆接护板照原来的产物表")
			t.eq(ScavengerRun.parts_of(r.items.get_def(&"broadsword")), [&"metal_clasp", &"link_pin"], "平时拆不了的武器按品类")
		var part: ItemInstance = ScavengerRun.take(r, from.uid, to.uid, 0, 0)["part"]
		if part != null:
			kept += 1
			if kept == 1:
				t.check(r.storage.get_item(part.uid) == part and part.def.id == &"metal_clasp", "留下的在脚下")
	r.dispose()
	t.check(kept >= 10 and kept <= 30, "40 次里留了 %d 次，约一半" % kept)


static func run_leave(t: TestCase) -> void:
	t.begin("SCAV-MOVE-01 · 离场复原")
	var r := _run()
	var from := _put(r, &"battle_axe", ["flat"])
	var to := _put(r, &"scimitar", ["pct"])
	var before := JSON.stringify(to.state)
	ScavengerRun.take(r, from.uid, to.uid, 0, 0)
	r.phase = RunState.Phase.EXTRACTED
	var got := RunResult.settle(r)
	var home := got.carried.filter(func(it: ItemInstance) -> bool: return it.uid == to.uid)
	t.eq(home.size(), 1, "带回来了")
	if home.size() == 1:
		home[0].state.erase(ItemStory.KEY)     # 每件带回来的都会记一笔经历，和移词条无关
		t.eq(JSON.stringify(home[0].state), before, "带回营地的和原来一字不差")
	r.dispose()
