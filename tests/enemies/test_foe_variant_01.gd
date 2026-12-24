## FOE-VARIANT-01：守门人的两手、错齿大钟 —— 谁会抽中、开战怎么推迟、预告和战报、没抽中的不变
extends RefCounted

const U := StatMath.ONE
const HANDS := FoeVariant.HANDS
const TEETH := FoeVariant.TEETH


static func _runs(chapter: String, seeds: Array) -> Array[RunState]:
	var c := TestSupport.load_content(chapter)
	var easy: DifficultyDef = load(ContentPaths.asset_file("difficulties", "normal"))
	var out: Array[RunState] = []
	for s: int in seeds:
		out.append(RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], easy, {}, &"", {}, 0, [], {}))
	return out


static func _core(r: RunState) -> MapNode:
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.type == &"core" and EnemyKit.has_enemy(n.content):
			return n
	return null


## 这一章里头 [param count] 个抽中了的种子
static func _picked(chapter: String, count: int) -> Array[RunState]:
	var out: Array[RunState] = []
	for r in _runs(chapter, range(1, 25)):
		if out.size() < count and _core(r).content.has(FoeVariant.KEY):
			out.append(r)
	return out


static func _foe(r: RunState, content: Dictionary) -> CombatantSpec:
	return EnemyKit.spec_of(content, r.enemies, r.pool, r.items, true)


## 打一场，对面是个只站着挨打的
static func _spar(foe: CombatantSpec, sec: float) -> BattleResult:
	var inp := CompileInput.of(CombatantBaseline.with_hp(1000000))
	var dummy := BattleCompiler.compile(GridInventory.new(Vector2i(1, 1), 0, false), inp)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleSim.run(dummy, foe, rng, sec)


static func _times(res: BattleResult, uid: int) -> Array[int]:
	var out: Array[int] = []
	for e: BattleEvent in res.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 1 and e.get_int(&"uid") == uid:
			out.append(e.time)
	return out


static func _first_hit(res: BattleResult, uid: int) -> int:
	for e: BattleEvent in res.log:
		if e.name == BattleEvent.DAMAGE and e.get_int(&"source_side") == 1 and e.get_int(&"uid") == uid:
			return e.time
	return -1


static func _text(res: BattleResult, foe: CombatantSpec, items: ItemDatabase) -> String:
	var out: Array[String] = []
	var names := {}
	for it: CompiledItem in foe.items:
		names[it.source_uid] = Names.of(items.get_def(it.def_id))
	for line in BattleNarrator.lines(res, ["玩家", "首领"], [{}, names]):
		out.append(BattleNarrator.plain(line))
	return "\n".join(out)


static func _plain(content: Dictionary) -> Dictionary:
	var out := content.duplicate(true)
	out.erase(FoeVariant.KEY)
	return out


static func run_roll(t: TestCase) -> void:
	t.begin("FOE-VARIANT-01 · 抽取：各认各的首领，同一场最多一种，同一种子抽到的一样")
	for row in [["free_mode", FoeVariant.GUARDIAN, HANDS], ["clockwork_hourglass", FoeVariant.CLOCK, TEETH]]:
		var with_ := 0
		var without := 0
		for r in _runs(row[0], range(1, 17)):
			var n := _core(r)
			var got := StringName(String(n.content.get(FoeVariant.KEY, "")))
			var spec := _foe(r, n.content)
			var kinds := int(GuardianReserve.has_plan(n.content)) + int(not spec.clock_vent_valves.is_empty()) + int(spec.trick != &"")
			t.check(kinds <= 1, "种子 %d 最多一种（%d）" % [r.run_seed, kinds])
			if StringName(String(n.content.enemy)) != row[1]:
				t.eq(got, &"", "别的首领不带")
				continue
			if got == &"":
				without += 1
				t.check(spec.trick == &"" and spec.trick_uids.is_empty(), "没抽中就没有")
				continue
			with_ += 1
			t.eq(got, row[2], "抽中的是自己那种")
			t.eq(spec.trick_uids.size(), 2, "两件武器认得出")
			t.check(r.guardian_rack_node < 0 and r.clock_vent_node < 0, "没有卸扣点和排汽点")
			var again: RunState = _runs(row[0], [r.run_seed])[0]
			t.eq(_core(again).content, n.content, "同一种子一样")
		t.check(with_ > 0 and without > 0, "两种都遇得到（%d / %d）" % [with_, without])


static func run_hands(t: TestCase) -> void:
	t.begin("FOE-VARIANT-01 · 两手：副手第一下、主手第二下各晚 2 秒，副手是最重的那把")
	for r in _picked("free_mode", 2):
		var content := _core(r).content
		var foe := _foe(r, content)
		var main := foe.trick_uids[0]
		var off := foe.trick_uids[1]
		t.eq(foe.item_of(main).def_id, FoeVariant.GUARDIAN_SWORD, "主手是秘银剑")
		for it: CompiledItem in foe.items:
			if it.tags.has(&"weapon") and it.source_uid != main:
				t.check(ItemWeight.of(r.items.get_def(it.def_id)) <= ItemWeight.of(r.items.get_def(foe.item_of(off).def_id)), "没有比副手更重的")
		# 耐力管够：只看冷却
		var was := _foe(r, _plain(content))
		for s: CombatantSpec in [foe, was]:
			s.baseline.set_base(BattleStats.MAX_STAMINA, 100000 * U)
		var now := _spar(foe, 30.0)
		var old := _spar(was, 30.0)
		var a := _times(now, main)
		var b := _times(old, main)
		t.eq(_times(now, off)[0] - _times(old, off)[0], 2 * U, "副手第一下晚 2 秒")
		t.eq(a[0], b[0], "主手第一下不变")
		t.eq(a[1] - b[1], 2 * U, "主手第二下晚 2 秒")
		t.eq(a[3] - a[2], b[3] - b[2], "之后照原来的节奏")
		var said := _text(now, foe, r.items)
		var line := "第二把武器（%s）在 %s 秒才第一次出手" % [Names.of(r.items.get_def(foe.item_of(off).def_id)), FoeVariant.sec(_times(now, off)[0])]
		t.check(said.count(line) == 1, "战报那一句：%s" % line)
		t.check(not _text(old, was, r.items).contains("才第一次出手"), "没抽中没有")


static func run_teeth(t: TestCase) -> void:
	t.begin("FOE-VARIANT-01 · 错齿：两片钟摆相隔半个间隔，次数不变")
	for r in _picked("clockwork_hourglass", 2):
		var content := _core(r).content
		var foe := _foe(r, content)
		var was := _foe(r, _plain(content))
		for s: CombatantSpec in [foe, was]:
			s.baseline.set_base(BattleStats.MAX_STAMINA, 100000 * U)
		var late := foe.trick_uids[1]
		var old := _spar(was, 30.0)
		var b := _times(old, late)
		@warning_ignore("integer_division")
		var half := b[0] / 2
		var now := _spar(foe, 30.0)
		var a := _times(now, late)
		t.eq(a[0] - b[0], half, "首击晚半个间隔")
		t.eq(_times(now, foe.trick_uids[0]), _times(old, foe.trick_uids[0]), "先落的那片一下不变")
		t.check(absi((a[1] - a[0]) - (b[1] - b[0])) <= 1, "之后照自己的节奏")
		t.check(a.size() <= b.size() and b.size() - a.size() <= 1, "不加次数（%d / %d）" % [a.size(), b.size()])
		var shifted := a.filter(func(at: int) -> bool: return at <= 20 * U + half).size()
		t.eq(shifted, b.filter(func(at: int) -> bool: return at <= 20 * U).size(), "同样长的一段里次数一样")
		var gap := absi(_first_hit(now, late) - _first_hit(now, foe.trick_uids[0]))
		t.check(_text(now, foe, r.items).count("两片钟摆相隔 %s 秒命中" % FoeVariant.sec(gap)) == 1, "战报那一句（%s 秒）" % FoeVariant.sec(gap))


static func run_same(t: TestCase) -> void:
	t.begin("FOE-VARIANT-01 · 存读、录像、凑不齐和预告")
	for row in [["free_mode", "左手的剑先出，右手还在找位置"], ["clockwork_hourglass", "两片钟摆不再同时落下"]]:
		var r := _picked(row[0], 1)[0]
		var n := _core(r)
		var foe := _foe(r, n.content)
		var back: Dictionary = JSON.parse_string(JSON.stringify(n.content))
		t.eq(_foe(r, back).trick_uids, foe.trick_uids, "存读后还是那两件")
		t.eq(_text(_spar(_foe(r, back), 20.0), foe, r.items), _text(_spar(foe, 20.0), foe, r.items), "存读后同一场")
		var rules: Array[AbilityRule] = []
		var packed := BattleInputCodec.encode(foe, rules, {})
		var unpacked := BattleInputCodec.decode(packed, rules)
		t.eq([unpacked.trick, unpacked.trick_uids], [foe.trick, foe.trick_uids], "录像里带着")
		t.check(not BattleInputCodec.encode(_foe(r, _plain(n.content)), [] as Array[AbilityRule], {}).has("trick"), "没抽中的录像没有这一项")
		t.check(FoeTrick.intel(foe).begins_with(row[1]), "预告")
		r.travel.current_id = n.id
		r.intel_seen[n.id] = true
		t.check(preload("res://ui/game/core_intel_preview.gd").describe(r, n).count(row[1]) == 1, "地图敌情写一次")
		t.check(preload("res://ui/widgets/stats_strip.gd").elite_intel(foe).contains(row[1]), "战前屏也写")
		# 凑不齐那两件 = 普通敌人
		var short := n.content.duplicate(true)
		var kept := []
		for e: Dictionary in short["items"]:
			var d := r.items.get_def(StringName(String(e["id"])))
			if not d.has_tag(&"weapon") or kept.is_empty() or not kept.any(func(k: Dictionary) -> bool: return r.items.get_def(StringName(String(k["id"]))).has_tag(&"weapon")):
				kept.append(e)
		short["items"] = kept
		var lone := _foe(r, short)
		t.check(lone.trick == &"" and FoeTrick.intel(lone) == "", "只剩一把就不变")


## 两套不同的包各打赢一次
const BAGS := {
	"重甲慢锤": [&"plate_cuirass", &"bonecrusher_maul", &"granite_maul", &"tower_shield", &"strong_salve"],
	"剑锤混搭": [&"mithril_sword", &"mithril_sword", &"bonecrusher_maul", &"plate_cuirass", &"strong_salve"],
}


## 敌人的配装按种子从道具池里抽，池子一加道具就会变：所以不押某一张图，头几张里每套包都要赢得到
static func run_wins(t: TestCase) -> void:
	t.begin("FOE-VARIANT-01 · 两套不同的包各赢一次")
	for chapter: String in ["free_mode", "clockwork_hourglass"]:
		var won := {}
		for r in _picked(chapter, 4):
			for bag: String in BAGS:
				if won.has(bag):
					continue
				var board := GridInventory.new(Vector2i(10, 7))
				for id: StringName in BAGS[bag]:
					t.check(board.try_add(ItemInstance.create(r.items.get_def(id))), "%s 放得下" % id)
				var inp := CompileInput.of((load("res://data/characters/brutus.tres") as CharacterDef).baseline())
				var rng := RandomNumberGenerator.new()
				rng.seed = 7
				var res := BattleSim.run(BattleCompiler.compile(board, inp), _foe(r, _core(r).content), rng)
				print("FOE-VARIANT ", chapter, " 图 ", r.run_seed, " ", bag, " winner=", res.winner, " sec=", StatMath.to_float(res.duration))
				if res.winner == 0:
					won[bag] = true
		for bag: String in BAGS:
			t.check(won.has(bag), "%s 赢 %s" % [bag, chapter])
