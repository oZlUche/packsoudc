extends RefCounted
## QA-Entrust-Coverage #decision-313-290 MOD-290：诊断包（[BattleInputCodec]）保留双方每件的调用关系（calls 目标 UID、stopped）。
## 种子 41、30 秒三组：无调用、正常编译的测试定义（[method BattleCompiler.resolve_calls]）、仅测试手设；双方各做一次。
## 原战斗与抓包重跑、再解再抓的第二轮逐项比：调用关系、事件、胜方、时长、余血。旧包（无调用 / 缺字段）兼容：字节不变、读回 0 / false。

const Diag := preload("res://tests/battle/test_diag_pack.gd")
const P04 := preload("res://tests/battle/test_p04_call.gd")
const SEED := 41
const LIMIT := 30.0


static func _rng() -> RandomNumberGenerator:
	return Diag._rng(SEED)


static func _relations(spec: CombatantSpec) -> Array:
	var out: Array = []
	for it in spec.items:
		out.append([it.source_uid, it.calls, it.stopped])
	return out


static func _has_calls(spec: CombatantSpec) -> bool:
	return spec.items.any(func(it: CompiledItem) -> bool: return it.calls != 0 or it.stopped)


## 长剑 + 短剑（无调用）
static func _plain(db: ItemDatabase) -> CombatantSpec:
	return BattleCompiler.compile_board(Diag._board(["longsword", "shortsword"], Vector2i(5, 5), db), CombatantBaseline.with_hp(100.0))


## 正常编译：测试定义的驱动（带 CallItem）摆在被调用物右边，编译器按棋盘配出 calls / stopped
static func _compiled_call() -> CombatantSpec:
	var row := P04._row([P04._callee(), P04._driver()])
	var inp := CompileInput.new()
	inp.baseline = CombatantBaseline.with_hp(100.0)
	return BattleCompiler.compile(row["board"], inp)


## 仅测试手设：编译后让第一件带规则的武器调用第二件（#2254 run_unencoded_calls 的构造）
static func _hand_call(db: ItemDatabase) -> CombatantSpec:
	var a := _plain(db)
	var idx: Array = []
	for i in a.items.size():
		if not a.items[i].rules.is_empty():
			idx.append(i)
	if idx.size() >= 2:
		a.items[idx[0]].calls = a.items[idx[1]].source_uid
		a.items[idx[1]].stopped = true
	return a


static func _groups(db: ItemDatabase) -> Array:
	return [["无调用", _plain(db), false], ["正常编译的测试定义", _compiled_call(), true], ["仅测试手设", _hand_call(db), true]]


static func run_three_groups(t: TestCase) -> void:
	t.begin("MOD-290 · 种子 41、30 秒三组 × 双方：原战斗与抓包重跑、第二轮再抓逐项一样（调用关系、事件、胜方、时长、余血）")
	var db := Diag._items()
	for g in _groups(db):
		var me: CombatantSpec = g[1]
		t.eq(_has_calls(me), bool(g[2]), "%s：构造里%s调用关系" % [g[0], "有" if g[2] else "没有"])
		for side in [0, 1]:
			var foe := Diag._foe(db)
			var a := me if side == 0 else foe
			var b := foe if side == 0 else me
			var tag := "%s / 在%s方" % [g[0], "我" if side == 0 else "对"]
			var pack := BattleDiagPack.capture(a, b, _rng(), LIMIT, null, {})
			var original := BattleDiagPack.summary(BattleSim.run(a, b, _rng(), LIMIT, null))
			var specs := pack.specs()
			t.eq([_relations(specs[0]), _relations(specs[1])], [_relations(a), _relations(b)], "%s：读回的调用关系" % tag)
			var first := BattleDiagPack.summary(pack.rerun())
			t.eq(BattleDiagPack.compare(original, first), {}, "%s：重跑同原战斗（事件、胜方、时长、余血）" % tag)
			var again := BattleDiagPack.capture(specs[0], specs[1], _rng(), LIMIT, null, {})
			t.eq(JSON.stringify(JSON.from_native(again.sides)), JSON.stringify(JSON.from_native(pack.sides)), "%s：第二轮再抓，两方逐字一样" % tag)
			t.eq(BattleDiagPack.compare(original, BattleDiagPack.summary(again.rerun())), {}, "%s：第二轮重跑同原战斗" % tag)


static func run_old_packs(t: TestCase) -> void:
	t.begin("MOD-290 · 旧包兼容：无调用的包不多出字段（字节不变）；缺字段读回 0 / false，不猜丢掉的关系")
	var db := Diag._items()
	var plain := BattleDiagPack.capture(_plain(db), Diag._foe(db), _rng(), LIMIT, null, {})
	var keys: Array = []
	for s in plain.sides:
		for row in s["items"]:
			for k in ["calls", "stopped"]:
				if (row as Dictionary).has(k):
					keys.append(k)
	t.eq(keys, [], "无调用：编出来没有 calls / stopped 字段")
	var hand := _hand_call(db)
	var foe := Diag._foe(db)
	var pack := BattleDiagPack.capture(hand, foe, _rng(), LIMIT, null, {})
	var found := 0
	for row in pack.sides[0]["items"]:
		found += int((row as Dictionary).has("calls")) + int((row as Dictionary).has("stopped"))
	t.eq(found, 2, "有调用：只写调用方的 calls 与被调方的 stopped")
	for row in pack.sides[0]["items"]:
		(row as Dictionary).erase("calls")
		(row as Dictionary).erase("stopped")
	var old := pack.specs()
	t.check(not _has_calls(old[0]) and not _has_calls(old[1]), "去掉字段的旧包：读回全是 0 / false")
	for it in hand.items:
		it.calls = 0
		it.stopped = false
	t.eq(BattleDiagPack.compare(BattleDiagPack.summary(BattleSim.run(hand, foe, _rng(), LIMIT, null)), BattleDiagPack.summary(pack.rerun())), {},
		"旧包重跑 = 按无调用打（不补关系）")
