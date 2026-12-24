## P07-L1-18 A2 安德烈乌斯的【闪避】接实战（[P07AndreusTenDodge]，判定交 L2-17 [P07AndreusCombosDodge]）：开关开着的安德烈乌斯
## 开战带固有 1 层（每层 5%）；假退迎战前两次来袭必闪（不掷、不耗层数，多段一次）；躲藏按开战时背包空格与负重给常驻百分点；
## 先手准备在首次实际掉血前第 N 次自主武器命中加 3 × N；识破把对方第一次直接命中过完防御后要扣的生命抵掉 4 ＋ 2 × 洞察每份；
## 乘机第一次自主命中加 4（敌方已出手）或 8；游走每三次自主武器出手补层。别的角色、开关关着都没有。
## 构造部分（明写）：持牌写进本趟无信记录；普通升级的份数直接写进次数账；战斗用本趟的真实编译与敌人，棋盘换成只放一把
## 小刀的自由盘（不铺包）；跑 8 秒，种子固定。
extends RefCounted

const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const LC := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const FR := preload("res://tests/run/test_p07_faithless_run.gd")


## 本趟（安德烈乌斯，开关 [param on]）站到一个有敌人的固定战点上；盘上只有一把小刀
static func _at_foe(on: bool = true, who: StringName = &"andreus") -> Array:
	var f := E._begin(TT._content(), who, on)
	if f == null:
		return []
	var run := f.run
	var tgt := E._point(run)
	if tgt == null:
		return []
	run.relocate(MoveIntent.teleport(run.travel.current_id, tgt.id, 0))
	run.board = GridInventory.new(Vector2i(6, 4), 1, false)
	run.board.place(ItemInstance.create(run.items.get_def(&"knife"), 0), Vector2i.ZERO, 0)
	return [f, tgt]


## 份数写进次数账（构造）
static func _copies(run: RunState, cards: Dictionary) -> void:
	var s := P07EncounterActions.ledger(run)
	var have: Dictionary = s.get("cards", {})
	for k in cards:
		have[k] = cards[k]
	s["cards"] = have
	P07EncounterActions._put(run, s)


## 编译双方、走 before_battle 里本卡那一步、跑 [param secs] 秒；返回 [上下文, 我方运行体]
static func _fight(run: RunState, tgt: MapNode, feint: bool = false, secs: float = 8.0) -> Array:
	if feint:
		P07AndreusTen.arm_feint(run)
	var me := run.compile_player()
	var enemy := EnemyKit.spec_of(tgt.content, run.enemies, run.events.pool, run.items)
	P07AndreusTen.dodge_before(run, me, &"battle")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mine := CombatantRuntime.from_spec(me, 0)
	var ctx := BattleContext.create(mine, CombatantRuntime.from_spec(enemy, 1), rng)
	BattleSim.run_context(ctx, secs)
	return [ctx, mine]


static func _recs(s: Dictionary, side: String) -> Array:
	return (s.get("log", []) as Array).filter(func(r: Dictionary) -> bool: return String(r["side"]) == side)


## 打到我方身上的伤害事件（按先后）
static func _hits_on_me(ctx: BattleContext) -> Array:
	return ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"source_side", -1) == 1)


static func run_base(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 固有【闪避】：安德烈乌斯开战 1 层 5%，概率闪过就整次落空、层数减半；别的角色、开关关着没有")
	var got := _at_foe()
	if got.size() != 2:
		t.check(false, "站到敌人点上")
		return
	var run: RunState = (got[0] as GameFlow).run
	var tgt: MapNode = got[1]
	var o := P07AndreusTen.dodge_setup(run)
	t.eq([int(o["light"]), int(o["hide"]), bool(o["feint"]), bool(o["head"])], [0, 0, false, false], "开战快照：没持牌、没份数")
	t.eq(P07AndreusTen.dodge_line(run), "闪避 5%（1 层 5%）", "战前一行")
	var r := _fight(run, tgt)
	var s := P07AndreusTenDodge.state_of(r[1])
	var foes := _recs(s, "foe")
	t.check(not foes.is_empty(), "敌人前 8 秒打过来（%d 次出手判定）" % foes.size())
	if foes.is_empty():
		return
	var first: Dictionary = foes[0]
	t.eq([String(first["src"]) in [D.SRC_CHANCE, D.SRC_ROLL_MISS], int(first["pct"]), int(first["layers_before"])], [true, 5, 1], "第一次来袭：按 5% 掷一次")
	var hits := _hits_on_me(r[0])
	var dodged_ids := foes.filter(func(x: Dictionary) -> bool: return bool(x["dodged"])).size()
	var cancelled := hits.filter(func(e: BattleEvent) -> bool: return e.get_bool(&"cancelled")).size()
	t.check(cancelled >= dodged_ids, "闪过的出手整次落空（闪过 %d 次，落空包 %d）" % [dodged_ids, cancelled])
	for x in foes:
		if bool(x["dodged"]):
			t.eq(int(x["layers_after"]), floori(int(x["layers_before"]) / 2.0), "闪过：层数减半")
			break
	# 别的角色、开关关着
	var other := _at_foe(true, &"brutus")
	if other.size() == 2:
		t.eq(P07AndreusTen.dodge_setup((other[0] as GameFlow).run), {}, "布鲁图斯：没有【闪避】")
	var off := _at_foe(false)
	if off.size() == 2:
		var me := (off[0] as GameFlow).run.compile_player()
		var n := me.set_rules.size()
		P07AndreusTen.dodge_before((off[0] as GameFlow).run, me, &"battle")
		t.eq(me.set_rules.size(), n, "开关关着：不加规则")


static func run_feint(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 假退迎战：前两次来袭必闪（不掷、不耗层数，同一次出手的多段只耗一次）；按下收掉已立旗的偷袭、不扣次；只这一场")
	var got := _at_foe()
	if got.size() != 2:
		t.check(false, "站到敌人点上")
		return
	var run: RunState = (got[0] as GameFlow).run
	var tgt: MapNode = got[1]
	TT._hold(run, ["01S4"])
	t.eq(P07AndreusTen.dodge_line(run, true), "必闪 ×2 · 闪避 5%（1 层 5%）", "战前（按了假退）一行")
	run.skills.armed.append(String(P07EncounterActions.AMBUSH))
	var left := P07EncounterActions.chances(run)
	var r := _fight(run, tgt, true)
	t.eq([run.skills.armed.has(String(P07EncounterActions.AMBUSH)), P07EncounterActions.chances(run)], [false, left], "偷袭旗收掉、次数不变")
	var foes := _recs(P07AndreusTenDodge.state_of(r[1]), "foe")
	if foes.size() < 3:
		t.check(false, "敌人前 8 秒至少出手三次（%d）" % foes.size())
		return
	t.eq([String(foes[0]["src"]), String(foes[1]["src"]), int(foes[0]["roll"]), int(foes[1]["layers_after"])], [D.SRC_SURE, D.SRC_SURE, -1, 1],
		"前两次：必闪，不掷、层数不动")
	t.check(String(foes[2]["src"]) != D.SRC_SURE, "第三次：回到概率（%s）" % String(foes[2]["src"]))
	t.eq(run.andreus_ten.has("feint"), false, "假退的旗用掉：下一场不带")
	var me2 := run.compile_player()
	P07AndreusTen.dodge_before(run, me2, &"battle")
	var rule2: P07AndreusTenDodge = (me2.set_rules.back() as AbilityRule).effects[0]
	t.eq(bool(rule2.setup["feint"]), false, "下一场没有必闪")
	# 没持牌：按不了
	var plain := _at_foe()
	if plain.size() == 2:
		t.eq(P07AndreusTen.arm_feint((plain[0] as GameFlow).run), false, "没持假退：不能按")


static func run_hide(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 躲藏：开战时按背包空格（最多 10）与剩余负重（每完整 10% 一点，最多 10）给常驻 10 ＋ …；开战锁定")
	var got := _at_foe()
	if got.size() != 2:
		t.check(false, "站到敌人点上")
		return
	var run: RunState = (got[0] as GameFlow).run
	TT._hold(run, ["01P3"])
	var h := P07AndreusTen.hide_of(run)
	var cap := run.carry_capacity()
	var by_load := clampi(floori(10.0 * float(cap - run.carry_weight()) / float(cap)), 0, 10) if cap > 0 else 0
	var free := run.board.free_cell_count()
	t.eq([int(h["cells"]), int(h["pct"])], [free, 10 + mini(10, free) + by_load], "6×4 自由盘放一把小刀：空 %d 格、负重 %d/%d" % [free, run.carry_weight(), cap])
	var o := P07AndreusTen.dodge_setup(run)
	t.eq(int(o["hide"]), int(h["pct"]), "开战快照带上")
	# 偷后再迎战：整理时留下一件 1 格的东西 = 空格少一格、负重多它那一份；丢回去 = 原样
	var ale := ItemInstance.create(run.items.get_def(&"salve"))
	var spot := Vector2i(-1, -1)
	for y in run.board.size.y:
		for x in run.board.size.x:
			if spot.x < 0 and run.board.can_place_item(ale, Vector2i(x, y), 0):
				spot = Vector2i(x, y)
	t.check(spot.x >= 0 and run.board.place(ale, spot, 0), "整理：留下一格的药膏")
	var kept := P07AndreusTen.hide_of(run)
	var by_kept := clampi(floori(10.0 * float(cap - run.carry_weight()) / float(cap)), 0, 10) if cap > 0 else 0
	t.eq([int(kept["cells"]), int(kept["pct"])], [free - 1, 10 + mini(10, free - 1) + by_kept],
		"留下：空 %d 格、负重 %d/%d → 躲藏 %d%%（原 %d%%）" % [free - 1, run.carry_weight(), cap, int(kept["pct"]), int(h["pct"])])
	t.eq(int(P07AndreusTen.dodge_setup(run)["hide"]), int(kept["pct"]), "留下再迎战：开战锁的是留下后的数")
	run.board.remove(ale.uid)
	t.eq(int(P07AndreusTen.hide_of(run)["pct"]), int(h["pct"]), "丢掉再迎战：回到原数")
	var r := _fight(run, got[1])
	var foes := _recs(P07AndreusTenDodge.state_of(r[1]), "foe")
	if not foes.is_empty():
		t.eq(int(foes[0]["pct"]), mini(D.PCT_CAP, int(h["pct"]) + 5), "第一次来袭的概率 = 躲藏 ＋ 1 层")


static func run_head(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 先手准备：首次实际掉血前第 N 次自主武器命中多打 3 × N；掉血后结束（治疗不重开）；没持牌不加")
	var got := _at_foe()
	if got.size() != 2:
		t.check(false, "站到敌人点上")
		return
	var run: RunState = (got[0] as GameFlow).run
	var tgt: MapNode = got[1]
	var plain := _fight(run, tgt, false, 4.0)
	TT._hold(run, ["01P1"])
	var head := _fight(run, tgt, false, 4.0)
	var mine := _recs(P07AndreusTenDodge.state_of(head[1]), "me").filter(func(x: Dictionary) -> bool: return bool(x["hit"]))
	t.check(not mine.is_empty(), "小刀前 4 秒打中过（%d 次）" % mine.size())
	if mine.is_empty():
		return
	t.eq([int(mine[0]["head_n"]), int(mine[0]["head"])], [1, 3], "第一次命中 +3")
	var s := P07AndreusTenDodge.state_of(head[1])
	var lost_at := -1
	for x in s["log"]:
		if int((x as Dictionary).get("loss", 0)) > 0 and lost_at < 0:
			lost_at = int(x["t"])
	for x in mine:
		if lost_at >= 0 and int(x["t"]) > lost_at:
			t.eq(int(x["head"]), 0, "掉过血之后：不再加（%d 秒 ×10）" % int(x["t"]))
			break
	# 实打：第一包多 3
	var a := _first_on_foe(plain[0])
	var b := _first_on_foe(head[0])
	t.eq(b - a, StatMath.from_float(3.0), "第一包实打多 3（%s → %s）" % [StatMath.to_float(a), StatMath.to_float(b)])


## 第一包打到敌人身上的量（过完格挡：落血 ＋ 护甲吸收）
static func _first_on_foe(ctx: BattleContext) -> int:
	for e in ctx.log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"source_side", -1) == 0 and not e.get_bool(&"cancelled"):
			return e.get_int(&"amount") + e.get_int(&"absorbed")
	return -1


static func run_cards(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 普通升级五张接上实战：轻步加开场层数、识破抵第一下、乘机第一次命中加 4 或 8、游走三击补层；七张都能拿")
	for card in [LC.C_KEEP, LC.C_LIGHT, LC.C_SCURRY, LC.C_MOMENTUM, LC.C_SEE, LC.C_SEIZE, LC.C_CASE]:
		t.check(P07EncounterActions.live(card), "%s 可以拿" % card)
	var got := _at_foe()
	if got.size() != 2:
		t.check(false, "站到敌人点上")
		return
	var run: RunState = (got[0] as GameFlow).run
	var tgt: MapNode = got[1]
	_copies(run, {LC.C_LIGHT: 3, LC.C_SEE: 2, LC.C_SEIZE: 1, LC.C_SCURRY: 1})
	var o := P07AndreusTen.dodge_setup(run)
	t.eq([int(o["light"]), int(o["see"]), int(o["wait"]), int(o["rat"])], [3, 2, 1, 1], "开战快照带上份数")
	t.eq(P07AndreusTen.dodge_line(run), "闪避 20%（4 层 20%）", "轻步 3 份：开场 4 层")
	var r := _fight(run, tgt)
	var ctx: BattleContext = r[0]
	var s := P07AndreusTenDodge.state_of(r[1])
	# 识破：第一下真要扣血的直接命中先抵 8（洞察 0）
	var warded := 0
	for e in _hits_on_me(ctx):
		if e.get_int(&"amount") > 0 or e.get_int(&"warded") > 0:
			warded = e.get_int(&"warded")
			break
	t.check(warded > 0 and warded <= StatMath.from_float(8.0), "识破 2 份：第一下真要扣的生命抵掉至多 8（%s）" % StatMath.to_float(warded))
	# 乘机
	var mine := _recs(s, "me").filter(func(x: Dictionary) -> bool: return bool(x["hit"]))
	if not mine.is_empty():
		t.check(int(mine[0]["wait"]) in [D.WAIT_LATE, D.WAIT_EARLY], "乘机 1 份：第一次命中加 4 或 8（%d）" % int(mine[0]["wait"]))
		t.eq(mine.slice(1).filter(func(x: Dictionary) -> bool: return int(x["wait"]) > 0).size(), 0, "只一次")
	# 游走：三次自主武器出手补 1 层
	var paid := _recs(s, "me").filter(func(x: Dictionary) -> bool: return bool(x["counted"]))
	var fired := _recs(s, "me").filter(func(x: Dictionary) -> bool: return bool(x["rat_fired"]))
	t.check(paid.size() < 3 or fired.size() >= 1, "游走：计到三次就补层（计数 %d，补过 %d 次）" % [paid.size(), fired.size()])


static func run_ransom_ten(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 求饶天平十牌版：谈判让最贵一件多抵一半（无额外上限）、讨个价抵 40%，不找零；实付金币与次数")
	t.eq([P07AndreusTen.ransom_offer(100, [70], true, false)["neg_extra"], P07AndreusTen.ransom_offer(100, [70], true, false)["due"],
		P07AndreusTen.ransom_offer(100, [70], true, false)["over"]], [35, 0, 5], "报价 100，估价 70：抵 105，不找零")
	t.eq([P07AndreusTen.ransom_offer(100, [40], true, false)["due"], P07AndreusTen.ransom_offer(100, [40], true, true)["due"],
		P07AndreusTen.ransom_offer(100, [40], true, true)["haggle_off"]], [40, 0, 40], "估价 40：抵 60、补 40；另用讨个价再抵 40")
	t.eq(P07AndreusTen.ransom_offer(100, [30, 30], true, false)["neg_extra"], 15, "同价两件：只多抵一件")
	var c := TT._content()
	var f := FR._holder(c, ["01P2", "01S2"], 100)
	if f == null or f.run.events.pending_ransom.is_empty():
		t.check(false, "开出天平")
		return
	var run := f.run
	P07AndreusTen.start(run)     # 构造：这一趟开着十牌候选
	var pick: ItemInstance = null
	for id in [&"shortsword", &"hand_axe", &"club", &"steel_round_shield", &"kite_shield"]:
		if c.items.get_def(id) == null:
			continue
		var inst := ItemInstance.create(c.items.get_def(id))
		var worth := run.events.ransom_value_of(inst)
		if worth > 50 and worth < 100:
			pick = inst
			break
	if pick == null:
		t.check(false, "找一件估价 51～99 的东西")
		return
	var v := run.events.ransom_value_of(pick)
	var q := P07FaithlessRun.quote(run, [pick], false)
	var price := int(run.events.pending_ransom.get("price", 0))
	t.eq([int(q["neg_extra"]), int(q["due"])], [floori(v / 2.0), maxi(0, price - v - floori(v / 2.0))],
		"%s 估 %d：多抵 %d（旧版封顶 25）" % [pick.def.id, v, floori(v / 2.0)])
	var m0 := run.wallet.balance
	var a0 := run.skills.uses_of(&"ambush")
	t.eq(f.pay_ransom(int(q["due"]), [pick], P07FaithlessRun.stamp(q)), "", "成交")
	t.eq([m0 - run.wallet.balance, a0 - run.skills.uses_of(&"ambush")], [int(q["due"]), 0], "实付金币 = 天平上的数，不讨价不耗次")


static func run_rush(t: TestCase) -> void:
	t.begin("P07-L1-18 A2 · 抢先一步：照偷袭耗一次，削血基础改 20%（暗记照加），己方先就绪的那件武器早 1.5 秒（最早开战时）；只这一场")
	var got := _at_foe()
	if got.size() != 2:
		t.check(false, "站到敌人点上")
		return
	var f: GameFlow = got[0]
	var run := f.run
	var tgt: MapNode = got[1]
	var hp := {}
	var first := {}
	for way in ["plain", "ambush", "rush"]:
		var me := run.compile_player()
		var enemy := EnemyKit.spec_of(tgt.content, run.enemies, run.events.pool, run.items)
		var full := enemy.max_hp
		if way != "plain":
			run.skills.armed.append(String(P07EncounterActions.AMBUSH))
		if way == "rush":
			TT._hold(run, ["01S1"])
			t.check(P07AndreusTen.arm_rush(run), "持牌：立了抢先一步的旗")
		run.hooks.before_battle(me, enemy, &"battle")
		run.skills.armed.erase(String(P07EncounterActions.AMBUSH))
		hp[way] = roundi(100.0 * (1.0 - float(enemy.max_hp) / float(full)))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(enemy, 1), rng)
		BattleSim.run_context(ctx, 4.0)
		for e in ctx.log:
			if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
				first[way] = e.time
				break
	t.eq([hp["plain"], hp["ambush"], hp["rush"]], [0, 30, 20], "敌方生命上限：不偷袭 0、偷袭削 30%、抢先一步削 20%")
	t.eq(int(first["plain"]) - int(first["rush"]), mini(int(first["plain"]), StatMath.from_float(1.5)), "小刀首次出手早 1.5 秒（%s → %s）" % [first["plain"], first["rush"]])
	t.eq(run.andreus_ten.has("rush"), false, "旗用掉：下一场不带")
	TT._hold(run, ["01S1", "01P4"])
	P07AndreusTen._foe_for(run, tgt)["marks"] = [1, 2]
	t.eq(P07AndreusTen.rush_pct(run), 30, "两处暗记：20 ＋ 10")
	var plain := _at_foe()
	if plain.size() == 2:
		t.eq(P07AndreusTen.arm_rush((plain[0] as GameFlow).run), false, "没持牌：立不了")


static func run_log(t: TestCase) -> void:
	t.begin("LIVE-ANDREUS-01 · 战记：假退必闪、躲藏、先手准备、抢先一步、暗记与探头的洞察，各在真打的战记里有一句（中、英）")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var got := _at_foe()
		if got.size() != 2:
			t.check(false, "站到敌人点上")
			continue
		var run: RunState = (got[0] as GameFlow).run
		var tgt: MapNode = got[1]
		TT._hold(run, ["01P1", "01P3", "01P4", "01S1", "01S3", "01S4"])
		var foe := P07AndreusTen._foe_for(run, tgt)
		foe["marks"] = [1]     # 构造：一处暗记 + 探头 2 = 洞察 3
		foe["probe"] = 2
		P07AndreusTen.arm_feint(run)
		P07AndreusTen.arm_rush(run)     # 构造：两样同场只为一次看全，正式界面按一个就开战
		var me := run.compile_player()
		var enemy := EnemyKit.spec_of(tgt.content, run.enemies, run.events.pool, run.items)
		P07AndreusTen.dodge_before(run, me, &"battle")
		P07AndreusTen.before_battle(run, enemy, &"battle")
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var res := BattleSim.run(me, enemy, rng, 12.0, null, null)
		var text := "\n".join(BattleNarrator.lines(res, ["A", "B"]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l)))
		var hide := int(P07AndreusTen.dodge_setup(run)["hide"])
		for want in [P07AndreusTenText.tx("l_feint"), P07AndreusTenText.tx("l_sure"), P07AndreusTenText.tx("l_head") % 3,
				D.text("plus_hide", lang).strip_edges() % hide, P07AndreusTenText.tx("l_insight").get_slice("%d", 0) + "3",
				P07AndreusTenText.tx("l_rush").get_slice("%s", 0)]:
			t.check(text.contains(want), "%s：战记里有「%s」" % [lang, want])
	UiText.lang = keep
