## CHARM-01（docs/plans/2026-12-24-paper-charms.md）：七张纸符 —— 贴给谁、七种字、和空心环 / 调用一起用有尽头、烧掉、读档、来源、营地写符
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const Call := preload("res://tests/battle/test_p04_call.gd")
const SWORD := &"shortsword"
const RARITY := {&"charm_haste": 1, &"charm_double": 2, &"charm_silence": 1, &"charm_borrow": 2, &"charm_guard": 1, &"charm_seal": 3, &"charm_blank": 2}


static func _spec(db: ItemDatabase, rows: Array) -> CombatantSpec:
	return H._steady(H._kit(db, rows))


static func _notes(r: BattleResult, phase: String) -> Array:
	return U1._effect(r, Charms.EFFECT).filter(func(e: BattleEvent) -> bool: return String(e.payload["phase"]) == phase)


static func _of(spec: CombatantSpec, id: StringName, stat: StringName) -> float:
	return StatMath.to_float(spec.item_of(H._uid(spec, id)).stats.total_of(stat))


static func run_catalog(t: TestCase) -> void:
	t.begin("CHARM-01 · 七张都在：一格、不算重、稀有度、说明留空；不进普通的随机来源")
	var db := U1._db()
	var cands := SearchSession.candidates(SearchRules.new(), db)
	t.eq(Charms.IDS.size(), 7, "七张")
	for id in Charms.IDS:
		var d := db.get_def(id)
		t.eq([d.cell_count(), ItemWeight.of(d), d.rarity, d.description, Charms.is_charm(d), cands.has(id)], [1, 0, RARITY[id], "", true, false], String(id))
		t.check(UiText.t("tip." + String(id)) != "tip." + String(id), "%s 有提示" % id)


static func run_plan(t: TestCase) -> void:
	t.begin("CHARM-01 · 贴给指着的那件（没转时朝下）：空着不烧；转了贴另一边；两张压同一件只贴靠左的；纸符底下是纸符不贴")
	var db := U1._db()
	var empty := _spec(db, [[&"charm_haste", Vector2i(0, 0)], [SWORD, Vector2i(1, 0)]])
	t.eq([Charms.burnt(empty), empty.breakers.has(Charms.KEY)], [[] as Array[int], false], "正下方是空的：不贴、不烧")
	var two := _spec(db, [[&"charm_guard", Vector2i(2, 0)], [&"charm_haste", Vector2i(1, 0)], [&"warhammer", Vector2i(0, 1)]])
	t.eq(Charms.burnt(two), [H._uid(two, &"charm_haste")] as Array[int], "只烧靠左那张")
	t.eq(two.breakers[Charms.KEY]["on"], {H._uid(two, &"warhammer"): "charm_haste"}, "贴的是快字")
	var pile := _spec(db, [[&"charm_guard", Vector2i(0, 0)], [&"charm_haste", Vector2i(0, 1)], [SWORD, Vector2i(0, 2)]])
	t.eq(Charms.burnt(pile), [H._uid(pile, &"charm_haste")] as Array[int], "上面那张底下是纸符：不贴")
	for rot in 4:
		var side := _spec(db, [[&"charm_haste", Vector2i(1, 1), rot], [SWORD, Vector2i(2, 1)]])
		t.eq(Charms.burnt(side).size(), int(rot == 3), "剑在右边，转 %d 下" % rot)


static func run_words(t: TestCase) -> void:
	t.begin("CHARM-01 · 快、静、守、借、封各打一场")
	var db := U1._db()
	var plain := _spec(db, [[SWORD, Vector2i(0, 1)]])
	var base := U1._fight(plain, U1._dummy(), 12.0)
	var fires := H._fires(base, plain, SWORD)
	var fast := _spec(db, [[&"charm_haste", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)]])
	var quick := H._fires(U1._fight(fast, U1._dummy(), 12.0), fast, SWORD)
	t.check(absf(quick[0] * 1.3 - fires[0]) < 0.02, "快字符：第一下 %s 秒，没贴 %s 秒" % [quick[0], fires[0]])

	var quiet := _spec(db, [[&"charm_silence", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)]])
	var hush := U1._fight(quiet, U1._dummy(), 12.0)
	t.eq(H._fires(hush, quiet, SWORD)[0], snappedf(5.0 + fires[0], 0.01), "静字符：停 5 秒，冷却顺延")
	t.eq(H._hits(hush)[0][1], roundi(H._hits(base)[0][1] * 1.7), "静字符：伤害 +70%")

	var guard := _spec(db, [[&"charm_guard", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)]])
	var g := U1._fight(guard, U1._dummy(), 12.0)
	var armor := U1._effect(g, "change_resource").filter(func(e: BattleEvent) -> bool: return String(e.payload["key"]) == "armor")
	t.eq([armor.size(), StatMath.to_int(armor[0].get_int(&"amount"))], [H._fires(g, guard, SWORD).size(), 5], "守字符：每次发动给 5 点护甲")

	var rows := [[&"charm_borrow", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)]]
	t.eq(_of(_spec(db, rows), SWORD, BattleStats.DAMAGE), 8.0, "借字符：只有它自己，不变")
	t.eq(_of(_spec(db, rows + [[&"longsword", Vector2i(2, 1)]]), SWORD, BattleStats.DAMAGE), 19.0, "借字符：借到长剑的 19")
	var capped := _spec(db, rows + [[&"warhammer", Vector2i(2, 1)]])
	t.eq([_of(capped, SWORD, BattleStats.DAMAGE), H._fires(U1._fight(capped, U1._dummy(), 12.0), capped, SWORD)[0]], [24.0, fires[0]], "借字符：战锤 43，最多三倍 24，冷却不变")

	var seal := _spec(db, [[&"charm_seal", Vector2i(1, 0)], [SWORD, Vector2i(0, 1)], [&"longsword", Vector2i(1, 1)], [&"round_shield", Vector2i(2, 1)], [&"knife", Vector2i(5, 1)]])
	var s := U1._fight(seal, U1._dummy(), 20.0)
	t.eq(H._fires(s, seal, &"longsword"), [], "封字符：那件整场不动")
	t.check(H._fires(s, seal, SWORD).size() > 0, "旁边的照打")
	t.eq([_of(seal, SWORD, BattleStats.DAMAGE), _of(seal, &"round_shield", BattleStats.BLOCK), _of(seal, &"knife", BattleStats.DAMAGE)], [10.8, 7.0, 4.0], "挨着的 +35%（格挡取整），隔开的不变")
	var salve := _spec(db, [[&"charm_seal", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)], [&"smoked_stout", Vector2i(1, 1)]])
	var drank := U1._effect(U1._fight(salve, U1._dummy(), 3.0), "change_resource").filter(func(e: BattleEvent) -> bool: return String(e.payload["key"]) == "armor")
	t.eq(StatMath.to_int(drank[0].get_int(&"amount")), 81, "写在规则里的护甲也 +35%：60 变 81")
	var shut := _spec(db, [[&"charm_seal", Vector2i(0, 0)], [&"smoked_stout", Vector2i(0, 1)]])
	t.eq(U1._effect(U1._fight(shut, U1._dummy(), 3.0), "change_resource").size(), 0, "封住开战才动的：这一场也不动")


static func run_twice(t: TestCase) -> void:
	t.begin("CHARM-01 · 重字符：头 3 次各结算两次；配空心环、配调用都有尽头")
	var db := U1._db()
	var spec := _spec(db, [[&"charm_double", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)]])
	var r := U1._fight(spec, U1._dummy(), 12.0)
	var fired := H._fires(r, spec, SWORD).size()
	t.check(fired > 3, "打了 %d 次" % fired)
	t.eq([H._hits(r).size(), _notes(r, "twice").size()], [fired + 3, 3], "多结算 3 下")


static func run_ring(t: TestCase) -> void:
	t.begin("CHARM-01 · 重字符贴在空心环正中那件上：前 3 次各结算三次，之后两次，发动次数不变")
	var db := U1._db()
	var rows := [[&"hollow_ring", Vector2i(0, 0)], [&"poison_vial", Vector2i(1, 1)]]
	var plain := _spec(db, rows)
	var both := _spec(db, rows)
	var vial := H._uid(both, &"poison_vial")
	both.breakers[Charms.KEY] = {"on": {vial: "charm_double"}, "burnt": [], "twice": {vial: Charms.TWICE}}
	var a := U1._fight(plain, U1._dummy(), 60.0)
	var b := U1._fight(both, U1._dummy(), 60.0)
	var n := H._fires(b, both, &"poison_vial").size()
	t.eq(H._fires(a, plain, &"poison_vial").size(), n, "发动次数不变（%d 次）" % n)
	t.eq(_notes(b, "twice").size(), mini(3, n), "纸符只多结算前 3 次")
	t.eq(U1._effect(b, "hollow_ring").size(), n, "环照旧每次一回")


static func run_calls(t: TestCase) -> void:
	t.begin("CHARM-01 · 配调用类道具：被调用的那件前 3 次各结算两次，调用次数不变；封住、停住的叫不动")
	var db := U1._db()
	var got := {}
	for id: StringName in [&"", &"charm_double", &"charm_silence", &"charm_seal"]:
		for on_driver: bool in [false, true]:
			var board := GridInventory.new(Vector2i(3, 2), 0, false)
			board.place(ItemInstance.create(Call._callee()), Vector2i(0, 1), 0)
			board.place(ItemInstance.create(Call._driver()), Vector2i(1, 1), 0)
			if id != &"":
				U1._put(board, db, id, Vector2i(1 if on_driver else 0, 0))
			var ctx := Call._ctx(board)
			BattleSim.run_context(ctx, 10.5)
			var hits := ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1).size()
			got[[id, on_driver]] = [ctx.calls.filter(func(c: Dictionary) -> bool: return c["ok"]).size(), hits]
	t.eq(got[[&"", false]], [10, 10], "没贴：10 秒叫 10 次，打 10 下")
	t.eq(got[[&"charm_double", false]], [10, 13], "重字符贴在被叫的那件上：多 3 下")
	t.eq(got[[&"charm_double", true]], [10, 10], "贴在叫人的那件上：同一下只叫一次，不会越叫越多")
	t.eq(got[[&"charm_silence", false]][0], 6, "静字符：前 5 秒叫不动")
	t.eq(got[[&"charm_seal", false]], [0, 0], "封字符：整场叫不动")
	t.eq(got[[&"charm_seal", true]], [0, 0], "叫人的那件被封：没人叫")


static func run_blank(t: TestCase) -> void:
	t.begin("CHARM-01 · 空白符：抄最靠左的另一张，被抄的留着；没有别的就不烧")
	var db := U1._db()
	var alone := _spec(db, [[&"charm_blank", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)]])
	t.eq(alone.breakers.has(Charms.KEY), false, "没有别的可抄：不贴不烧")
	var spare := _spec(db, [[&"charm_blank", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)], [&"charm_borrow", Vector2i(3, 0)], [&"longsword", Vector2i(2, 1)]])
	t.eq([Charms.burnt(spare), _of(spare, SWORD, BattleStats.DAMAGE)], [[H._uid(spare, &"charm_blank")] as Array[int], 19.0], "抄到借字，只烧空白的")
	var used := _spec(db, [[&"charm_blank", Vector2i(0, 0)], [SWORD, Vector2i(0, 1)], [&"charm_haste", Vector2i(2, 0)], [&"longsword", Vector2i(2, 1)]])
	t.eq([(used.breakers[Charms.KEY]["on"] as Dictionary).size(), Charms.burnt(used)], [2, [H._uid(used, &"charm_blank")] as Array[int]], "被抄的那张自己也贴上了，照样留着")


static func run_burn(t: TestCase) -> void:
	t.begin("CHARM-01 · 打完烧掉贴上的，没贴的留着；配装数据存下再读回来，打出来一样")
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		t.check(false, "开不了局")
		return
	var board := GridInventory.new(Vector2i(6, 5), 1, true)
	U1._put(board, c.items, &"bag_small", Vector2i(0, 0))
	var on := U1._put(board, c.items, &"charm_double", Vector2i(0, 0))
	t.check(U1._put(board, c.items, &"salve", Vector2i(0, 1)) != null, "药膏在正下方")
	var idle := U1._put(board, c.items, &"charm_guard", Vector2i(1, 0))
	s.board = board
	var spec := s.compile_player()
	t.eq(Charms.burnt(spec), [on.uid] as Array[int], "只贴上一张")
	var rules: Array[AbilityRule] = []
	var back := BattleInputCodec.decode(JSON.parse_string(JSON.stringify(BattleInputCodec.encode(spec, rules, {}))), rules)
	t.eq(U1._fight(back, U1._dummy(), 10.0).log.size(), U1._fight(spec, U1._dummy(), 10.0).log.size(), "读回来打得一样")
	var node := CS._battle_node(s)
	s.events.last_battle = {"player": spec, "node": node.id}
	s.events.battle_finished.emit(node, BattleResult.new(), true)
	t.eq([board.has_item(on.uid), board.has_item(idle.uid)], [false, true], "贴上的烧了，没贴的还在")


static func run_sources(t: TestCase) -> void:
	t.begin("CHARM-01 · 来源：搜索点和商店常常一次两张，史诗一张；宝箱、资源点没有；祭坛给两张；同一个点每次一样")
	var db := U1._db()
	var n := 0
	var kinds := {}
	for seed_ in 4000:
		var got := CharmDrops.in_search(seed_, 0, db)
		if got.is_empty():
			continue
		n += 1
		kinds[got[0]] = true
		if got.size() != (1 if got[0] == Charms.SEAL else 2):
			t.check(false, "%s 给了 %d 张" % [got[0], got.size()])
	t.check(absf(n / 4000.0 - CharmDrops.SEARCH_CHANCE) < 0.02 and kinds.size() == 7, "4000 次搜到 %d 回，%d 种" % [n, kinds.size()])
	t.eq(CharmDrops.in_search(11, 2, db), CharmDrops.in_search(11, 2, db), "同一个点同一次一样")
	var altar := load("res://data/events/event_altar.tres") as EventDef
	var gives := altar.options[0].outcomes.filter(func(o: EventOutcome) -> bool: return o is GivePoolItem)
	t.eq([gives.size(), (gives[0] as GivePoolItem).count, (gives[0] as GivePoolItem).pool], [1, 2, &"paper_charms"], "祭坛献上一件，给两张")


static func run_smithy(t: TestCase) -> void:
	t.begin("CHARM-01 · 营地写符：只写得出三张优良的，一次两张；碎晶两份加亚麻布卷一份；经济检查通过")
	var db := U1._db()
	var made := SmithRecipeDef.load_all().filter(func(r: SmithRecipeDef) -> bool: return r.group == SmithRecipeDef.CHARM)
	t.eq(made.map(func(r: SmithRecipeDef) -> String: return String(r.output)), ["charm_guard", "charm_haste", "charm_silence"], "三张")
	for r: SmithRecipeDef in made:
		t.eq([r.output_count, r.inputs, db.get_def(r.output).rarity], [2, {"crystal_shards": 2, "linen_bolt": 1}, 1], String(r.id))
	var rep := EconomyCheck.run(EconomyCheck.from_disk(db))
	t.check(rep["ok"], "经济检查通过：%s" % rep["path"])
	var mine := 0.0
	for part: String in ["fixed", "loose"]:
		for lp: Dictionary in rep[part]["loops"]:
			if String(lp["text"]).contains("charm_"):
				mine = maxf(mine, float(lp["ratio"]))
	print("CHARM-01 写符最高回收 ", mine)
	t.check(mine <= 0.9, "写了卖、写了炼都回不了本（%.2f）" % mine)


## 20 秒里打出去的伤害 + 挣到的护甲
static func _worth(db: ItemDatabase, rows: Array) -> float:
	var sum := 0.0
	for e: BattleEvent in U1._fight(_spec(db, rows), U1._dummy(), 20.0).log:
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			sum += StatMath.to_float(e.get_int(&"raw"))
		elif e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and String(e.payload.get("key", "")) == "armor":
			sum += StatMath.to_float(e.get_int(&"amount"))
	return sum


static func run_worth(t: TestCase) -> void:
	t.begin("CHARM-01 · 贴的东西不同，好坏差一倍以上的至少四张")
	var db := U1._db()
	var wide := 0
	var rows := []
	for id: StringName in [&"charm_haste", &"charm_double", &"charm_silence", &"charm_borrow", &"charm_guard", &"charm_seal"]:
		var gain: Array[int] = []
		for w: StringName in [SWORD, &"warhammer", &"knife"]:
			var kit := [[w, Vector2i(0, 1)], [&"longsword", Vector2i(3, 0)], [&"shortsword", Vector2i(4, 0)]]
			gain.append(roundi(_worth(db, kit + [[id, Vector2i(0, 0)]]) - _worth(db, kit)))
		rows.append([String(id)] + gain)
		wide += int(gain.max() > 0 and gain.max() > 2 * gain.min())
	print("CHARM-01 短剑 / 战锤 / 匕首：", rows)
	t.check(wide >= 4, "%d 张差一倍以上" % wide)
