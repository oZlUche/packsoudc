## HUNTER-02：四张图自己的猎手（设计稿 docs/plans/2026-12-23-hunters-and-ruins-foes.md 上半）——
## 本地猎手约占一半，没写的图照旧；四条战斗规则；遇到时写的数就是打的数，挪动后跟着变；读档不换人；胜率和现有猎手同档相近
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Hunt := preload("res://tests/run/test_ridge_hunter_01.gd")
const LOCALS := {&"thunder_ridge": &"rope_cutter", &"clockwork_hourglass": &"spring_tender", &"sunken_mine": &"body_hauler", &"frozen_ford": &"sled_hound",
	&"tangled_wood": &"snare_setter", &"stranded_hulk": &"wreck_salvor"}     # 后两名：HUNTER-03
const SEEDS := 200
const FIGHTS := 60


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


## 一局、一只猎手，指明是不是本地人
static func _met(chapter: StringName, local: bool) -> RunState:
	for run_seed in range(1, 60):
		var s := Hunt._begin(chapter, run_seed, &"small")
		if s == null or s.hunters == null:
			continue
		if not s.hunters.has_spawned:
			s.hunters.spawn()
		for h in s.hunters.hunters:
			if (h.local != &"") == local and not h.is_errand():
				return s
		s.dispose()
	return null


static func _hunter(s: RunState, local: bool) -> Hunter:
	for h in s.hunters.hunters:
		if (h.local != &"") == local and not h.is_errand():
			return h
	return null


## 只会 [param who] 那一手、不会倒的对手
static func _foe(c: TestSupport.Content, who: StringName, stamina := 60.0) -> CombatantSpec:
	var content: Dictionary = Trio._build(c, who, 1, 1)["content"]
	EnemyKit.stamp_hp(content, 600.0)
	EnemyKit.stamp_stamina(content, stamina)
	return EnemyKit.spec_of(content, c.enemies, c.pool, c.items)


static func _fires(r: BattleResult, side: int, uid: int) -> Array[float]:
	var out: Array[float] = []
	for e in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == side and e.get_int(&"uid") == uid:
			out.append(snappedf(StatMath.to_float(e.time), 0.01))
	return out


static func _notes(r: BattleResult) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == FoeTrick.EFFECT:
			out.append(e)
	return out


static func _weapon(spec: CombatantSpec, id: StringName) -> int:
	for it in spec.items:
		if it.def_id == id:
			return it.source_uid
	return 0


static func run_share(t: TestCase) -> void:
	t.begin("HUNTER-02 · 每张图 200 个种子：本地猎手约占一半；没写的图一只都没有")
	for chapter: StringName in LOCALS.keys() + [&"slice_ruins", &"free_mode"]:
		var content := TestSupport.load_content(String(chapter), ["hunter_defs"])
		for who in ErrandHunter.WHO:     # HUNTER-04 的两位另数
			content.enemies._enemies.erase(who)
		var all := 0
		var hits := 0
		var odd: Array = []
		for run_seed in range(1, SEEDS + 1):
			var s := RunState.start(content.chapter, run_seed, content.items, content.enemies, content.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [],
				Hunt._diff(), content.hunter_defs, &"small")
			if s == null:
				continue
			s.pick_spawn(s.map.entry_ids[0])
			if s.hunters != null and not s.hunters.has_spawned:
				s.hunters.spawn()
			for h in (s.hunters.hunters if s.hunters != null else [] as Array[Hunter]):
				all += 1
				if h.local != &"":
					hits += 1
					if h.local != LOCALS.get(chapter, &""):
						odd.append(h.local)
			s.dispose()
		t.check(all >= SEEDS, "%s：%d 只猎手" % [chapter, all])
		t.eq(odd, [], "%s：没有别处的人" % chapter)
		if LOCALS.has(chapter):
			t.check(absf(float(hits) / all - 0.5) <= 0.08, "%s：%d / %d 是本地人" % [chapter, hits, all])
		else:
			t.eq(hits, 0, "%s 照旧" % chapter)


static func run_who(t: TestCase) -> void:
	t.begin("HUNTER-02 · 是本地人就打他，不是就从猎手池抽；存一次读回来还是这个人")
	for chapter: StringName in LOCALS:
		for local in [true, false]:
			var s := _met(chapter, local)
			t.check(s != null, "%s 找得到这一局" % chapter)
			if s == null:
				continue
			var h := _hunter(s, local)
			var back := Hunter.from_dict(JSON.parse_string(JSON.stringify(h.to_dict())))
			t.eq(back.local, h.local, "%s 存读" % chapter)
			var got := StringName(String(s.hunters.build_content(back, s.current_node()).get("enemy", "")))
			t.eq(got == LOCALS[chapter], local, "%s 来的是 %s" % [chapter, got])
			s.dispose()
	var old := {"uid": 3, "def": "hunter_1"}
	t.eq(Hunter.from_dict(old).local, &"", "老存档没有这一项：照旧")


static func run_spring(t: TestCase) -> void:
	t.begin("HUNTER-02 · 上弦匠：每打中一次快 0.3 秒，最快 1.2 秒；被减速、停手一次回到 3 秒")
	var c := _c()
	var foe := _foe(c, &"spring_tender")
	var uid := _weapon(foe, &"spring_wrench")
	var times := _fires(BattleSim.run(Trio._player(c, [], 90000.0), foe, Trio._rng(1), 26.0), 1, uid)
	var gaps: Array = []
	for i in range(1, times.size()):
		gaps.append(snappedf(times[i] - times[i - 1], 0.01))
	t.eq(gaps.slice(0, 8), [2.7, 2.4, 2.1, 1.8, 1.5, 1.2, 1.2, 1.2], "一下比一下快")
	var slowed := BattleSim.run(Trio._player(c, ["club"], 90000.0), foe, Trio._rng(1), 26.0)
	var late := _fires(slowed, 1, uid)
	t.check(range(1, late.size()).all(func(i: int) -> bool: return late[i] - late[i - 1] >= 3.0), "一直挨着减速就一直是 3 秒以上一下：%s" % str(late))
	var tired := _foe(c, &"spring_tender", 0.3)
	t.check(not _notes(BattleSim.run(Trio._player(c, [], 90000.0), tired, Trio._rng(1), 26.0)).is_empty(), "耐力不够停一次也回到头，战记里写一条")


static func run_rope(t: TestCase) -> void:
	t.begin("HUNTER-02 · 割绳人：第 3 秒停最下面有东西的那一行 5 秒，只割一次；上面的照打；空背包、只有包都不出错")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(0, 0)], ["knife", Vector2i(3, 5)], ["club", Vector2i(5, 2)]])
	var me := Bosses._compile(board, 90000.0)
	var low := FoePrepare.bottom_uids(board, me)
	t.eq(low.map(func(u: int) -> Vector2i: return board.get_item(u).origin), [Vector2i(3, 5), Vector2i(5, 2)], "占到最下一行的两件，从左到右")
	var foe := _foe(c, &"rope_cutter")
	foe.trick_uids = low
	var r := BattleSim.run(me, foe, Trio._rng(1), 20.0)
	for item in board.items():
		var hit := _fires(r, 0, item.uid).any(func(x: float) -> bool: return x > 3.0 and x < 8.0)
		t.eq(hit, not low.has(item.uid), "%s 在 3～8 秒之间出没出手" % str(item.origin))
	t.check(_fires(r, 0, low[0]).any(func(x: float) -> bool: return x >= 8.0), "之后接着打")
	t.eq(_notes(r).size(), 1, "只割一次")
	t.eq(StatMath.to_float(_notes(r)[0].time), 3.0, "第 3 秒")
	t.eq(FoePrepare.bottom_uids(Bosses._board(t, c, []), me), [] as Array[int], "空背包")
	foe.trick_uids = [] as Array[int]
	t.eq(_notes(BattleSim.run(me, foe, Trio._rng(1), 5.0)).size(), 1, "没东西可割也照走一遍")


static func _first_hit(r: BattleResult, uid: int) -> float:
	for e in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"uid") == uid:
			return StatMath.to_float(e.get_int(&"amount"))
	return -1.0


static func run_cargo_and_cold(t: TestCase) -> void:
	t.begin("HUNTER-02 · 背尸人按材料件数加伤害，40% 封顶；雪橇犬按咬中时的【寒冷】层数加，6 点封顶")
	var c := _c()
	t.eq([0, 3, 10, 25].map(func(n: int) -> int: return CargoWeight.percent_of(n)), [0, 12, 40, 40], "一件 4%，最多 40%")
	var foe := _foe(c, &"body_hauler")
	var uid := _weapon(foe, &"corpse_hook")
	var plain := _first_hit(BattleSim.run(Trio._player(c, [], 9000.0), foe, Trio._rng(4), 6.0), uid)
	foe.trick_value = 40
	var loaded := _first_hit(BattleSim.run(Trio._player(c, [], 9000.0), foe, Trio._rng(4), 6.0), uid)
	t.check(absf(loaded / plain - 1.4) < 0.01, "%s → %s" % [plain, loaded])
	var hound := _foe(c, &"sled_hound")
	var fangs := _weapon(hound, &"sled_fangs")
	var got: Array = []
	for stacks in [0, 40]:
		var me := Trio._player(c, [], 9000.0)
		if stacks > 0:
			var give := ApplyStatus.new()
			give.target = CombatEffect.Target.SELF
			give.buff = ContentLibrary.buffs().get(&"chill", null)
			give.stacks = stacks
			var rule := AbilityRule.new()
			rule.trigger = OnBattleStart.new()
			rule.cadence = Always.new()
			rule.effects.append(give)
			var base := CombatantBaseline.with_hp(9000)
			me = BattleCompiler.compile(GridInventory.new(Vector2i(8, 6), 0, false), CompileInput.of(base, [] as Array[StatModifier], [rule] as Array[AbilityRule]))
		got.append(_first_hit(BattleSim.run(me, hound, Trio._rng(2), 3.0), fangs))
	t.eq(got[1] - got[0], 6.0, "很冷的人多挨 6 点：%s" % str(got))


static func run_intel_is_real(t: TestCase) -> void:
	t.begin("HUNTER-02 · 遇到时写的数 = 真打的数；放下、拿走一件立刻变；不是本地人不写")
	var mine := _met(&"sunken_mine", true)
	var h := _hunter(mine, true)
	var before := LocalHunter.intel(mine, h.uid)
	t.check(before.contains("现在多 0%"), before)
	var ore := ItemInstance.create(mine.items.get_def(&"copper_ingot"))
	t.check(mine.board.try_add(ore), "包里放一件材料")
	t.check(LocalHunter.intel(mine, h.uid).contains("现在多 4%"), LocalHunter.intel(mine, h.uid))
	mine.hunters.fight(mine.current_node(), h.uid, null)
	t.eq((mine.events.last_battle["enemy"] as CombatantSpec).trick_value, 4, "打的就是这个数")
	mine.dispose()

	var ford := _met(&"frozen_ford", true)
	h = _hunter(ford, true)
	var cold := ChillModule.of(ford)
	t.check(LocalHunter.intel(ford, h.uid).contains("现在开战有 0 层"), LocalHunter.intel(ford, h.uid))
	cold.level = 2
	t.check(LocalHunter.intel(ford, h.uid).contains("现在开战有 %d 层" % cold.opening_stacks()), LocalHunter.intel(ford, h.uid))
	ford.hunters.fight(ford.current_node(), h.uid, null)
	t.eq((ford.events.last_battle["enemy"] as CombatantSpec).trick_value, cold.opening_stacks(), "打的就是这几层")
	ford.dispose()

	var ridge := _met(&"thunder_ridge", true)
	h = _hunter(ridge, true)
	var spec := CombatantSpec.new()
	spec.trick = &"rope_cut"
	FoePrepare.apply(ridge, spec)
	t.check(not spec.trick_names.is_empty(), "包里有一把短剑")
	for n in spec.trick_names:
		t.check(LocalHunter.intel(ridge, h.uid).contains(n), "点了名：%s" % n)
	ridge.hunters.fight(ridge.current_node(), h.uid, null)
	t.eq((ridge.events.last_battle["enemy"] as CombatantSpec).trick_uids, spec.trick_uids, "割的就是这几件")
	ridge.dispose()

	var other := _met(&"thunder_ridge", false)
	t.eq(LocalHunter.intel(other, _hunter(other, false).uid), "", "别处来的猎手不多写")
	t.eq(LocalHunter.intel(other, -1), "", "不是猎手")
	other.dispose()


static func run_replay(t: TestCase) -> void:
	t.begin("HUNTER-02 · 存成文字再读回来，本事和算好的数都在；没有本事的不多存一个字")
	var c := _c()
	var board := Bosses._board(t, c, [["knife", Vector2i(0, 0)], ["club", Vector2i(3, 0)]])
	var me := Bosses._compile(board, 600.0)
	for id: StringName in [&"rope_cutter", &"spring_tender", &"body_hauler", &"sled_hound"]:
		var foe := EnemyKit.spec_of(Trio._build(c, id, 1, 3)["content"], c.enemies, c.pool, c.items)
		foe.trick_value = 12
		foe.trick_uids = FoePrepare.bottom_uids(board, me)
		var rules: Array[AbilityRule] = []
		var d := BattleInputCodec.encode(foe, rules, {})
		var twin := BattleInputCodec.decode(JSON.parse_string(JSON.stringify(d)) as Dictionary, rules)
		t.eq([twin.trick, twin.trick_value, twin.trick_uids], [foe.trick, foe.trick_value, foe.trick_uids], "%s 读回" % id)
	t.check(not BattleInputCodec.encode(me, [] as Array[AbilityRule], {}).has("trick"), "没有本事的不写")


static func run_layout_matters(t: TestCase) -> void:
	t.begin("HUNTER-02 · 同一套东西，照着规则改一改胜率差得远")
	var c := _c()
	Formal.hold_later(c.items)     # 固定种子：猎手身上的随机搬货用旧的随机池
	var wins := func(board: GridInventory, hp: float, id: StringName, value: int) -> int:
		var me := Trio._player(c, [], hp) if board == null else Bosses._compile(board, hp)
		var n := 0
		for i in FIGHTS:
			var foe := EnemyKit.spec_of(Trio._build(c, id, 1, i)["content"], c.enemies, c.pool, c.items)
			foe.trick_value = value
			if board != null:
				foe.trick_uids = FoePrepare.bottom_uids(board, me)
			if BattleSim.run(me, foe, Trio._rng(["fight", i])).winner == 0:
				n += 1
		return n
	var low := Bosses._board(t, c, [["leather_armor", Vector2i(0, 0)], ["shortsword", Vector2i(4, 3)], ["shortsword", Vector2i(5, 3)]])
	var high := Bosses._board(t, c, [["leather_armor", Vector2i(0, 4)], ["shortsword", Vector2i(4, 0)], ["shortsword", Vector2i(5, 0)]])
	var rope: Array = [wins.call(low, 230.0, &"rope_cutter", 0), wins.call(high, 230.0, &"rope_cutter", 0)]
	t.check(rope[1] - rope[0] >= 10, "割绳人：武器在最下一行 %d / 60，皮甲垫底 %d / 60" % rope)
	var haul: Array = [wins.call(high, 125.0, &"body_hauler", 40), wins.call(high, 125.0, &"body_hauler", 0)]
	t.check(haul[1] - haul[0] >= 10, "背尸人：背满材料 %d / 60，不背 %d / 60" % haul)
	var clubs := Bosses._board(t, c, [["club", Vector2i(0, 0)], ["leather_armor", Vector2i(3, 0)]])
	var spring: Array = [wins.call(clubs, 170.0, &"spring_tender", 0), wins.call(low, 170.0, &"spring_tender", 0)]
	t.check(absi(spring[0] - spring[1]) >= 10, "上弦匠：一柄减速的棍棒 %d / 60，两把短剑 %d / 60" % spring)
