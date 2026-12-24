## ARROW-01：哨箭、钩绳箭、碎石箭、牵线箭 —— 四种箭各自的本事、耗箭、战记和来源
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
const BOW := &"shortbow"
const NEW: Array[StringName] = [&"whistling_arrows", &"hook_arrows", &"gravel_arrows", &"threaded_arrows"]


## 短弓占 (3,1)(4,1)(3,2)(3,3)(4,3)，箭在 (4,2)
static func _with(db: ItemDatabase, arrow: StringName, more: Array = []) -> CombatantSpec:
	var rows: Array = [[BOW, Vector2i(3, 1)]]
	if arrow != &"":
		rows.append([arrow, Vector2i(4, 2)])
	return H._steady(H._kit(db, rows + more))


static func _notes(r: BattleResult, phase: String) -> Array:
	return U1._effect(r, ArrowTrick.EFFECT).filter(func(e: BattleEvent) -> bool: return String(e.payload["phase"]) == phase)


## [param id] 打出的每一下 [时刻, 原值]
static func _dealt(r: BattleResult, spec: CombatantSpec, id: StringName) -> Array:
	var out := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == H._uid(spec, id):
			out.append([H._sec(e.time), roundi(StatMath.to_float(e.get_int(&"raw")))])
	return out


static func run_catalog(t: TestCase) -> void:
	t.begin("ARROW-01 · 四种箭都在：一格、稀有度、说明留空，搜得到、打得到、补得了")
	var db := U1._db()
	var want := {&"whistling_arrows": 1, &"hook_arrows": 2, &"gravel_arrows": 1, &"threaded_arrows": 2}
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var recipes := SmithRecipeDef.load_all()
	for id in NEW:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.rarity, d.description, d.has_tag(&"ammo")], [1, want[id], "", true], "%s 一格、稀有度、说明空" % id)
		t.check(cands.has(id), "%s 搜得到" % id)
		var r := SmithRecipeDef.find(recipes, StringName("smith_" + id))
		t.check(r != null and r.output == id, "%s 铁匠铺有配方" % id)
		t.check(Formal.LATER.has(id), "%s 不进固定种子的随机池" % id)
		var inst := ItemInstance.create(d)
		inst.spend_charge(3)
		t.eq([Fletching.is_bundle(inst), Fletching.short_of(inst)], [true, 3], "%s 能补箭" % id)
		t.check(AdjacencyText.feed(d.adjacency).contains(Glossary.cap(d.adjacency.feed_rules[0].effects[0].describe())), "%s 悬浮窗写本事" % id)


static func run_whistle(t: TestCase) -> void:
	t.begin("ARROW-01 · 哨箭：挨着弓的武器下一下 +25%，用掉再命中才有；斜角、弓自己、隔开的都没有")
	var db := U1._db()
	var plain := U1._fight(_with(db, &"arrows", [[&"glazed_knife", Vector2i(2, 1)]]), U1._dummy(), 6.0)
	var spec := _with(db, &"whistling_arrows", [[&"shortsword", Vector2i(2, 1)]])
	var old := _with(db, &"arrows", [[&"shortsword", Vector2i(2, 1)]])
	var bow := H._uid(spec, BOW)
	t.eq(spec.item_of(bow).loaded[0]["trick"]["beside"], [H._uid(spec, &"shortsword")] as Array[int], "挨着的只有短剑")
	t.check(plain != null, "木箭照常")
	var a := _dealt(U1._fight(spec, U1._dummy(), 8.0), spec, &"shortsword")
	var b := _dealt(U1._fight(old, U1._dummy(), 8.0), old, &"shortsword")
	var shots := H._fires(U1._fight(spec, U1._dummy(), 8.0), spec, BOW)
	t.eq(a.size(), b.size(), "出手次数不变")
	var up := 0
	var last := -1.0
	for i in a.size():
		var armed := shots.any(func(s: float) -> bool: return s > last and s < float(a[i][0]))
		var same := shots.has(a[i][0])     # 同一刻谁先出手看摆放先后，两种都对
		var boosted := int(a[i][1]) == roundi(float(b[i][1]) * 1.25)
		t.check(boosted == armed or same, "第 %d 下：弓在它之前命中过才加（%s 对 %s）" % [i + 1, a[i], b[i]])
		up += 1 if boosted else 0
		last = float(a[i][0])
	t.check(up > 0, "至少加到一次")
	var self_ := _dealt(U1._fight(spec, U1._dummy(), 8.0), spec, BOW)
	t.eq(self_.map(func(h: Array) -> int: return h[1]).min(), self_.map(func(h: Array) -> int: return h[1]).max(), "弓自己每下一样")
	# 短剑换到斜角、隔一格
	for row: Array in [[Vector2i(0, 4), 1], [Vector2i(0, 1), 0]]:
		var at: Vector2i = row[0]
		var far := _with(db, &"whistling_arrows", [[&"shortsword", at, row[1]]])
		t.eq(far.item_of(H._uid(far, BOW)).loaded[0]["trick"]["beside"], [] as Array[int], "%s 不挨着" % at)
		t.eq(_dealt(U1._fight(far, U1._dummy(), 8.0), far, &"shortsword"), b, "%s 伤害不变" % at)


static func run_hook(t: TestCase) -> void:
	t.begin("ARROW-01 · 钩绳箭：推迟对手最快就绪的武器 0.3 秒，同一件每 3 秒最多一次")
	var db := U1._db()
	var spec := _with(db, &"hook_arrows")
	var foe := H._kit(db, [[&"longsword", Vector2i(0, 0)]])
	var r := U1._fight(spec, foe, 12.0)
	var at := H._phase(r, WeaponHabits.DELAY).map(func(e: BattleEvent) -> float: return H._sec(e.time))
	t.check(at.size() >= 3, "推迟过几次：%s" % [at])
	for i in range(1, at.size()):
		t.check(at[i] - at[i - 1] >= 3.0, "隔够 3 秒：%s" % [at])
	t.check(H._phase(r, WeaponHabits.DELAY).all(func(e: BattleEvent) -> bool: return e.get_int(&"fp") == StatMath.from_float(0.3)), "每次 0.3 秒")
	var base := H._fires(U1._fight(_with(db, &"arrows"), foe, 12.0), foe, &"longsword", 1)
	var slowed := H._fires(r, foe, &"longsword", 1)
	t.check(float(slowed[0]) > float(base[0]), "第一下来得晚：%s 对 %s" % [slowed[0], base[0]])
	t.check(slowed.size() >= base.size() - 2, "没有被锁住：%d 对 %d" % [slowed.size(), base.size()])
	# 两把弓都装：限制跟着被钩的那件走，不翻倍
	var two := H._steady(H._kit(db, [[BOW, Vector2i(0, 0)], [&"hook_arrows", Vector2i(1, 1)], [BOW, Vector2i(3, 0)], [&"hook_arrows", Vector2i(4, 1)]]))
	var both := H._phase(U1._fight(two, foe, 12.0), WeaponHabits.DELAY).map(func(e: BattleEvent) -> float: return H._sec(e.time))
	for i in range(1, both.size()):
		t.check(both[i] - both[i - 1] >= 3.0, "两把弓也隔 3 秒：%s" % [both])


static func run_gravel(t: TestCase) -> void:
	t.begin("ARROW-01 · 碎石箭：一次出手两下、每下六成，各走一次格挡；耐力付一次，箭耗一支")
	var db := U1._db()
	var spec := _with(db, &"gravel_arrows")
	var one := _with(db, &"poison_arrows")     # 同样加 6 点
	var r := U1._fight(spec, U1._dummy(), 5.0)
	var hits := _dealt(r, spec, BOW)
	var fires := H._fires(r, spec, BOW)
	var full: int = _dealt(U1._fight(one, U1._dummy(), 5.0), one, BOW)[0][1]
	t.eq(hits.size(), fires.size() * 2, "一次出手两下")
	t.check(hits.all(func(h: Array) -> bool: return int(h[1]) == floori(full * 0.6)), "每下六成：%s，整箭 %d" % [hits[0][1], full])
	t.eq(fires, H._fires(U1._fight(one, U1._dummy(), 5.0), one, BOW), "出手节奏不变")
	t.eq(spec.fed_uids.size(), 1, "耗一捆里的一支")
	var paid := func(x: BattleResult) -> int:
		return x.log.filter(func(e: BattleEvent) -> bool: return e.side == 0 and String(e.payload.get("key", "")) == "stamina" and e.get_int(&"amount") < 0).size()
	t.eq(paid.call(r), paid.call(U1._fight(one, U1._dummy(), 5.0)), "耐力付的次数一样")
	var guard := H._kit(db, [[&"round_shield", Vector2i(0, 0)]])
	var blocked := 0
	for e: BattleEvent in U1._fight(spec, guard, 5.0).log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"block") > 0:
			blocked += 1
	t.eq(blocked, fires.size() * 2, "两下各挡一次")
	var frail := U1._dummy(5.0)
	t.eq(_dealt(U1._fight(spec, frail, 5.0), spec, BOW).size(), 1, "第一下打倒了就没有第二下")


static func run_thread(t: TestCase) -> void:
	t.begin("ARROW-01 · 牵线箭：伤害八成；每场掷一次、四成收回，同种子一样；收回来的那场不耗")
	var db := U1._db()
	var spec := _with(db, &"threaded_arrows")
	var fire := _with(db, &"fire_arrows")     # 同样加 8 点
	var mine: int = _dealt(U1._fight(spec, U1._dummy(), 3.0), spec, BOW)[0][1]
	var full: int = _dealt(U1._fight(fire, U1._dummy(), 3.0), fire, BOW)[0][1]
	t.eq(mine, floori(full * 0.8), "八成伤害")
	var got := 0
	var most := 0
	for s in 1000:
		var rng := RandomNumberGenerator.new()
		rng.seed = s * 7919 + 3
		var r := BattleSim.run(spec, U1._dummy(), rng, 2.5)
		var n := _notes(r, ArrowTrick.KEEP).size()
		most = maxi(most, n)
		got += n
		if s < 5:
			rng.seed = s * 7919 + 3
			t.eq(ArrowTrick.kept(BattleSim.run(spec, U1._dummy(), rng, 2.5), 0), ArrowTrick.kept(r, 0), "种子 %d 重放一样" % s)
	t.eq(most, 1, "一场最多收回一次")
	t.check(got >= 350 and got <= 450, "1000 场收回 %d 场，约四成" % got)


static func run_wear(t: TestCase) -> void:
	t.begin("ARROW-01 · 收回来的那一场不扣，没收回来的扣一支；别的箭照扣；对手收回的不算我的")
	ItemInstance.reset_uid_counter()
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		t.check(false, "开不了局")
		return
	var board := U1._board()
	U1._put(board, c.items, BOW, Vector2i(0, 0))
	var thread := U1._put(board, c.items, &"threaded_arrows", Vector2i(1, 1))
	U1._put(board, c.items, BOW, Vector2i(3, 0))
	var wood := U1._put(board, c.items, &"arrows", Vector2i(4, 1))
	s.board = board
	var node := CS._battle_node(s)
	var settle := func(side: int) -> void:
		var r := BattleResult.new()
		if side >= 0:
			var e := BattleEvent.new()
			e.name = BattleEvent.EFFECT_RESOLVED
			e.side = side
			e.payload = {"effect": ArrowTrick.EFFECT, "phase": ArrowTrick.KEEP, "uid": thread.uid}
			r.log.append(e)
		s.events.last_battle = {"player": s.compile_player(), "node": node.id}
		s.events.battle_finished.emit(node, r, true)
	settle.call(0)
	t.eq([thread.charges(), wood.charges()], [18, 29], "收回来：牵线箭不扣，木箭照扣")
	settle.call(-1)
	t.eq([thread.charges(), wood.charges()], [17, 28], "没收回来：各扣一支")
	settle.call(1)
	t.eq([thread.charges(), wood.charges()], [16, 27], "对手收回的不算我的")


static func run_words(t: TestCase) -> void:
	t.begin("ARROW-01 · 战记和存档包：点名哪种箭，写进包里再读出来打得一样")
	var db := U1._db()
	var spec := _with(db, &"whistling_arrows", [[&"shortsword", Vector2i(2, 1)]])
	var r := U1._fight(spec, U1._dummy(), 5.0)
	var lines := BattleNarrator.lines(r, ["我", "敌"], [CombatantSpec.item_names(spec, db), {}]).map(func(l: Dictionary) -> String: return l["text"])
	t.check("\n".join(lines).contains("哨箭"), "战记点名哨箭")
	t.eq(_notes(r, ArrowTrick.CHEER).size(), 1, "只在第一次写，不刷屏")
	var rules: Array[AbilityRule] = []
	var packed: Dictionary = JSON.parse_string(JSON.stringify(BattleInputCodec.encode(spec, rules, {})))
	var back := BattleInputCodec.decode(packed, rules)
	t.eq(U1._fight(back, U1._dummy(), 5.0).to_dict()["log"].size(), r.to_dict()["log"].size(), "读回来打得一样")
	t.check(spec.item_of(H._uid(spec, BOW)).estimated_dps() > 0.0, "估得出每秒伤害")
	var g := _with(db, &"gravel_arrows")
	var p := _with(db, &"poison_arrows")
	var ratio := g.item_of(H._uid(g, BOW)).estimated_dps() / p.item_of(H._uid(p, BOW)).estimated_dps()
	t.check(absf(ratio - 1.2) < 0.01, "碎石箭按两下六成估：%.2f" % ratio)
