## TAMER-02 驯兽师的八张牌（docs/plans/2026-12-23-tamer-cards.md）。真实开局的驯兽师、真实的牌表和编译，自己摆宠物：
## 四只宠物两两挨对 / 错开战报不同；每张牌单拿都有可见效果；【独狼】多放一只立即失效、拿走又恢复；【混群】武器真的吃到配合；
## 【两手都要】只能多拿一件、存读后不能再拿；别的角色选不到八张牌；信神时选不到质变牌
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "tamer_02"
const PETS: Array[StringName] = [&"pet_ember_pup", &"pet_tusk_piglet", &"pet_viper_hatchling", &"pet_vulture_chick",
	&"pet_ram_lamb", &"pet_swift_chick", &"pet_crab_hatchling"]
## 自己不会先出手的（只跟着伙伴动）：两只凑一起谁也不先动
const PASSIVE: Array[StringName] = [&"pet_vulture_chick", &"pet_crab_hatchling"]
const NORMAL: Array[StringName] = [&"card_tamer_litter", &"card_tamer_whistle", &"card_tamer_fed", &"card_tamer_cage"]
const QUAL: Array[StringName] = [&"card_tamer_lead", &"card_tamer_lone", &"card_tamer_mixed", &"card_tamer_both"]


## 驯兽师真实开局（出生点选好）；[f, rs]，开不了 = []
static func _start(t: TestCase, seed_value: int = 9) -> Array:
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	var f := Support.flow(content, PREFIX)
	var tamer := load("res://data/characters/tamer.tres") as CharacterDef
	var rs := f.begin(content.chapter, null, seed_value, [] as Array[int], tamer, [])
	if rs == null:
		t.check(false, "驯兽师开局")
		return []
	if rs.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(rs.map.entry_ids[0])
	return [f, rs]


## 换一块不要求包的空棋盘，按 [param spots]（[def_id, Vector2i, rotation]）摆；返回摆上的件（摆不下 = null）
static func _lay(rs: RunState, spots: Array) -> Array:
	rs.board = GridInventory.new(Vector2i(8, 6), 1, false)
	var out: Array = []
	for s in spots:
		var inst := ItemInstance.create(rs.items.get_def(s[0]), int(s[2]) if s.size() > 2 else 0)
		out.append(inst if rs.board.place(inst, s[1], int(s[2]) if s.size() > 2 else 0) else null)
	return out


static func _cards(rs: RunState, cards: Dictionary) -> void:
	var lv := LevelModule.of(rs)
	lv.taken.clear()
	for k in cards:
		lv.taken[String(k)] = int(cards[k])


static func _fight(rs: RunState, seconds: float = 20.0) -> BattleResult:
	var me := rs.compile_player()
	var foe_in := CompileInput.new()
	foe_in.baseline = CombatantBaseline.with_hp(100000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return BattleSim.run(me, BattleCompiler.compile(null, foe_in), rng, seconds)


static func _dealt(res: BattleResult, uid: int) -> float:
	var sum := 0.0
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == uid:
			sum += float(e.payload.get("amount", 0.0))
	return sum


static func _first_fire(res: BattleResult, uid: int) -> int:
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
			return e.time
	return -1


static func _fires(res: BattleResult, uid: int) -> int:
	var n := 0
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid:
			n += 1
	return n


## 战报指纹：每件的出手次数、打出的伤害，加上角色得到的护甲
static func _sig(res: BattleResult) -> String:
	var rows := {}
	for ev in res.log:
		var e := ev as BattleEvent
		if e.side == 0 and e.name == BattleEvent.ITEM_FIRED:
			rows["f%d" % e.get_int(&"uid")] = int(rows.get("f%d" % e.get_int(&"uid"), 0)) + 1
		elif e.side == 1 and e.name == BattleEvent.DAMAGE:
			rows["d%d" % e.get_int(&"uid")] = float(rows.get("d%d" % e.get_int(&"uid"), 0.0)) + float(e.payload.get("amount", 0.0))
		if e.side == 0 and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == "armor":
			rows["armor"] = int(rows.get("armor", 0)) + e.get_int(&"amount")
	return JSON.stringify(rows, "", true)


## 在 8×6 上找一个摆法：[param a] 在 (0,0)，[param b] 站到 a 的伙伴格上（或 a 站到 b 的伙伴格上）；找不到 = []
static func _paired(rs: RunState, a: StringName, b: StringName) -> Array:
	for rot_a in 4:
		for y in 6:
			for x in 8:
				for rot_b in 4:
					var got := _lay(rs, [[a, Vector2i(1, 1), rot_a], [b, Vector2i(x, y), rot_b]])
					if got.has(null):
						continue
					var ua: int = (got[0] as ItemInstance).uid
					var ub: int = (got[1] as ItemInstance).uid
					if TamerCards.partners(rs.board, ua, [&"pet"] as Array[StringName]).has(ub) or TamerCards.partners(rs.board, ub, [&"pet"] as Array[StringName]).has(ua):
						return [[a, Vector2i(1, 1), rot_a], [b, Vector2i(x, y), rot_b]]
	return []


## 找一对互相占住伙伴格的同种宠物摆法
static func _mutual(rs: RunState, a: StringName, b: StringName) -> Array:
	for rot_a in 4:
		for y in 6:
			for x in 8:
				for rot_b in 4:
					var got := _lay(rs, [[a, Vector2i(2, 2), rot_a], [b, Vector2i(x, y), rot_b]])
					if got.has(null):
						continue
					var ids: Array[int] = [(got[0] as ItemInstance).uid, (got[1] as ItemInstance).uid]
					if TamerCards.mutual(rs.board, ids).size() == 2:
						return [[a, Vector2i(2, 2), rot_a], [b, Vector2i(x, y), rot_b]]
	return []


static func run_pairs(t: TestCase) -> void:
	t.begin("TAMER-02 · 宠物两两组合：挨对伙伴格和错开，战报不同（七只）")
	var got := _start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	_cards(rs, {})
	for i in PETS.size():
		for j in range(i, PETS.size()):
			if PASSIVE.has(PETS[i]) and PASSIVE.has(PETS[j]):
				continue
			var plan := _paired(rs, PETS[i], PETS[j])
			if plan.is_empty():
				t.check(false, "%s + %s 找得到挨对的摆法" % [PETS[i], PETS[j]])
				continue
			_lay(rs, plan)
			var near := _sig(_fight(rs))
			_lay(rs, [[PETS[i], Vector2i(0, 0), 0], [PETS[j], Vector2i(5, 3), 0]])
			var apart := _sig(_fight(rs))
			t.check(near != apart, "%s + %s：挨对和错开战报不同" % [PETS[i], PETS[j]])
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_eligible(t: TestCase) -> void:
	t.begin("TAMER-02 · 八张牌：只给驯兽师；普通四张不限信仰，质变四张信神时选不到；轻笼一次、训哨三次封顶")
	var got := _start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var lv := LevelModule.of(rs)
	var r := lv.rules()
	for c in NORMAL + QUAL:
		t.check(not r.card(c).is_empty() and ResourceLoader.exists("res://data/run_buffs/%s.tres" % c), "%s 在牌表与 buff 里" % c)
	t.eq(QUAL.map(func(c: StringName) -> bool: return r.is_qual(c)), [true, true, true, true], "四张是质变")
	t.eq(NORMAL.map(func(c: StringName) -> bool: return r.is_qual(c)), [false, false, false, false], "四张是普通")
	_cards(rs, {})
	t.eq((NORMAL + QUAL).filter(func(c: StringName) -> bool: return lv.eligible(c)).size(), 8, "无信者驯兽师：八张都能出")
	rs.character_id = &"brutus"
	t.eq((NORMAL + QUAL).filter(func(c: StringName) -> bool: return lv.eligible(c)).size(), 0, "别的角色（布鲁图斯）：一张都选不到")
	rs.character_id = &"tamer"
	rs.choose_starting_faith(&"earth")
	if rs.active_faith_id() != &"":
		t.eq(QUAL.filter(func(c: StringName) -> bool: return lv.eligible(c)).size(), 0, "信神：质变牌选不到")
		t.eq(NORMAL.filter(func(c: StringName) -> bool: return lv.eligible(c)).size(), 4, "信神：普通四张照常")
		_cards(rs, {&"card_tamer_lone": 1})
		t.eq(TamerCards.rank(rs, "lone"), 0, "信神后手里的质变牌也不生效")
	else:
		t.check(false, "选上大地之神")
	rs.choose_starting_faith(&"")
	_cards(rs, {&"card_tamer_cage": 1, &"card_tamer_whistle": 3, &"card_tamer_litter": 4})
	t.eq([lv.eligible(&"card_tamer_cage"), lv.eligible(&"card_tamer_whistle"), lv.eligible(&"card_tamer_litter")], [false, false, true], "轻笼一次、训哨三次封顶、同窝不限")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_litter_fed(t: TestCase) -> void:
	t.begin("TAMER-02 · 同窝：互相占住的两只各 +10%/次，只一边占住不吃；喂熟：本趟每带走一只 +4%/次，选牌前带走的也算")
	var got := _start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var plan := _mutual(rs, &"pet_ember_pup", &"pet_ember_pup")
	t.check(not plan.is_empty(), "两只焰狼崽能互相占住伙伴格")
	if plan.is_empty():
		return
	var pets := _lay(rs, plan)
	_cards(rs, {})
	var base := _fight(rs)
	_cards(rs, {&"card_tamer_litter": 2})
	var spec := rs.compile_player()
	var a: int = (pets[0] as ItemInstance).uid
	t.eq(spec.item_of(a).stats.ensure(BattleStats.DAMAGE).percent, StatMath.from_float(0.2), "两次：直接伤害 +20%")
	var with := _fight(rs)
	t.check(_dealt(with, a) > _dealt(base, a), "战报：同一只打出更多（%.0f → %.0f）" % [_dealt(base, a), _dealt(with, a)])
	t.check(LevelModule.of(rs).card_text(&"card_tamer_litter").contains("2"), "选牌页写现在互相占住几只：%s" % LevelModule.of(rs).card_text(&"card_tamer_litter"))
	var one := _paired(rs, &"pet_tusk_piglet", &"pet_vulture_chick")
	var lay := _lay(rs, one)
	var ids: Array[int] = [(lay[0] as ItemInstance).uid, (lay[1] as ItemInstance).uid]
	t.check(TamerCards.mutual(rs.board, ids).is_empty(), "野猪崽 + 雏鹫：只一边占住，不算同窝")
	# 喂熟
	_lay(rs, [[&"pet_ember_pup", Vector2i(0, 0), 0]])
	var pup: int = rs.board.items()[0].uid
	_cards(rs, {&"card_tamer_fed": 1})
	t.eq(rs.compile_player().item_of(pup).stats.ensure(BattleStats.DAMAGE).percent, 0, "没带走过：不加")
	rs.item_sources["901"] = {"source": "tame", "def": "pet_tusk_piglet"}
	rs.item_sources["902"] = {"source": "tame", "def": "pet_viper_hatchling"}
	t.eq(rs.compile_player().item_of(pup).stats.ensure(BattleStats.DAMAGE).percent, StatMath.from_float(0.08), "带走过两只（选牌前）：+8%")
	_cards(rs, {&"card_tamer_fed": 2})
	t.eq(rs.compile_player().item_of(pup).stats.ensure(BattleStats.DAMAGE).percent, StatMath.from_float(0.16), "两次：+16%")
	t.check(LevelModule.of(rs).card_text(&"card_tamer_fed").contains("2") and LevelModule.of(rs).card_text(&"card_tamer_fed").contains("16"), "选牌页写本趟已带走几只：%s" % LevelModule.of(rs).card_text(&"card_tamer_fed"))
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_whistle_cage(t: TestCase) -> void:
	t.begin("TAMER-02 · 训哨：首次出手提前 0.48 秒/次，三次封顶，最早开战；轻笼：兽栏外的宠物计重减半，兽栏里仍不计重")
	var got := _start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var board0 := rs.board
	_lay(rs, [[&"pet_tusk_piglet", Vector2i(0, 0), 0]])
	var boar: int = rs.board.items()[0].uid
	_cards(rs, {})
	var t0 := _first_fire(_fight(rs), boar)
	t.eq(t0, StatMath.from_float(3.0), "野猪崽本来 3 秒第一次出手")
	for n in [1, 3]:
		_cards(rs, {&"card_tamer_whistle": n})
		t.eq(_first_fire(_fight(rs), boar), t0 - StatMath.from_float(0.48 * n), "训哨 %d 次：提前 %.2f 秒" % [n, 0.48 * n])
	_lay(rs, [[&"pet_ember_pup", Vector2i(0, 0), 0]])
	var pup: int = rs.board.items()[0].uid
	_cards(rs, {&"card_tamer_whistle": 3})
	var f0 := _first_fire(_fight(rs), pup)
	t.check(f0 >= 0 and f0 <= StatMath.from_float(0.41), "焰狼崽 1.6 秒 − 1.2 秒：%.2f 秒出手（最早开战）" % StatMath.to_float(f0))
	# 轻笼
	rs.board = board0
	var kennel: ItemInstance = null
	for it in rs.board.items():
		if (it as ItemInstance).def.id == &"bag_kennel":
			kennel = it
	_cards(rs, {})
	var w0 := rs.carry_weight()
	var piglet := TestSupport.put(rs.board, rs.items.get_def(&"pet_tusk_piglet"))
	t.not_null(piglet, "放一只野猪崽")
	if piglet == null:
		return
	var inside: bool = kennel != null and rs.board.bag_of(piglet.uid) == kennel.uid
	var w1 := rs.carry_weight()
	_cards(rs, {&"card_tamer_cage": 1})
	var w2 := rs.carry_weight()
	if inside:
		t.eq([w1, w2], [w0, w0], "野猪崽在兽栏里：本来就不计重")
	else:
		var full := ItemWeight.of(piglet.def)
		t.eq([w1 - w0, w2 - w0], [full, roundi(full * 0.5)], "兽栏外：%d → 减半 %d" % [full, roundi(full * 0.5)])
	t.check(LevelModule.of(rs).card_text(&"card_tamer_cage").contains("兽栏外"), "选牌页写兽栏外几只")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_lead_lone(t: TestCase) -> void:
	t.begin("TAMER-02 · 头狼：最高（同高靠左）的一只自主出手推进其余宠物 10% 冷却；独狼：只一只时 ×3 并当作伙伴格占住，多放一只立即失效、拿走又恢复")
	var got := _start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var lay := _lay(rs, [[&"pet_ember_pup", Vector2i(3, 0), 0], [&"pet_tusk_piglet", Vector2i(0, 3), 0]])
	var pup: int = (lay[0] as ItemInstance).uid
	var boar: int = (lay[1] as ItemInstance).uid
	t.eq(TamerCards.lead_of(rs.board, [pup, boar] as Array[int]), pup, "头狼：最高的焰狼崽")
	_cards(rs, {})
	var plain := _fight(rs)
	_cards(rs, {&"card_tamer_lead": 1})
	var led := _fight(rs)
	var pushes := led.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == &"tamer_lead")
	t.check(not pushes.is_empty() and pushes.all(func(e: BattleEvent) -> bool: return e.get_int(&"uid") == boar), "战报：头狼出手推进野猪崽（%d 次）" % pushes.size())
	t.check(_fires(led, boar) > _fires(plain, boar), "野猪崽出手更多（%d → %d）" % [_fires(plain, boar), _fires(led, boar)])
	t.eq(_fires(led, pup), _fires(plain, pup), "头狼自己不变")
	var gap := int(pushes[0].get_int(&"previous_ready")) - int(pushes[0].get_int(&"ready_at")) if not pushes.is_empty() else -1
	t.eq(gap, StatMath.from_float(0.3), "推进野猪崽 3 秒的 10% = 0.3 秒")
	# 同高靠左
	_lay(rs, [[&"pet_vulture_chick", Vector2i(5, 1), 0], [&"pet_ember_pup", Vector2i(1, 1), 0]])
	t.eq(rs.board.get_item(TamerCards.lead_of(rs.board, TamerCards.pets(rs))).def.id, &"pet_ember_pup", "同高：靠左的一只")
	# 独狼
	_lay(rs, [[&"pet_ember_pup", Vector2i(0, 0), 0]])
	pup = rs.board.items()[0].uid
	_cards(rs, {})
	var solo := rs.compile_player().item_of(pup).stats
	_cards(rs, {&"card_tamer_lone": 1, &"card_tamer_lead": 1})
	var lone := rs.compile_player().item_of(pup).stats
	t.eq(lone.ensure(BattleStats.DAMAGE).percent - solo.ensure(BattleStats.DAMAGE).percent, StatMath.from_float(2.0), "独狼：直接伤害 ×3")
	t.check(lone.total_of(BattleStats.HASTE) > solo.total_of(BattleStats.HASTE), "当作伙伴格占住：焰狼崽给自己的【加速】生效")
	t.check(_dealt(_fight(rs), pup) > 2.5 * _dealt(_fight_with(rs, {}), pup), "战报：打出的伤害约三倍以上")
	t.check(LevelModule.of(rs).card_text(&"card_tamer_lone").contains("生效"), "选牌页：现在生效")
	var other := TestSupport.put(rs.board, rs.items.get_def(&"pet_vulture_chick"))
	t.not_null(other, "再放一只雏鹫")
	t.eq(rs.compile_player().item_of(pup).stats.ensure(BattleStats.DAMAGE).percent, solo.ensure(BattleStats.DAMAGE).percent, "两只：独狼立即失效")
	t.check(TamerBattle.of(rs.compile_player()).lead != 0, "两只：头狼生效（两张都拿按只数）")
	rs.board.remove(other.uid)
	t.eq(rs.compile_player().item_of(pup).stats.ensure(BattleStats.DAMAGE).percent - solo.ensure(BattleStats.DAMAGE).percent, StatMath.from_float(2.0), "拿走：独狼恢复")
	# 独狼的雏鹫：听伙伴出手的那条没有对象，跳过
	_lay(rs, [[&"pet_vulture_chick", Vector2i(0, 0), 0]])
	var chick: int = rs.board.items()[0].uid
	t.eq(rs.compile_player().item_of(chick).rules.size(), 0, "独狼雏鹫：跟着伙伴啄的那条没有对象，不挂")
	rs.dispose()
	Support.cleanup(PREFIX)


static func _fight_with(rs: RunState, cards: Dictionary) -> BattleResult:
	var keep: Dictionary = LevelModule.of(rs).taken.duplicate()
	_cards(rs, cards)
	var res := _fight(rs)
	LevelModule.of(rs).taken = keep
	return res


static func run_mixed(t: TestCase) -> void:
	t.begin("TAMER-02 · 混群：伙伴格也认武器 —— 野猪崽撞一下让武器下一击 +4；焰狼崽伙伴格上是武器也给自己【加速】；没这张牌武器不吃")
	var got := _start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var lay := _lay(rs, [[&"pet_tusk_piglet", Vector2i(0, 0), 0], [&"shortsword", Vector2i(2, 0), 0]])
	if lay.has(null):
		t.check(false, "野猪崽右边摆短剑")
		return
	var sword: int = (lay[1] as ItemInstance).uid
	t.check(TamerCards.partners(rs.board, (lay[0] as ItemInstance).uid, [&"weapon"] as Array[StringName]).has(sword), "短剑在野猪崽的伙伴格上")
	var plain := _fight_with(rs, {})
	var mixed := _fight_with(rs, {&"card_tamer_mixed": 1})
	t.check(_dealt(mixed, sword) > _dealt(plain, sword), "混群：短剑吃到野猪崽的配合，打出更多（%.0f → %.0f）" % [_dealt(plain, sword), _dealt(mixed, sword)])
	_cards(rs, {&"card_tamer_mixed": 1})
	t.check(LevelModule.of(rs).card_text(&"card_tamer_mixed").contains("1"), "选牌页写伙伴格上几件武器：%s" % LevelModule.of(rs).card_text(&"card_tamer_mixed"))
	lay = _lay(rs, [[&"pet_ember_pup", Vector2i(0, 0), 0], [&"shortsword", Vector2i(2, 0), 0]])
	var pup: int = (lay[0] as ItemInstance).uid
	_cards(rs, {})
	var h0 := rs.compile_player().item_of(pup).stats.total_of(BattleStats.HASTE)
	_cards(rs, {&"card_tamer_mixed": 1})
	t.check(rs.compile_player().item_of(pup).stats.total_of(BattleStats.HASTE) > h0, "焰狼崽：伙伴格上的短剑当作伙伴，自己【加速】")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_both(t: TestCase) -> void:
	t.begin("TAMER-02 · 两手都要：带走幼崽后还能从这场的战利品里拿一件，拿了其余清掉；全拿也只拿一件；存读后不能再拿；没这张牌照旧全放弃")
	var got := _start(t)
	if got.is_empty():
		return
	var f: GameFlow = got[0]
	var rs: RunState = got[1]
	var gifts: Array = []
	LevelModule.of(rs).gifted.connect(func(inst: ItemInstance, _ground: bool) -> void: gifts.append(inst.def.id))
	var corpse := func() -> Array:
		rs.pending_loot = null
		rs.events.last_battle = {"type": "battle", "node": rs.travel.current_id, "content": {"enemy": "pit_viper"}}
		var c := GridInventory.new(Vector2i(4, 4), 0, false)
		c.try_add(ItemInstance.create(rs.items.get_def(&"viper_gall")))
		c.try_add(ItemInstance.create(rs.items.get_def(&"viper_cut")))
		rs.events.loot_ready.emit(rs.map.get_node(rs.travel.current_id), c)
		return c.items().map(func(i: ItemInstance) -> int: return i.uid)
	_cards(rs, {})
	var uids: Array = corpse.call()
	t.not_null(TamerTame.tame(rs), "没这张牌：带走幼崽")
	t.check(uids.all(func(u: int) -> bool: return rs.pending_loot == null or not rs.pending_loot.has_item(u)), "没这张牌：战利品全部放弃")
	_cards(rs, {&"card_tamer_both": 1})
	uids = corpse.call()
	gifts.clear()
	t.not_null(TamerTame.tame(rs), "有这张牌：带走幼崽")
	t.eq(TamerTame.both_left(rs), uids, "战利品还在，可以拿一件")
	t.check(LevelModule.of(rs).card_text(&"card_tamer_both") != "", "牌面写着")
	t.check(rs.take_loot(int(uids[0])), "拿走第一件")
	t.check(rs.storage.has_item(int(uids[0])), "拿走的那件在地上")
	t.check(rs.pending_loot == null or not rs.pending_loot.has_item(int(uids[1])), "其余清掉")
	t.check(not TamerTame.both_open(rs), "这一场用完了")
	t.check(gifts.has(&"viper_gall") or gifts.has(&"viper_cut"), "拿的那件先弹获得提示（%s）" % [gifts])
	# 全拿也只拿一件
	uids = corpse.call()
	TamerTame.tame(rs)
	t.eq(rs.take_all_loot(), 1, "全拿：只拿一件")
	t.eq(uids.filter(func(u: int) -> bool: return rs.storage.has_item(u) or rs.board.has_item(u)).size(), 1, "只到手一件")
	# 存读：驯了、还没拿 → 读回来只能拿一件；拿过一件 → 读回来不能再拿
	uids = corpse.call()
	TamerTame.tame(rs)
	t.check(f.save_and_quit(), "驯了以后存档退出")
	var content := TestSupport.load_content("free_mode", ["characters", "events", "loadouts"])
	f = Support.flow(content, PREFIX, 10000.0, null, true)
	t.check(f.continue_run(), "续玩")
	rs = f.run
	if rs == null:
		return
	t.eq(TamerTame.both_left(rs), uids, "读档后：还能拿一件")
	if rs.pending_loot != null:
		InventoryService.transfer_auto(rs.pending_loot, int(uids[1]), rs.storage)
	t.check(rs.board.has_item(int(uids[1])) or rs.storage.has_item(int(uids[1])), "拖到地上一件")
	t.check(rs.pending_loot == null or not rs.pending_loot.has_item(int(uids[0])), "其余清掉")
	t.check(f.save_and_quit() and f.continue_run(), "再存读")
	rs = f.run
	t.check(not TamerTame.both_open(rs) and (rs.pending_loot == null or not rs.pending_loot.has_item(int(uids[0]))), "读回来不能再拿")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_cubs(t: TestCase) -> void:
	t.begin("TAMER-02 · 三只新幼崽：占格、不花耐力、说明留空；岩羊 / 飓燕群 / 石壳蟹 5% 掉落，驯兽师打赢能带走")
	var got := _start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	for row in [[&"pet_ram_lamb", 2, &"crag_ram"], [&"pet_swift_chick", 1, &"squall_swift"], [&"pet_crab_hatchling", 4, &"shell_crab"]]:
		var d := rs.items.get_def(row[0])
		t.check(d != null and d.has_tag(&"pet") and d.description == "" and d.shape.cells.size() == int(row[1]), "%s：宠物、占 %d 格、说明留空" % [row[0], row[1]])
		t.eq(rs.enemies.enemy(row[2]).loot_chance.get(String(row[0]), 0.0), 0.05, "%s 5%% 掉落" % row[2])
		t.eq(TamerTame.pup_of(rs.enemies, rs.items, row[2]), row[0], "%s → %s" % [row[2], row[0]])
		t.eq(d.combat.rules.filter(func(r: AbilityRule) -> bool: return not r.costs.is_empty()).size(), 0, "自己出手不花耐力")
	_cards(rs, {})
	# 岩羊羔：每撞一下自己加速 ×1，最多 5 层
	var lay := _lay(rs, [[&"pet_ram_lamb", Vector2i(0, 0), 0], [&"pet_ember_pup", Vector2i(2, 0), 0]])
	var res := _fight(rs, 60.0)
	var lamb: int = (lay[0] as ItemInstance).uid
	t.eq(_haste_gained(res), 5, "挨着伙伴：加速攒到 5 层为止（撞了 %d 下）" % _fires(res, lamb))
	_lay(rs, [[&"pet_ram_lamb", Vector2i(0, 0), 0], [&"pet_ember_pup", Vector2i(3, 0), 0]])
	t.eq(_haste_gained(_fight(rs, 60.0)), 0, "错开：没有加速")
	# 雏燕：伙伴出手更勤
	lay = _lay(rs, [[&"pet_swift_chick", Vector2i(0, 0), 0], [&"pet_tusk_piglet", Vector2i(1, 0), 0]])
	var near := _fires(_fight(rs, 60.0), (lay[1] as ItemInstance).uid)
	lay = _lay(rs, [[&"pet_swift_chick", Vector2i(0, 0), 0], [&"pet_tusk_piglet", Vector2i(2, 0), 0]])
	var apart := _fires(_fight(rs, 60.0), (lay[1] as ItemInstance).uid)
	t.check(near > apart, "雏燕挨着野猪崽：60 秒撞 %d 下，错开 %d 下" % [near, apart])
	# 幼蟹：格挡 3 与盾取最高；伙伴每自主出手一次 +2 护甲
	lay = _lay(rs, [[&"pet_crab_hatchling", Vector2i(0, 0), 0], [&"pet_tusk_piglet", Vector2i(2, 0), 0]])
	res = _fight(rs)
	t.eq(_armor_gained(res), 2 * _fires(res, (lay[1] as ItemInstance).uid), "野猪崽每撞一下，角色 +2 护甲")
	t.eq(_dealt(res, (lay[0] as ItemInstance).uid), 0.0, "幼蟹自己不攻击")
	t.eq(StatMath.to_int(CombatantRuntime.from_spec(rs.compile_player(), 0).stat(BattleStats.BLOCK)), 3, "开战 3 点格挡")
	_lay(rs, [[&"pet_crab_hatchling", Vector2i(0, 0), 0], [&"pet_tusk_piglet", Vector2i(3, 0), 0]])
	t.eq(_armor_gained(_fight(rs)), 0, "错开：没有护甲")
	_lay(rs, [[&"pet_crab_hatchling", Vector2i(0, 0), 0], [&"slit_shield", Vector2i(4, 0), 0]])
	t.eq(StatMath.to_int(CombatantRuntime.from_spec(rs.compile_player(), 0).stat(BattleStats.BLOCK)), 4, "和狭缝盾（4）一起：取最高的 4，不相加")
	# 独狼：写给自己的照常，听伙伴、写给伙伴的跳过
	_lay(rs, [[&"pet_ram_lamb", Vector2i(0, 0), 0]])
	_cards(rs, {&"card_tamer_lone": 1})
	t.eq(_haste_gained(_fight(rs, 60.0)), 5, "独狼岩羊羔：当作有伙伴，照样攒 5 层")
	_lay(rs, [[&"pet_crab_hatchling", Vector2i(0, 0), 0]])
	t.eq(_armor_gained(_fight(rs)), 0, "独狼幼蟹：没有伙伴出手，不给护甲")
	rs.dispose()
	Support.cleanup(PREFIX)


static func _haste_gained(res: BattleResult) -> int:
	var n := 0
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.AXIS_SHIFTED and e.side == 0 and String(e.payload.get("axis", "")) == "attack_speed" and not bool(e.payload.get("system", false)):
			n += e.get_int(&"delta")
	return n


static func _armor_gained(res: BattleResult) -> int:
	var n := 0
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and String(e.payload.get("key", "")) == "armor":
			n += StatMath.to_int(e.get_int(&"amount"))
	return n
