## MOD-08 A2：同一块棋盘（词条件、套装件、自然生长件、军功牌、已供能晶石）用真实编译器与实例状态对照。
extends RefCounted

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const R := preload("res://core/inventory/mod_08/mod08_item_rules.gd")
const H := preload("res://core/inventory/mod_08/mod08_item_host.gd")

## 固定 uid
const WAND := 101
const CRYSTAL := 102
const DAGGER := 103
const PLATE := 104
const SEED := 105
const SET_A := 106
const SET_B := 107
const BAG := 100


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _set_item(id: String) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(["1"])
	d.set_id = &"mod08_set"
	d.tags = [&"weapon"] as Array[StringName]
	var c := CombatProfile.new()
	c.base_stats = {"damage": 10.0}
	d.combat = c
	return d


static func _sets() -> SetDatabase:
	var s := ItemSetDef.new()
	s.id = &"mod08_set"
	s.display_name = "mod08_set"
	var tier := SetTier.new()
	tier.pieces = 2
	var mods: Array[StatModifier] = [StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, 50.0)]
	tier.mods = mods
	var tiers: Array[SetTier] = [tier]
	s.tiers = tiers
	var db := SetDatabase.new()
	db.register(s)
	return db


static func _inst(def: ItemDef, uid: int) -> ItemInstance:
	var inst := ItemInstance.create(def)
	inst.uid = uid
	return inst


## 一件能打词条、占两格以内的武器（按 id 排序取第一件）
static func _affix_def(db: ItemDatabase) -> ItemDef:
	var ids: Array = db.ids()
	ids.sort()
	for id in ids:
		var d := db.get_def(id)
		if d != null and d.rarity >= 2 and d.shape.cells_rotated(0).size() <= 2 and ItemAffixes.exclusion(d) == "" \
				and not ItemAffixes.candidates(d, db)["ok"].is_empty():
			return d
	return null


static func _affix_seed(db: ItemDatabase) -> int:
	for s in range(1, 400):
		var probe := _inst(_affix_def(db), 0)
		var got := ItemAffixes.stamp(probe, s, "search", db)
		if not got.is_empty():
			return s
	return -1


## 同一块棋盘。stamp：短刀打不打词条；honor：军功牌已攒几点
static func _board(db: ItemDatabase, stamp: bool, honor: int) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	var bag_def := ItemDef.new()
	bag_def.id = &"mod08_bag"
	bag_def.shape = ItemShape.from_ascii(["11111111", "11111111", "11111111", "11111111"])
	bag_def.is_bag = true
	var bag := _inst(bag_def, BAG)
	board.place(bag, Vector2i(0, 0), 0)
	board.place(_inst(db.get_def(&"quickcast_wand"), WAND), Vector2i(0, 0), 0)
	board.place(_inst(db.get_def(&"fire_crystal_low"), CRYSTAL), Vector2i(1, 0), 0)
	var dagger := _inst(_affix_def(db), DAGGER)
	if stamp:
		ItemAffixes.stamp(dagger, _affix_seed(db), "search", db)
	board.place(dagger, Vector2i(5, 1), 0)
	var plate := _inst(db.get_def(&"legion_phalera"), PLATE)
	if honor > 0:
		GrowthProfile.add_honor(plate, honor)
	board.place(plate, Vector2i(5, 0), 0)
	board.place(_inst(db.get_def(&"thorn_seed"), SEED), Vector2i(7, 3), 0)
	board.place(_inst(_set_item("mod08_set_a"), SET_A), Vector2i(4, 0), 0)
	board.place(_inst(_set_item("mod08_set_b"), SET_B), Vector2i(1, 3), 0)
	return board


static func _broken(db: ItemDatabase) -> Callable:
	return func(board: GridInventory, inst: ItemInstance) -> void:
		WearModule.shatter(board, inst, db)


static func _digest(spec: CombatantSpec) -> Array:
	var out: Array = []
	for it in spec.items:
		var links: Array = it.linked_uids.duplicate()
		links.sort()
		var stats := {}
		for k in it.stats.keys():
			stats[String(k)] = it.stats.total_of(k)
		out.append([it.source_uid, stats, links])
	out.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	return out


static func _dmg(spec: CombatantSpec, uid: int) -> int:
	for it in spec.items:
		if it.source_uid == uid:
			return it.stats.total_of(BattleStats.DAMAGE)
	return -1


static func _tracker(board: GridInventory) -> SetTracker:
	var tr_ := SetTracker.create(_sets())
	tr_.bind(board)
	return tr_


static func run_compile_views(t: TestCase) -> void:
	var db := _db()
	t.check(_affix_seed(db) > 0, "a seed that rolls an affix")
	var board := _board(db, true, 3)
	var tr_ := _tracker(board)
	t.check(tr_.is_active(&"mod08_set"), "set active on the board")
	t.check(not ItemAffixes.of(board.get_item(DAGGER)).is_empty(), "dagger has affixes")
	t.eq(GrowthProfile.stage_of(board.get_item(PLATE)), 1, "plate at silver")
	var before := H.audit_rows(board)
	var raw := BattleCompiler.compile_board(board, null, tr_.combat_mods(), tr_.combat_rules())
	var def_spec := H.compile(board, K.snapshot(), tr_)
	t.eq(_digest(def_spec), _digest(raw), "default view == raw compiler")
	t.check(def_spec.fed_uids.has(CRYSTAL), "crystal powers the wand")
	# 关已持词条效果 == 同一块棋盘上短刀没有词条
	var plain := _board(db, false, 3)
	var plain_tr := _tracker(plain)
	var no_affix := H.compile(board, K.snapshot({K.AFFIX_EFFECTS: false}), tr_)
	t.eq(_digest(no_affix), _digest(BattleCompiler.compile_board(plain, null, plain_tr.combat_mods(), plain_tr.combat_rules())), "affix effects off == no affix on dagger")
	t.ne(_digest(no_affix), _digest(raw), "affix layer really changes the board")
	# 关新词条不动已持效果
	t.eq(_digest(H.compile(board, K.snapshot({K.AFFIX_NEW: false}), tr_)), _digest(raw), "affix_new off keeps held affix effects")
	# 关套装：没有套装修饰，基础伤害与邻接照旧
	var no_set := H.compile(board, K.snapshot({K.SETS: false}), tr_)
	t.eq(_digest(no_set), _digest(BattleCompiler.compile_board(board)), "sets off == compile without set mods")
	t.check(_dmg(no_set, SET_A) < _dmg(raw, SET_A), "set bonus gone")
	t.eq(_dmg(no_set, SET_A), _dmg(BattleCompiler.compile_board(board), SET_A), "base damage kept")
	var links_on: Array = []
	var links_off: Array = []
	for d in _digest(raw):
		links_on.append(d[2])
	for d in _digest(no_set):
		links_off.append(d[2])
	t.eq(links_off, links_on, "adjacency unchanged")
	# 关阶段效果 == 军功牌还没攒点
	var fresh := _board(db, true, 0)
	var fresh_tr := _tracker(fresh)
	t.eq(_digest(H.compile(board, K.snapshot({K.GROWTH_EFFECTS: false}), tr_)),
		_digest(BattleCompiler.compile_board(fresh, null, fresh_tr.combat_mods(), fresh_tr.combat_rules())), "growth effects off == plate at bronze")
	t.ne(_digest(H.compile(board, K.snapshot({K.GROWTH_EFFECTS: false}), tr_)), _digest(raw), "plate stage really changes the board")
	t.eq(H.audit_rows(board), before, "no compile view touched the instances")
	t.eq(R.audit(before, H.audit_rows(board)), [] as Array[String], "audit clean")


static func run_settle(t: TestCase) -> void:
	var db := _db()
	var board := _board(db, true, 3)
	var spec := H.compile(board, K.snapshot())
	var plate := board.get_item(PLATE)
	var crystal := board.get_item(CRYSTAL)
	var applied: Array = []
	var c0 := crystal.charges()
	var d: Dictionary = H.apply_battle(board, K.snapshot(), {"event": "e1", "won": true, "type": "elite"}, spec, applied, _broken(db))
	t.eq(d["honor"], {PLATE: 3}, "elite win: +3")
	t.eq(GrowthProfile.honor_of(plate), 6, "honor 6")
	t.eq(crystal.charges(), c0 - 1, "fed crystal spends one")
	var again: Dictionary = H.apply_battle(board, K.snapshot(), {"event": "e1", "won": true, "type": "elite"}, spec, applied, _broken(db))
	t.eq(again["why"], R.WHY_DUP, "re-sent event")
	t.eq([GrowthProfile.honor_of(plate), crystal.charges()], [6, c0 - 1], "nothing added twice")
	H.apply_battle(board, K.snapshot({K.GROWTH: false}), {"event": "e2", "won": true, "type": "battle"}, spec, applied, _broken(db))
	t.eq(GrowthProfile.honor_of(plate), 7, "growth off: victory still honors")
	var before := H.audit_rows(board)
	H.apply_battle(board, K.snapshot({K.HONOR: false, K.WEAR: false}), {"event": "e3", "won": true, "type": "core"}, spec, applied, _broken(db))
	t.eq(H.audit_rows(board), before, "honor + wear off: nothing written")
	crystal.state[WearProfile.CHARGES_KEY] = 0
	var zero := H.audit_rows(board)
	H.apply_battle(board, K.snapshot({K.WEAR: false}), {"event": "e4", "won": true}, H.compile(board, K.snapshot()), applied, _broken(db))
	t.eq(crystal.charges(), 0, "wear off: no free repair")
	t.eq(R.audit(zero, H.audit_rows(board), {PLATE: ["stage"]}), [] as Array[String], "audit clean")


static func run_steps(t: TestCase) -> void:
	var db := _db()
	var board := _board(db, true, 0)
	var seed_ := board.get_item(SEED)
	var t0 := GrowthProfile.ticks_of(seed_)
	var s0 := GrowthProfile.stage_of(seed_)
	H.apply_steps(board, K.snapshot({K.GROWTH: false}), 1)
	t.eq([GrowthProfile.ticks_of(seed_), GrowthProfile.stage_of(seed_)], [t0, s0], "growth off: no growth")
	var d: Dictionary = H.apply_steps(board, K.snapshot({K.HONOR: false}), 1)
	t.eq(d["grow"], {SEED: 1}, "honor off: steps still grow")
	t.check(GrowthProfile.ticks_of(seed_) + GrowthProfile.stage_of(seed_) > t0 + s0, "seed grew")
	t.eq(GrowthProfile.honor_of(board.get_item(PLATE)), 0, "plate not grown by steps")


## 独行行囊：一件带词条的适格物品独占行囊。plain_bag：用拿掉独行的同形包；crowd：再放一件
static func _solo_board(db: ItemDatabase, stamp: bool, plain_bag: bool, crowd: bool) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	var bag_def := db.get_def(&"lone_king_pack")
	if plain_bag:
		bag_def = bag_def.duplicate()
		bag_def.bag_solo = {}
	board.place(_inst(bag_def, BAG), Vector2i(0, 0), 0)
	var w := _inst(_affix_def(db), DAGGER)
	if stamp:
		ItemAffixes.stamp(w, _affix_seed(db), "search", db)
	board.place(w, Vector2i(0, 0), 0)
	if crowd:
		for at in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 0)]:
			if board.place(_inst(_affix_def(db), SET_B), at, 0):
				break
	return board


static func run_solo_bags(t: TestCase) -> void:
	var db := _db()
	var board := _solo_board(db, true, false, false)
	t.check(BuildLayers.solo_of(board, BAG, [DAGGER] as Array[int]).has("amount"), "solo active on the board")
	var before := H.audit_rows(board)
	var want := {
		"both on": BattleCompiler.compile_board(_solo_board(db, true, false, false)),
		"affix off": BattleCompiler.compile_board(_solo_board(db, false, false, false)),
		"solo off": BattleCompiler.compile_board(_solo_board(db, true, true, false)),
		"both off": BattleCompiler.compile_board(_solo_board(db, false, true, false)),
	}
	var cfg := {"both on": {}, "affix off": {K.AFFIX_EFFECTS: false}, "solo off": {K.SOLO_BAGS: false},
		"both off": {K.AFFIX_EFFECTS: false, K.SOLO_BAGS: false}}
	for name in cfg:
		t.eq(_digest(H.compile(board, K.snapshot(cfg[name]))), _digest(want[name]), "solo/affix combo: " + name)
	t.ne(_digest(want["both on"]), _digest(want["solo off"]), "solo layer really adds")
	t.ne(_digest(want["both on"]), _digest(want["affix off"]), "affix layer really adds")
	t.eq(H.audit_rows(board), before, "instances untouched")
	t.eq(board.item_count(), 2, "pocket contents unchanged")
	# 第二件进包：独行失效，词条仍按自身开关
	var crowd := _solo_board(db, true, false, true)
	t.eq(crowd.item_count(), 3, "second item in the pack")
	t.eq(String(BuildLayers.solo_of(crowd, BAG, [DAGGER, SET_B] as Array[int]).get("why", "")), "crowded", "crowded: solo off by rule")
	t.eq(_digest(H.compile(crowd, K.snapshot())), _digest(H.compile(crowd, K.snapshot({K.SOLO_BAGS: false}))), "crowded: solo key changes nothing")
	t.ne(_digest(H.compile(crowd, K.snapshot())), _digest(H.compile(crowd, K.snapshot({K.AFFIX_EFFECTS: false}))), "crowded: affixes still by own key")


static func run_steps_eligibility(t: TestCase) -> void:
	var db := _db()
	var board := _board(db, true, 0)
	var seed_ := board.get_item(SEED)
	board.set_meta(FaithState.SELECTED_META, "")     # 没奉自然：自然件休眠
	t.check(FaithState.dormant_uids(board).has(SEED), "seed dormant")
	t.eq(H.apply_steps(board, K.snapshot(), 3)["grow"], {}, "dormant seed does not grow")
	board.remove_meta(FaithState.SELECTED_META)
	t.eq(H.apply_steps(board, K.snapshot(), 1, 0, {SEED: 2})["grow"], {SEED: 2}, "speed from host")
	t.check(GrowthProfile.ticks_of(seed_) + GrowthProfile.stage_of(seed_) > 0, "grew")


static func run_wear_last_charge(t: TestCase) -> void:
	var db := _db()
	var board := _board(db, true, 0)
	var crystal := board.get_item(CRYSTAL)
	crystal.state[WearProfile.CHARGES_KEY] = 1
	var spec := H.compile(board, K.snapshot())
	t.check(spec.fed_uids.has(CRYSTAL), "last charge still powers")
	var applied: Array = []
	H.apply_battle(board, K.snapshot({K.WEAR: false}), {"event": "w1", "won": true}, spec, applied, _broken(db))
	t.eq(crystal.charges(), 1, "wear off: last charge kept, no shatter")
	t.check(board.has_item(CRYSTAL), "still on board")
	t.check(H.compile(board, K.snapshot({K.WEAR: false})).fed_uids.has(CRYSTAL), "wear off: still powers")
	H.apply_battle(board, K.snapshot(), {"event": "w2", "won": true}, spec, applied, _broken(db))
	t.check(not board.has_item(CRYSTAL) or board.get_item(CRYSTAL).def != crystal.def or crystal.charges() == 0, "wear on: spent and broken by original rule")
	H.apply_battle(board, K.snapshot(), {"event": "w2", "won": true}, spec, applied, _broken(db))
	t.eq(applied.count("w2"), 1, "re-sent event applied once")
