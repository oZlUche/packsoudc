## INSTR-01：五件乐器 —— 各自响的时候做什么、什么时候合上、合上补多少、战记、连线和来源
extends RefCounted

const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
const NEW: Array[StringName] = [&"hide_drum", &"bone_flute", &"hand_bell", &"reed_pipe", &"horn_lute"]


static func _notes(r: BattleResult, phase: String) -> Array:
	return U1._effect(r, Instruments.EFFECT).filter(func(e: BattleEvent) -> bool: return String(e.payload["phase"]) == phase)


static func _times(rows: Array) -> Array:
	return rows.map(func(e: BattleEvent) -> float: return H._sec(e.time))


static func _late(spec: CombatantSpec, id: StringName, sec: float) -> CombatantSpec:
	spec.item_of(H._uid(spec, id)).late = StatMath.from_float(sec)
	return spec


## 每次出手的那一下原值：[时刻, 原值]，只看 [param id]
static func _dealt(r: BattleResult, spec: CombatantSpec, id: StringName) -> Array:
	var out := []
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == H._uid(spec, id):
			out.append([H._sec(e.time), StatMath.to_float(e.get_int(&"raw"))])
	return out


static func run_catalog(t: TestCase) -> void:
	t.begin("INSTR-01 · 五件都在：格数、稀有度、重量、说明留空，搜得到、打得到，能错峰")
	var db := U1._db()
	var want := {&"hide_drum": [4, 1, 4], &"bone_flute": [2, 1, 1], &"hand_bell": [1, 2, 1], &"reed_pipe": [3, 2, 1], &"horn_lute": [5, 3, 5]}
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var recipes := SmithRecipeDef.load_all()
	for id in NEW:
		var d := db.get_def(id)
		t.eq([d.cell_count(), d.rarity, d.weight, d.description], want[id] + [""], "%s 格数、稀有度、重量、说明空" % id)
		t.check(cands.has(id) and SmithRecipeDef.find(recipes, StringName("smith_" + id)) != null, "%s 搜得到、有配方" % id)
		t.check(Formal.LATER.has(id), "%s 不进固定种子的随机池" % id)
		t.check(Stagger.fits(d), "%s 能错峰" % id)
		t.check(d.combat.rules[0].costs.is_empty(), "%s 不耗耐力" % id)
		t.check((d.combat.rules[0].effects[0] as RingInstrument).describe() != "", "%s 有字" % id)


static func run_drum(t: TestCase) -> void:
	t.begin("INSTR-01 · 皮鼓：每 3 秒，挨着的近战武器下一下 +15%，用掉就没；没挨着的、远程的没有")
	var db := U1._db()
	var rows := [[&"shortsword", Vector2i(2, 0)]]
	var plain := H._steady(H._kit(db, rows))
	var spec := H._steady(H._kit(db, [[&"hide_drum", Vector2i(0, 0)]] + rows))
	var base: float = _dealt(U1._fight(plain, U1._dummy(), 10.0), plain, &"shortsword")[0][1]
	var hits := _dealt(U1._fight(spec, U1._dummy(), 10.0), spec, &"shortsword")
	var last := 0.0
	var skip := false
	for h: Array in hits:
		var beat := floorf(float(h[0]) / 3.0) * 3.0
		if is_equal_approx(beat, float(h[0])):
			last = float(h[0]) - 0.01     # 同一刻谁先看摆放先后，这一下和下一下都不比
			skip = true
			continue
		if skip:
			skip = false
			last = float(h[0])
			continue
		var armed := beat > last
		t.check(absf(float(h[1]) - base * (1.15 if armed else 1.0)) < 0.01, "%s 秒：%s，平时 %s" % [h[0], h[1], base])
		last = float(h[0])
	t.check(hits.any(func(h: Array) -> bool: return float(h[1]) > base * 1.1), "加到过")
	for row: Array in [[&"shortsword", Vector2i(4, 0)], [&"shortbow", Vector2i(2, 0)]]:
		var far := H._kit(db, [[&"hide_drum", Vector2i(0, 0)], row])
		t.eq(_notes(U1._fight(far, U1._dummy(), 7.0), Instruments.CHEER).size(), 0, "%s 不算" % row[0])


static func run_flute(t: TestCase) -> void:
	t.begin("INSTR-01 · 骨笛：每 2 秒回 4 点耐力")
	var spec := H._kit(U1._db(), [[&"bone_flute", Vector2i(0, 0)], [&"greatsword", Vector2i(3, 0)]], 100000.0, 60.0, 0.0)
	var r := U1._fight(spec, U1._dummy(), 9.0)
	var got := U1._effect(r, "change_resource").filter(func(e: BattleEvent) -> bool: return e.get_int(&"uid") == H._uid(spec, &"bone_flute"))
	t.eq(H._fires(r, spec, &"bone_flute"), [2.0, 4.0, 6.0, 8.0], "2、4、6、8 秒响")
	t.check(not got.is_empty() and got.all(func(e: BattleEvent) -> bool: return e.get_int(&"amount") == StatMath.from_float(4.0)), "每次 4 点")


static func run_bell(t: TestCase) -> void:
	t.begin("INSTR-01 · 手铃：推迟对手最快就绪的武器 0.2 秒；一堆手铃也锁不住，和抛网、钩绳箭一起也锁不住")
	var db := U1._db()
	var foe := H._kit(db, [[&"longsword", Vector2i(0, 0)], [&"greatsword", Vector2i(3, 0)]])
	var one := U1._fight(H._kit(db, [[&"hand_bell", Vector2i(0, 0)]]), foe, 12.0)
	t.eq(_notes(one, Instruments.DELAY).map(func(e: BattleEvent) -> int: return e.get_int(&"fp")), [StatMath.from_float(0.2), StatMath.from_float(0.2), StatMath.from_float(0.2)], "4、8、12 秒各 0.2 秒")
	var free := H._fires(U1._fight(U1._dummy(), foe, 30.0), foe, &"longsword", 1).size()
	var many: Array = [[&"casting_net", Vector2i(0, 0)], [&"shortbow", Vector2i(3, 0)], [&"hook_arrows", Vector2i(4, 1)], [&"bone_flute", Vector2i(7, 0)]]
	for x in 8:
		for y in [4, 5]:
			many.append([&"hand_bell", Vector2i(x, y)])
	var pile := H._kit(db, many)
	var i := 0
	for it: CompiledItem in pile.items:     # 错开，最密的情形
		if it.def_id == &"hand_bell":
			it.late = StatMath.from_float(i * 0.25)
			i += 1
	var r := U1._fight(pile, foe, 30.0)
	var held := H._fires(r, foe, &"longsword", 1).size()
	t.check(held * 2 >= free, "十六个手铃加抛网、钩绳箭：长剑还能出手 %d 次，平时 %d 次" % [held, free])
	t.check(H._fires(r, foe, &"greatsword", 1).size() > 0, "双手剑也还能出手")


static func run_reed(t: TestCase) -> void:
	t.begin("INSTR-01 · 芦管：去掉自己层数最多的减益 2 层")
	var db := U1._db()
	var spec := H._kit(db, [[&"reed_pipe", Vector2i(0, 0)]])
	var foe := H._kit(db, [[&"shortbow", Vector2i(0, 0)], [&"poison_arrows", Vector2i(1, 1)]])
	var r := U1._fight(spec, foe, 11.0)
	var gone: Array = r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_UNSTACKED and e.side == 0 and String(e.payload.get("reason", "")) == "removed")
	t.eq(gone.map(func(e: BattleEvent) -> Array: return [H._sec(e.time), String(e.payload["buff"]), e.get_int(&"delta")]), [[5.0, "poison", -2], [10.0, "poison", -2]], "5、10 秒各去 2 层中毒")
	t.eq(U1._fight(spec, U1._dummy(), 6.0).log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_UNSTACKED).size(), 0, "身上没有减益就什么也不做")


static func run_lute(t: TestCase) -> void:
	t.begin("INSTR-01 · 角琴：每 6 秒，挨着的武器剩余等待缩短 50%")
	var db := U1._db()
	var spec := H._kit(db, [[&"horn_lute", Vector2i(0, 0)], [&"greatsword", Vector2i(2, 0)], [&"longsword", Vector2i(6, 0)]])
	_late(spec, &"greatsword", 1.5)     # 大剑 2 秒一下，挪开免得正好同一刻
	var r := U1._fight(spec, U1._dummy(), 6.0)
	var rows := _notes(r, Instruments.HURRY)
	t.eq(rows.map(func(e: BattleEvent) -> int: return e.get_int(&"target")), [H._uid(spec, &"greatsword")], "只有挨着的那把")
	var alone := _late(H._kit(db, [[&"greatsword", Vector2i(2, 0)]]), &"greatsword", 1.5)
	var a := H._fires(U1._fight(alone, U1._dummy(), 14.0), alone, &"greatsword")
	var b := H._fires(U1._fight(spec, U1._dummy(), 14.0), spec, &"greatsword")
	var next: float = a.filter(func(s: float) -> bool: return s > 6.0)[0]
	var sooner: float = b.filter(func(s: float) -> bool: return s > 6.0)[0]
	t.check(absf((next - 6.0) * 0.5 - (sooner - 6.0)) < 0.02, "6 秒后的下一次：%s 变 %s" % [next, sooner])


static func run_window(t: TestCase) -> void:
	t.begin("INSTR-01 · 0.2 秒边界：差 0.2 秒合上，差 0.21 秒不合；先响后响都补到两份；同名不合")
	var db := U1._db()
	var foe := H._kit(db, [[&"greatsword", Vector2i(0, 0)]])
	for row: Array in [[1.8, 1], [1.79, 0], [2.2, 1], [2.21, 0], [2.0, 1]]:
		var spec := _late(H._kit(db, [[&"bone_flute", Vector2i(0, 0)], [&"hand_bell", Vector2i(1, 0)], [&"greatsword", Vector2i(3, 0)]], 100000.0, 60.0, 0.0), &"bone_flute", row[0])
		var r := U1._fight(spec, foe, 4.5)
		t.eq(_notes(r, Instruments.PAIR).size(), row[1], "骨笛 %.2f 秒、手铃 4 秒" % (2.0 + float(row[0])))
		var got := 0
		for e in U1._effect(r, "change_resource"):
			got += e.get_int(&"amount") if e.get_int(&"uid") == H._uid(spec, &"bone_flute") else 0
		t.eq(got, StatMath.from_float(4.0) * (1 + int(row[1])), "骨笛一共回 %d 份" % (1 + int(row[1])))
		var slow := 0
		for e in _notes(r, Instruments.DELAY):
			slow += e.get_int(&"fp")
		t.eq(slow, StatMath.from_float(0.2) * (1 + int(row[1])), "手铃一共推 %d 份" % (1 + int(row[1])))
	var twins := H._kit(db, [[&"bone_flute", Vector2i(0, 0)], [&"bone_flute", Vector2i(1, 0)]])
	t.eq(_notes(U1._fight(twins, foe, 9.0), Instruments.PAIR).size(), 0, "两支骨笛不合")


static func run_double(t: TestCase) -> void:
	t.begin("INSTR-01 · 合上时每一种都是两份：鼓 +30%、芦管 4 层、角琴让那把马上出手")
	var db := U1._db()
	# 皮鼓 6 秒那次和骨笛合上
	var spec := H._steady(H._kit(db, [[&"hide_drum", Vector2i(0, 0)], [&"greatsword", Vector2i(2, 0)], [&"bone_flute", Vector2i(6, 0)]]))
	_late(spec, &"greatsword", 0.5)
	var alone := H._steady(H._kit(db, [[&"greatsword", Vector2i(2, 0)]]))
	var base: float = _dealt(U1._fight(alone, U1._dummy(), 9.0), alone, &"greatsword")[0][1]
	var r := U1._fight(spec, U1._dummy(), 9.0)
	t.eq(_times(_notes(r, Instruments.PAIR)), [6.0], "骨笛和皮鼓第 6 秒合上")
	var after: Array = _dealt(r, spec, &"greatsword").filter(func(h: Array) -> bool: return float(h[0]) > 6.0)
	t.check(absf(float(after[0][1]) - base * 1.3) < 0.01, "合上之后那一下 +30%%：%s 对 %s" % [after[0][1], base])
	# 芦管 5 秒、手铃推到 5 秒
	var foe := H._kit(db, [[&"shortbow", Vector2i(0, 0)], [&"poison_arrows", Vector2i(1, 1)]])
	for late: float in [0.9, 1.0, 1.1]:
		var reed := _late(H._kit(db, [[&"reed_pipe", Vector2i(0, 0)], [&"hand_bell", Vector2i(1, 0)]]), &"hand_bell", late)
		var n := 0
		var had := 0
		for e: BattleEvent in U1._fight(reed, foe, 5.5).log:
			if e.name == BattleEvent.STATUS_UNSTACKED and e.side == 0 and String(e.payload.get("reason", "")) == "removed":
				n -= e.get_int(&"delta")
				had = maxi(had, e.get_int(&"stacks") - e.get_int(&"delta"))
		t.eq(n, mini(4, had), "手铃 %.1f 秒：去 4 层（当时有 %d 层）" % [4.0 + late, had])
	# 角琴 6 秒，手铃推到前后各一次
	for late: float in [1.9, 2.1]:
		var lute := _late(H._kit(db, [[&"horn_lute", Vector2i(0, 0)], [&"greatsword", Vector2i(2, 0)], [&"hand_bell", Vector2i(6, 0)]]), &"hand_bell", late)
		_late(lute, &"greatsword", 1.5)
		var ring := maxf(6.0, 4.0 + late)
		var hit := H._fires(U1._fight(lute, foe, 7.0), lute, &"greatsword").filter(func(x: float) -> bool: return x > 5.6)
		t.check(not hit.is_empty() and absf(float(hit[0]) - ring) < 0.02, "手铃 %.1f 秒：合上那一刻马上出手（%s）" % [4.0 + late, hit])


static func run_order(t: TestCase) -> void:
	t.begin("INSTR-01 · 一次只和一件合上：三件同时响，先响的两件配，第三件单着，每次都一样")
	var db := U1._db()
	var spec := H._kit(db, [[&"bone_flute", Vector2i(0, 0)], [&"hand_bell", Vector2i(1, 0)], [&"reed_pipe", Vector2i(2, 0)]])
	_late(spec, &"bone_flute", 3.0)
	_late(spec, &"hand_bell", 1.0)
	var foe := H._kit(db, [[&"greatsword", Vector2i(0, 0)]])
	var first := _notes(U1._fight(spec, foe, 5.5), Instruments.PAIR)
	t.eq(first.map(func(e: BattleEvent) -> Array: return [e.get_int(&"target"), e.get_int(&"uid")]), [[H._uid(spec, &"bone_flute"), H._uid(spec, &"hand_bell")]], "骨笛和手铃合上")
	for i in 3:
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + i
		t.eq(_notes(BattleSim.run(spec, foe, rng, 5.5), Instruments.PAIR).map(func(e: BattleEvent) -> int: return e.get_int(&"uid")), first.map(func(e: BattleEvent) -> int: return e.get_int(&"uid")), "种子 %d 一样" % i)
	# 四件同时响 = 两对
	var four := H._kit(db, [[&"bone_flute", Vector2i(0, 0)], [&"hand_bell", Vector2i(1, 0)], [&"reed_pipe", Vector2i(2, 0)], [&"hide_drum", Vector2i(3, 0)]])
	_late(four, &"bone_flute", 3.0)
	_late(four, &"hand_bell", 1.0)
	_late(four, &"hide_drum", 2.0)
	t.eq(_notes(U1._fight(four, foe, 5.5), Instruments.PAIR).size(), 2, "四件两对")


static func run_haste(t: TestCase) -> void:
	t.begin("INSTR-01 · 急速、减速改了响的时刻，合不合照新的时刻算")
	var db := U1._db()
	var foe := U1._dummy()
	var rows := [[&"hide_drum", Vector2i(0, 0)], [&"bone_flute", Vector2i(3, 0)]]
	t.eq(_times(_notes(U1._fight(H._kit(db, rows), foe, 12.5), Instruments.PAIR)), [6.0, 12.0], "平常：6、12 秒")
	for row: Array in [[1.5, [4.0, 8.0, 12.0]], [1.2, [10.0]]]:     # 鼓 2 秒一响、2.5 秒一响
		var spec := H._kit(db, rows)
		spec.item_of(H._uid(spec, &"hide_drum")).stats.ensure(BattleStats.HASTE).base = StatMath.from_float(row[0])
		var at := _times(_notes(U1._fight(spec, foe, 12.5), Instruments.PAIR))
		var drum := H._fires(U1._fight(spec, foe, 12.5), spec, &"hide_drum")
		var flute := H._fires(U1._fight(spec, foe, 12.5), spec, &"bone_flute")
		var want := flute.filter(func(s: float) -> bool: return drum.any(func(d: float) -> bool: return absf(d - s) < 0.205))
		t.eq(at.size(), want.size(), "急速 %.1f：鼓 %s，合上 %s" % [row[0], drum, at])
		t.check(at != [6.0, 12.0], "和平常不一样")


static func run_words(t: TestCase) -> void:
	t.begin("INSTR-01 · 战记写「合上了」，写进存档包再读出来打得一样；战斗里连线亮一下就灭")
	var db := U1._db()
	var spec := H._kit(db, [[&"hide_drum", Vector2i(0, 0)], [&"shortsword", Vector2i(2, 0)], [&"bone_flute", Vector2i(4, 0)], [&"hand_bell", Vector2i(5, 0)], [&"horn_lute", Vector2i(6, 0)]])
	var foe := H._kit(db, [[&"longsword", Vector2i(0, 0)]])
	var r := U1._fight(spec, foe, 13.0)
	var text := "\n".join(BattleNarrator.lines(r, ["我", "敌"], [CombatantSpec.item_names(spec, db), CombatantSpec.item_names(foe, db)]).map(func(l: Dictionary) -> String: return l["text"]))
	t.check(text.contains("合上了") and text.contains("手铃震得长剑慢了"), "战记有合上了、手铃推迟谁")
	var rules: Array[AbilityRule] = []
	var packed: Dictionary = JSON.parse_string(JSON.stringify(BattleInputCodec.encode(spec, rules, {})))
	t.eq(U1._fight(BattleInputCodec.decode(packed, rules), foe, 13.0).to_dict()["log"].size(), r.to_dict()["log"].size(), "读回来打得一样")
	var o := CooldownOverlay.new()
	o.link(1, 2, 6.0)
	for row: Array in [[6.1, 1], [6.7, 0]]:
		o.now = row[0]
		t.eq(o.linked().size(), row[1], "%.1f 秒" % float(row[0]))
	o.note_cycle(3, 1.0, 5.0)
	o.hurry_cycle(3, 2.0, 1.0)
	t.eq(o.cycles[3][1], 4.0, "提前的那把，画面上的冷却也提前")
	o.free()


static func run_markers(t: TestCase) -> void:
	t.begin("INSTR-01 · 指着皮鼓时，挨着的格子画得出增益标记（点亮的那格不再报错）")
	var db := U1._db()
	var board := U1._board()
	var drum := U1._put(board, db, &"hide_drum", Vector2i(0, 0))
	U1._put(board, db, &"greatsword", Vector2i(2, 0))
	var view := InventoryView.new()
	view.inventory = board
	var lit: Array = view._grant_lit(drum)
	t.eq(lit.get_typed_builtin(), TYPE_INT, "交给邻接规则的是整数数组")
	var p := drum.def.adjacency
	var marks := {}
	view._collect_markers(marks, drum, p.grant_cells, p.grant_filter, p.grant_filter_all, "grant")
	t.eq([marks[Vector2i(2, 0)], marks[Vector2i(0, 2)]], [[["grant", true]], [["grant", false]]], "双手剑那格点亮，空格没点亮")
	view.free()
