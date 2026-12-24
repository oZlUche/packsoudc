## TAMER-03 驯兽师六张普通牌、两只幼崽（docs/plans/2026-12-24-merchant-tamer-cards-2.md 第二节）。真实开局的驯兽师、真实的牌表和编译，
## 自己摆宠物，每张选到上限走一遍；没带宠物时牌面写明没有作用；小学舌鸫在伙伴格成立和不成立时各打一场
extends RefCounted

const Base := preload("res://tests/run/test_tamer_02.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "tamer_02"
const CARDS := {&"card_tamer_guard": 0, &"card_tamer_gnaw": 3, &"card_tamer_trail": 2, &"card_tamer_share": 3, &"card_tamer_romp": 2, &"card_tamer_swap": 3}
## 骑士板甲：同等级的一件史诗甲
const EPIC_ARMOR := 265


static func _armor(rs: RunState) -> int:
	return StatMath.to_int(rs.compile_player().baseline.ensure(BattleStats.MAX_ARMOR).base)


## 每一下直接伤害（护甲、格挡之前）
static func _hits(res: BattleResult, uid: int) -> Array:
	var out: Array = []
	for e: BattleEvent in res.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == uid:
			out.append(e.get_int(&"raw"))
	return out


## 打一场不暴击的，每一下好对数。[param tired] = 开战时耐力是空的（回耐力看得见）
static func _calm(rs: RunState, seconds: float, tired: bool = false) -> BattleResult:
	var me := rs.compile_player()
	me.baseline.set_base(BattleStats.CRIT_CHANCE, 0)
	for it in me.items:
		it.stats.set_base(BattleStats.CRIT_CHANCE, 0)
	if tired:
		me.baseline.set_base(BattleStats.REGEN_STAMINA, 0)
	var foe := CompileInput.new()
	foe.baseline = CombatantBaseline.with_hp(100000.0)
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(BattleCompiler.compile(null, foe), 1), RandomNumberGenerator.new())
	ctx.overtime = OvertimeRules.or_default(null)
	if tired:
		var pool: ResourcePool = ctx.sides[0].resources
		pool.change(BattleStats.RES_STAMINA, -pool.current(BattleStats.RES_STAMINA), &"test")
	return BattleSim.run_context(ctx, seconds)


static func _pct(v: int, percent: int) -> int:
	return StatMath.mul(v, StatMath.from_percent(percent))


static func run_table(t: TestCase) -> void:
	t.begin("TAMER-03 · 六张牌：普通牌、只给驯兽师、到上限就不再出；没带宠物时牌面写明没有作用，开战也一样")
	var got := Base._start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var lv := LevelModule.of(rs)
	Base._cards(rs, {})
	Base._lay(rs, [])
	var bare := _armor(rs)
	for c: StringName in CARDS:
		Base._cards(rs, {})
		t.check(ResourceLoader.exists("res://data/run_buffs/%s.tres" % c) and lv.eligible(c) and not lv.rules().is_qual(c), "%s 能出，是普通牌" % c)
		Base._cards(rs, {c: 3 if int(CARDS[c]) == 0 else int(CARDS[c])})
		t.eq(lv.eligible(c), int(CARDS[c]) == 0, "%s 选到 %d 张以后" % [c, int(lv.taken[String(c)])])
		t.check(lv.card_text(c).contains(UiText.t("tamer.now_no_pet")), "没带宠物：%s" % lv.card_text(c))
		t.check(rs.compile_player().role == null and _armor(rs) == bare, "没带宠物：什么也没加")
	rs.character_id = &"brutus"
	Base._cards(rs, {})
	t.check(CARDS.keys().all(func(c: StringName) -> bool: return not lv.eligible(c)), "别的角色选不到")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_guard_share(t: TestCase) -> void:
	t.begin("TAMER-03 · 护主：每只宠物 6 点护甲，五只宠物选八次不超过一件史诗甲；分食：休息以后只管下一场")
	var got := Base._start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	Base._lay(rs, [[&"pet_ember_pup", Vector2i(0, 0)], [&"pet_echo_chick", Vector2i(3, 0)]])
	Base._cards(rs, {})
	var bare := _armor(rs)
	Base._cards(rs, {&"card_tamer_guard": 2})
	t.eq(_armor(rs) - bare, 24, "两只宠物、两张：+24")
	t.eq(CombatantRuntime.from_spec(rs.compile_player(), 0).resources.current(BattleStats.RES_ARMOR), (bare + 24) * StatMath.ONE, "开战就是满的")
	t.check(LevelModule.of(rs).card_text(&"card_tamer_guard").contains("24"), LevelModule.of(rs).card_text(&"card_tamer_guard"))
	var five: Array = []
	for i in 5:
		five.append([&"pet_echo_chick", Vector2i(i, 0)])
	Base._lay(rs, five)
	Base._cards(rs, {&"card_tamer_guard": 8})
	t.check(_armor(rs) - bare <= EPIC_ARMOR, "五只宠物、八张：+%d" % (_armor(rs) - bare))
	# 分食
	Base._lay(rs, [[&"pet_ember_pup", Vector2i(0, 0)], [&"pet_echo_chick", Vector2i(3, 0)]])
	Base._cards(rs, {})
	rs.events.rested.emit(rs.current_node(), 0)
	t.check(LevelModule.of(rs).god_state.is_empty(), "没有这张牌：休息不留记录")
	Base._cards(rs, {&"card_tamer_share": 3})
	t.eq(_armor(rs), bare, "没休息：不加")
	rs.events.rested.emit(rs.current_node(), 0)
	t.eq(_armor(rs) - bare, 48, "休息过，两只宠物、三张：+48")
	t.eq(_armor(rs) - bare, 48, "看一眼战前预览不会用掉")
	LevelModule.of(rs).god_state = RoleRun.of(rs).kept_on_convert(LevelModule.of(rs).god_state)
	t.eq(_armor(rs) - bare, 48, "改信也留着")
	RoleRun.of(rs).fight_started(rs, rs.compile_player(), &"battle")
	t.eq(_armor(rs), bare, "打过一场就没了")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_gnaw(t: TestCase) -> void:
	t.begin("TAMER-03 · 磨牙：每自主出手四次，自己的下一下重 40%/张，三张 +120%；各数各的")
	var got := Base._start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var lay := Base._lay(rs, [[&"pet_ram_lamb", Vector2i(0, 0)], [&"pet_echo_chick", Vector2i(5, 3)]])
	Base._cards(rs, {})
	var plain := _calm(rs, 30.0)
	for n: int in [1, 3]:
		Base._cards(rs, {&"card_tamer_gnaw": n})
		var res := _calm(rs, 30.0)
		for pet: ItemInstance in lay:
			var hits := _hits(res, pet.uid)
			var base: int = _hits(plain, pet.uid)[0]
			var want: Array = []
			for i in hits.size():
				want.append(_pct(base, 100 + 40 * n) if i > 0 and i % 4 == 0 else base)
			t.check(hits.size() >= 9, "打了 %d 下" % hits.size())
			t.eq(hits, want, "%d 张：%s 第 5、9…下加重" % [n, pet.def.display_name])
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_romp(t: TestCase) -> void:
	t.begin("TAMER-03 · 撒欢：打赢后的下一场首次出手提前 0.5 秒/张，和训哨相加；输了没有，打过一场就没了")
	var got := Base._start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var pet: ItemInstance = Base._lay(rs, [[&"pet_ram_lamb", Vector2i(0, 0)]])[0]
	Base._cards(rs, {})
	var plain := Base._first_fire(Base._fight(rs), pet.uid)
	var result := BattleResult.new()
	Base._cards(rs, {&"card_tamer_romp": 2})
	result.winner = 1
	RoleRun.of(rs).fight_settled(rs, result)
	t.eq(Base._first_fire(Base._fight(rs), pet.uid), plain, "输了：不提前")
	result.winner = 0
	RoleRun.of(rs).fight_settled(rs, result)
	t.eq(Base._first_fire(Base._fight(rs), pet.uid), plain - StatMath.ONE, "赢了、两张：早 1 秒")
	Base._cards(rs, {&"card_tamer_romp": 2, &"card_tamer_whistle": 3})
	t.eq(Base._first_fire(Base._fight(rs), pet.uid), maxi(0, plain - StatMath.from_float(2.8)), "再加三张训哨：早 2.8 秒，最早开战")
	RoleRun.of(rs).fight_started(rs, rs.compile_player(), &"battle")
	Base._cards(rs, {&"card_tamer_romp": 2})
	t.eq(Base._first_fire(Base._fight(rs), pet.uid), plain, "只管一场")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_swap(t: TestCase) -> void:
	t.begin("TAMER-03 · 换岗：第 10 秒出手最少的宠物立刻出手，几张换几次；一样少取靠上靠左的；只跟着伙伴动的不算")
	var got := Base._start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var lay := Base._lay(rs, [[&"pet_swift_chick", Vector2i(0, 0)], [&"pet_ram_lamb", Vector2i(3, 3)], [&"pet_vulture_chick", Vector2i(7, 0)]])
	var swaps := func(r: BattleResult) -> Array:
		return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == TamerBattle.SWAP_EFFECT) \
			.map(func(e: BattleEvent) -> Array: return [e.time, e.get_int(&"uid")])
	Base._cards(rs, {&"card_tamer_swap": 1})
	var res := Base._fight(rs)
	var lamb: int = (lay[1] as ItemInstance).uid
	t.eq(swaps.call(res), [[10 * StatMath.ONE, lamb]], "第 10 秒：岩羊羔（出手最少）多撞一下")
	Base._cards(rs, {})
	t.eq(Base._fires(res, lamb) - Base._fires(Base._fight(rs), lamb), 1, "只多一下，原来的节奏不变")
	lay = Base._lay(rs, [[&"pet_echo_chick", Vector2i(4, 2)], [&"pet_echo_chick", Vector2i(2, 2)], [&"pet_echo_chick", Vector2i(6, 1)]])
	Base._cards(rs, {&"card_tamer_swap": 3})
	res = Base._fight(rs)
	t.eq(swaps.call(res).map(func(r: Array) -> int: return r[1]), [lay[2].uid, lay[1].uid, lay[0].uid], "三张、一样少：先靠上，再靠左，轮着来")
	t.check(BattleSim.run(rs.compile_player(), BattleCompiler.compile(null, _weak()), RandomNumberGenerator.new(), 20.0).winner == 0, "十秒前打完：不换也不出错")
	rs.dispose()
	Support.cleanup(PREFIX)


static func _weak() -> CompileInput:
	var foe := CompileInput.new()
	foe.baseline = CombatantBaseline.with_hp(1.0)
	return foe


static func run_trail(t: TestCase) -> void:
	t.begin("TAMER-03 · 认路：带着两只以上宠物时每张图头两步不花倒计时，两张四步；预览和实走一致；存读还在")
	var got := Base._start(t)
	if got.is_empty():
		return
	var f: GameFlow = got[0]
	var rs: RunState = got[1]
	var clock := CountdownModule.of(rs)
	t.check(clock.has_countdown(), "这张图有倒计时")
	Base._cards(rs, {&"card_tamer_trail": 2})
	var role := RoleRun.of(rs)
	var at: int = rs.travel.current_id
	var intent := MoveIntent.new()
	intent.kind = MoveIntent.STEP
	intent.from_id = at
	intent.to_id = at + 1
	var total: int = rs.travel.clock.total
	Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0)]])
	t.eq(clock.road_quote(intent, true, total, total + 1), {}, "一只宠物：不免")
	t.check(LevelModule.of(rs).card_text(&"card_tamer_trail").contains(UiText.t("tamer.now_trail_off")), "牌面写明没有作用")
	Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0)], [&"pet_ram_lamb", Vector2i(3, 0)]])
	t.eq(clock.road_quote(intent, true, total, total), {}, "本来就不花的步：不占次数")
	for i in 4:
		var ticket := clock.road_quote(intent, i % 2 == 0, total, total + 2)
		var look := role.step_state(rs)
		t.eq(role.step_commit(look, ticket), 2, "第 %d 步：两点都免（预览）" % (i + 1))
		t.eq(role.steps_refunded(rs), 2 * i, "预览不记账")
		role.step_taken(rs, ticket)
		t.eq(role.step_commit(role.step_state(rs), ticket), -1, "同一张凭据不能用两次")
	t.eq(clock.road_quote(intent, true, total, total + 2), {}, "第五步照常")
	t.eq(role.steps_refunded(rs), 8, "一共拨回 8 点")
	rs.board = GridInventory.new(rs.board.size, 1, false)
	t.check(f.save_and_quit() and f.continue_run(), "存读")
	t.eq(RoleRun.of(f.run).steps_refunded(f.run), 8, "读回来还是 8 点")
	f.run.dispose()
	Support.cleanup(PREFIX)


## 打赢 [param foe] 以后带走它的幼崽
static func _tame(t: TestCase, rs: RunState, foe: StringName, cub: StringName) -> void:
	t.eq(rs.enemies.enemy(foe).loot_chance.get(String(cub), 0.0), 0.05, "%s 5%% 掉落" % foe)
	rs.events.last_battle = {"type": "battle", "node": rs.travel.current_id, "content": {"enemy": String(foe)}}
	rs.events.loot_ready.emit(rs.map.get_node(rs.travel.current_id), GridInventory.new(Vector2i(4, 4), 0, false))
	var got := TamerTame.tame(rs)
	t.check(got != null and got.def.id == cub, "打赢 %s 能带走一只" % foe)


static func run_echo_chick(t: TestCase) -> void:
	t.begin("TAMER-03 · 小学舌鸫：自己啄 2 点；伙伴出手后改成重复它上一下的 40%；伙伴没出过手照常啄；两只互相挨着不学")
	var got := Base._start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	var def := rs.items.get_def(&"pet_echo_chick")
	t.check(def.has_tag(&"pet") and def.description == "" and def.shape.cells.size() == 1, "宠物、1 格、说明留空")
	t.eq(TamerTame.pup_of(rs.enemies, rs.items, &"echo_thrush"), &"pet_echo_chick", "学舌鸫 → 小学舌鸫")
	_tame(t, rs, &"echo_thrush", &"pet_echo_chick")
	Base._cards(rs, {})
	var peck := 2 * StatMath.ONE
	var lay := Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0)], [&"pet_ram_lamb", Vector2i(1, 0)]])
	var res := _calm(rs, 13.0)
	var lamb_hit: int = _hits(res, lay[1].uid)[0]
	var hits := _hits(res, lay[0].uid)
	t.eq(hits.slice(0, 1), [peck], "2 秒：羊羔还没撞过，照常啄")
	t.check(hits.size() == 6 and hits.slice(1).all(func(h: int) -> bool: return h == _pct(lamb_hit, 40)), "之后都是羊羔那一下的 40%%：%s" % [hits])
	lay = Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0)], [&"pet_ram_lamb", Vector2i(2, 0)]])
	hits = _hits(_calm(rs, 13.0), lay[0].uid)
	t.check(hits.size() == 6 and hits.all(func(h: int) -> bool: return h == peck), "错开：一直啄 2 点")
	lay = Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0), 0], [&"pet_echo_chick", Vector2i(1, 0), 2]])
	t.eq(TamerCards.mutual(rs.board, [lay[0].uid, lay[1].uid] as Array[int]).size(), 2, "两只互相占住伙伴格")
	res = _calm(rs, 13.0)
	t.check((_hits(res, lay[0].uid) + _hits(res, lay[1].uid)).all(func(h: int) -> bool: return h == peck), "两只小学舌鸫：谁也不学谁")
	lay = Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0)], [&"pet_crab_hatchling", Vector2i(1, 0)]])
	t.check(_hits(_calm(rs, 13.0), lay[0].uid).all(func(h: int) -> bool: return h == peck), "伙伴不打人（幼蟹）：照常啄")
	Base._cards(rs, {&"card_tamer_lone": 1})
	lay = Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0)]])
	t.check(_hits(_calm(rs, 13.0), lay[0].uid).all(func(h: int) -> bool: return h == 3 * peck), "独狼：啄 6 点")
	Base._cards(rs, {&"card_tamer_mixed": 1})
	lay = Base._lay(rs, [[&"pet_echo_chick", Vector2i(0, 0)], [&"broadsword", Vector2i(1, 0)]])
	res = _calm(rs, 13.0)
	t.eq(_hits(res, lay[0].uid)[-1], _pct(_hits(res, lay[1].uid)[-1], 40), "混群：也学武器")
	rs.dispose()
	Support.cleanup(PREFIX)


static func run_ratling(t: TestCase) -> void:
	t.begin("TAMER-03 · 小缆鼠：1×2，1.4 秒咬 3 点；伙伴格上有宠物时每咬一口回 1 点耐力")
	var got := Base._start(t)
	if got.is_empty():
		return
	var rs: RunState = got[1]
	Base._cards(rs, {})
	var def := rs.items.get_def(&"pet_rope_ratling")
	t.check(def.has_tag(&"pet") and def.description == "" and def.shape.cells.size() == 2, "宠物、2 格、说明留空")
	_tame(t, rs, &"rope_rat", &"pet_rope_ratling")
	var back := func(r: BattleResult, uid: int) -> int:
		return r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and e.get_int(&"uid") == uid and String(e.payload.get("key", "")) == "stamina").size()
	var lay := Base._lay(rs, [[&"pet_rope_ratling", Vector2i(0, 0)], [&"pet_echo_chick", Vector2i(2, 0)]])
	var res := _calm(rs, 10.0, true)
	t.eq(_hits(res, lay[0].uid), [3 * StatMath.ONE, 3 * StatMath.ONE, 3 * StatMath.ONE, 3 * StatMath.ONE, 3 * StatMath.ONE, 3 * StatMath.ONE, 3 * StatMath.ONE], "10 秒咬 7 口，各 3 点")
	t.eq(back.call(res, lay[0].uid), 7, "每口都回耐力")
	lay = Base._lay(rs, [[&"pet_rope_ratling", Vector2i(0, 0)], [&"pet_echo_chick", Vector2i(4, 0)]])
	t.eq(back.call(_calm(rs, 10.0, true), lay[0].uid), 0, "错开：不回")
	rs.dispose()
	Support.cleanup(PREFIX)
