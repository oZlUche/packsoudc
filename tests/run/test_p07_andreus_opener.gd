## P07-L2-03 Andreus's opener cards ([P07AndreusOpener], [P07AndreusOpenerEffect], [P07AndreusOpenerPractice]) on the
## character's real ambush skill, the real club and the game's battle rules: 01P1 first strike (+3 / +6 / +9 on the
## first three autonomous weapon hits before a real Health loss), 01P4 marks (walking arrivals mark adjacent known
## unvisited battle points, two directions at most, +5% each, one rounding), 01S1 rush (30% -> 20%, first fire 1.5 s
## earlier, not before the start) and 01S4 feint (no ambush; the held fire goes right after the foe's first direct
## attack, or at 3 s; +12, +20 when that attack took no Health).
extends RefCounted

const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")
const P := preload("res://core/run/faith/p07_andreus_opener_practice.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## Times of your fires by [param key] (autonomous only unless [param kind] says)
static func _fires(r: Dictionary, key: String, kind: String = "auto") -> Array:
	var out: Array = []
	for f in r["fires"]:
		if String((f as Array)[1]) == key and String((f as Array)[2]) == kind:
			out.append(int((f as Array)[0]))
	return out


## Raws of your hits by [param key], in order
static func _raws(r: Dictionary, key: String) -> Array:
	var out: Array = []
	for h in P.hits_of(r, key):
		out.append(int(h["raw"]))
	return out


## Index in the timeline of the first row matching [param want] (-1 = none)
static func _at(r: Dictionary, want: Dictionary) -> int:
	var order: Array = r["order"]
	for i in order.size():
		var row: Dictionary = order[i]
		var ok := true
		for k in want:
			if not row.has(k) or str(row[k]) != str(want[k]):
				ok = false
				break
		if ok:
			return i
	return -1


static func run_ambush(t: TestCase) -> void:
	t.begin("P07-L2-03 · 偷袭：读角色真实技能（三成），暗记每记 +5%（最多两记），抢先一步底数 20%，合计只按原口径取整一次")
	t.check(O.ambush_skill() != null, "安德烈乌斯的偷袭技能读得到")
	t.eq(O.ambush_pct(), 30, "原偷袭削三成")
	t.eq(O.pct_of(false, 0), 30, "直走偷袭 30%")
	t.eq(O.pct_of(false, 1), 35, "一记 35%")
	t.eq(O.pct_of(false, 2), 40, "两记 40%")
	t.eq(O.pct_of(false, 5), 40, "记号再多也只算两记")
	t.eq(O.pct_of(true, 0), 20, "抢先一步底数 20%")
	t.eq(O.pct_of(true, 2), 30, "两记再抢先 30%")
	t.eq(O.cut(_fp(200.0), 30), _fp(140.0), "200 直走偷袭剩 140")
	t.eq(O.cut(_fp(200.0), 40), _fp(120.0), "200 绕两侧剩 120")
	t.eq(O.cut(_fp(200.0), O.pct_of(true, 2)), _fp(140.0), "200 绕两侧再抢先剩 140")
	for hp in [1234567, 777, 160001, 5, 25]:
		for pct in [30, 35, 40, 25]:
			t.eq(O.cut(hp, pct), maxi(1, int(roundf(float(hp) * (1.0 - pct / 100.0)))), "合计只取整一次：%d × (1 − %d%%)" % [hp, pct])
	t.eq(O.cut(3, 99), 1, "原口径：最低留 1")
	t.eq(O.ambush_skill().hp_fraction, 0.3, "取整借用技能副本，原技能的三成不变")


static func run_plan(t: TestCase) -> void:
	t.begin("P07-L2-03 · 战前选择：普通开战、偷袭、抢先一步、假退的资格与拒绝原因，拒绝不改任何东西")
	var ok := {1: O.W_OK, 2: O.W_CALLED}
	var all := [O.PREP, O.MARKS, O.RUSH, O.FEINT]
	var p := O.plan(all, O.F_NORMAL, true, 3, O.C_FIGHT)
	t.eq([p["why"], p["ambush"], p["use"]], [O.X_OK, false, 0], "直接开战：不偷袭、不耗次数")
	p = O.plan(all, O.F_NORMAL, true, 3, O.C_AMBUSH, 0, {}, 2)
	t.eq([p["why"], p["ambush"], p["use"], p["pct"], p["marks"]], [O.X_OK, true, 1, 40, 2], "偷袭带两记：40%、耗 1 次")
	t.eq(O.plan(all, O.F_NORMAL, true, 0, O.C_AMBUSH)["why"], O.X_NO_USE, "没有偷袭次数不能偷袭")
	t.eq(O.plan(all, O.F_NORMAL, false, 3, O.C_AMBUSH)["why"], O.X_NO_AMBUSH, "这一战不能偷袭")
	p = O.plan(all, O.F_NORMAL, true, 3, O.C_RUSH, 1, ok, 2)
	t.eq([p["why"], p["ambush"], p["use"], p["pct"], p["rush"], p["marks"]], [O.X_OK, true, 1, 30, 1, 2], "抢先一步：照付 1 次，暗记保留，30%")
	t.eq(O.plan([O.PREP], O.F_NORMAL, true, 3, O.C_RUSH, 1, ok)["why"], O.X_NOT_HELD, "没拿抢先一步")
	t.eq(O.plan(all, O.F_NORMAL, true, 0, O.C_RUSH, 1, ok)["why"], O.X_NO_USE, "抢先一步要偷袭次数")
	p = O.plan(all, O.F_NORMAL, true, 3, O.C_RUSH, 2, ok)
	t.eq([p["why"], p["weapon"]], [O.X_WEAPON, String(O.W_CALLED)], "抢先一步不能选左侧调用件")
	t.eq(O.plan(all, O.F_NORMAL, true, 3, O.C_RUSH, 9, ok)["why"], O.X_WEAPON, "选的不在")
	t.eq(O.plan(all, O.F_NORMAL, true, 3, O.C_RUSH, 1, ok, 0, O.C_FEINT)["why"], O.X_LOCKED, "已锁假退：抢先一步互斥")
	p = O.plan(all, O.F_NORMAL, true, 0, O.C_FEINT, 1, ok, 2)
	t.eq([p["why"], p["ambush"], p["use"], p["feint"], p["marks"]], [O.X_OK, false, 0, 1, 0], "假退：偷袭余次为零也能选，不耗次数，不吃暗记")
	t.eq(O.plan([O.PREP], O.F_NORMAL, true, 3, O.C_FEINT, 1, ok)["why"], O.X_NOT_HELD, "没拿假退")
	t.eq(O.plan(all, O.F_ELITE, true, 3, O.C_FEINT, 1, ok)["why"], O.X_NOT_NORMAL, "假退只在普通战")
	t.eq(O.plan(all, O.F_CORE, true, 3, O.C_FEINT, 1, ok)["why"], O.X_NOT_NORMAL, "核心不行")
	t.eq(O.plan(all, O.F_NORMAL, true, 3, O.C_FEINT, 2, ok)["why"], O.X_WEAPON, "假退不能选调用件")
	t.eq(O.plan(all, O.F_NORMAL, true, 3, O.C_FEINT, 1, ok, 0, O.C_RUSH)["why"], O.X_LOCKED, "已锁抢先一步：假退互斥")
	p = O.plan(all, O.F_ELITE, true, 3, O.C_AMBUSH, 0, {}, 2)
	t.eq([p["pct"], p["marks"]], [30, 0], "精英战偷袭不吃暗记")
	p = O.plan([O.PREP], O.F_NORMAL, true, 3, O.C_AMBUSH, 0, {}, 2)
	t.eq([p["pct"], p["marks"]], [30, 0], "没拿暗记：不算记号")
	t.eq(O.plan(all, O.F_NONE, true, 3, O.C_AMBUSH)["why"], O.X_NO_FIGHT, "没有战斗")
	t.eq(O.plan(all, O.F_NORMAL, true, 3, "boo")["why"], O.X_BAD, "不认识的选择")
	t.eq(O.fight_kind({"type": "battle", "kind": "node"}), O.F_NORMAL, "普通战点自己的一战")
	t.eq(O.fight_kind({"type": "elite", "kind": "node"}), O.F_ELITE, "精英")
	t.eq(O.fight_kind({"type": "core", "kind": "node"}), O.F_CORE, "核心")
	t.eq(O.fight_kind({"type": "search", "kind": "search"}), O.F_SEARCH, "搜索遭遇")
	t.eq(O.fight_kind({"type": "battle", "kind": "node"}, true), O.F_HUNTER, "猎手")
	t.eq(O.fight_kind({}), O.F_NONE, "没有待打的一战")
	t.check(O.rule_of([], {}) == null, "什么牌都没拿：战斗里不加规则")
	t.check(O.rule_of([O.MARKS], {"rush": 0, "feint": 0}) == null, "只有暗记：战斗里不加规则")
	t.check(E.of(O.rule_of([O.PREP], {})) != null and E.of(O.rule_of([O.PREP], {})).prep, "先手准备：加一条规则")


## A side with the real club and one more item [param def] (changed by [param change]) placed right of it
static func _spec_with(def: ItemDef, at: Vector2i = Vector2i(2, 0)) -> Dictionary:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = P.UID_BASE
	var b := GridInventory.new(Vector2i(7, 6), 1, false)
	var club := ItemInstance.create(P.items().get_def(P.CLUB))
	b.place(club, Vector2i(0, 0), 0)
	var other := ItemInstance.create(def)
	b.place(other, at, 0)
	var spec := BattleCompiler.compile_board(b, P.baseline_of({}), [] as Array[StatModifier], [] as Array[AbilityRule])
	ItemInstance._next_uid = saved
	return {"spec": spec, "club": club.uid, "other": other.uid}


## A copy of the short sword whose own rule is changed by [param change]
static func _sword(change: Callable) -> ItemDef:
	var d := P.borrowed(P.BORROW, {"dmg": 8.0, "cd": 1.0, "cost": 5.0})
	change.call(d.combat.rules[0])
	return d


static func run_weapons(t: TestCase) -> void:
	t.begin("P07-L2-03 · 能选的武器：启用的定时武器；调用件、被动件、非计时、非武器不行；战斗里同样拒绝并写原因")
	var plain := _spec_with(P.items().get_def(&"steel_round_shield"))
	t.eq(O.spec_why(plain["spec"], plain["club"]), O.W_OK, "棍棒：定时武器")
	t.eq(O.spec_why(plain["spec"], plain["other"]), O.W_NOT_WEAPON, "盾不是武器")
	t.eq(O.spec_why(plain["spec"], 12345), O.W_NONE, "不在身上")
	var caller := _sword(func(r: AbilityRule) -> void: r.effects.append(CallItem.new()))
	var called := _spec_with(caller, Vector2i(2, 0))
	t.eq(O.spec_why(called["spec"], called["club"]), O.W_CALLED, "被右边的件调用：左侧调用件")
	t.eq(O.spec_why(called["spec"], called["other"]), O.W_OK, "调用它的那件自己照样能选")
	var passive := _sword(func(r: AbilityRule) -> void: r.trigger = OnBattleStart.new())
	var pas := _spec_with(passive)
	t.eq(O.spec_why(pas["spec"], pas["other"]), O.W_PASSIVE, "不自己出手：被动件")
	var untimed := _sword(func(r: AbilityRule) -> void: r.cadence = Always.new())
	var unt := _spec_with(untimed)
	t.eq(O.spec_why(unt["spec"], unt["other"]), O.W_NOT_TIMED, "自己出手但不按冷却：不是定时武器")
	var rows := O.picks(plain["spec"])
	t.eq(rows.size(), 2, "列出身上每一件")
	# in a fight: the rule refuses and writes why, nothing else changes
	var base := P.run("a1_plain", P.plan_of("a1_plain"))
	var refused := P.run("a1_plain", {"why": "", "rush": 0, "feint": 999})
	var closed := P.line(refused, E.A_CLOSED)
	t.eq([closed.get("card"), closed.get("why")], [O.FEINT, String(O.W_NONE)], "战斗里选的不在：假退关闭，写原因")
	t.eq(String(refused["sig"]), String(base["sig"]), "关闭的一战和原路一模一样")
	var both := P.run("a1_plain", {"why": "", "rush": "a", "feint": "a"})
	t.eq(String(P.line(both, E.A_CLOSED).get("why")), O.X_LOCKED, "两张同时给：后一张（假退）关闭")
	t.eq(P.lines(both, E.A_RUSH).size(), 1, "先锁的抢先一步照常")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-L2-03 · A1：敌人 200，直走 140、绕两侧 120、绕两侧再抢先 140；棍棒首动 2.4 秒改 0.9 秒，后续间隔照旧，照付耐力")
	var plain := P.play("a1_plain")
	var direct := P.play("a1_direct")
	var side := P.play("a1_side")
	var rush := P.play("a1_rush")
	t.eq(int(plain["foe_max"]), _fp(200.0), "不偷袭 200")
	t.eq(int(direct["foe_max"]), _fp(140.0), "直走偷袭剩 140")
	t.eq(int(side["foe_max"]), _fp(120.0), "绕两侧剩 120")
	t.eq(int(rush["foe_max"]), _fp(140.0), "绕两侧再抢先剩 140")
	t.eq([direct["plan"]["use"], side["plan"]["use"], rush["plan"]["use"], plain["plan"]["use"]], [1, 1, 1, 0], "偷袭与抢先一步各耗 1 次")
	t.eq(int(direct["first"]["a"]), _fp(2.4), "原首动 2.4 秒")
	t.eq(int(rush["first"]["a"]), _fp(0.9), "抢先后首动 0.9 秒")
	var line := P.line(rush, E.A_RUSH)
	t.eq([int(line["from"]), int(line["to"])], [_fp(2.4), _fp(0.9)], "写明从 2.4 改到 0.9")
	t.eq(_fires(rush, "a").slice(0, 3), [_fp(0.9), _fp(3.3), _fp(5.7)], "后续间隔照旧 2.4 秒")
	t.eq(int((rush["fires"] as Array)[0][3]), _fp(12.0), "提前那一下照付 12 耐力")
	t.eq(_fires(rush, "a").filter(func(x: int) -> bool: return x == _fp(2.4)).size(), 0, "原计时那一下不另发")
	# rush earliest at the start
	var quick := P.play("a1_direct", P.SEED, {"want": "rush", "pick": "b", "b": {"dmg": 8.0, "cd": 1.0, "cost": 5.0}, "held": [O.RUSH]})
	t.eq(int(quick["first"]["b"]), 0, "1 秒的武器提前 1.5 秒：最早在开战时")
	t.eq(int(P.line(quick, E.A_RUSH).get("to", -1)), 0, "写明改到开战那一刻（0 秒）")
	t.eq(_fires(quick, "b").slice(0, 2), [0, _fp(1.0)], "开战那一下之后照常 1 秒一次")
	t.eq(int(quick["first"]["a"]), _fp(2.4), "没选的棍棒不动")
	# with first strike: the rushed hit lands before the foe's 1.2 s blow
	var rp := P.play("a1_rush_prep")
	t.eq(_raws(rp, "a")[0], _fp(20.0), "0.9 秒那一下先手 +3（17 → 20）")
	var end := P.line(rp, E.A_PREP_END)
	t.eq([String(end["why"]), int(end["t"]), int(end["used"]), int(end["left"])], [E.E_HIT, _fp(1.2), 1, 2], "1.2 秒挨打：先手中断，余 2 次作废")
	t.eq(_raws(rp, "a")[1], _fp(17.0), "之后不再加")
	t.eq(int(direct["foe_hp"]) - int(side["foe_hp"]), _fp(20.0), "同一场打法：绕两侧多削的 20 一直留到最后")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-L2-03 · A2：来袭 15，藏身全挡时假退 +20 且首次自主命中再 +3；填满则 +12、先手中断；原计时不另发，从实际发动重计间隔")
	var hide := P.play("a2_hide")
	var full := P.play("a2_full")
	t.eq([hide["plan"]["ambush"], hide["plan"]["use"]], [false, 0], "假退：放弃偷袭、不耗次数")
	t.eq(int(P.line(hide, E.A_HOLD)["until"]), _fp(3.0), "暂缓到最多 3 秒")
	var go := P.line(hide, E.A_GO)
	t.eq([go["by"], go["safe"], int(go["t"]), int(go["amount"])], [E.BY_HIT, true, _fp(1.2), 0], "1.2 秒敌方首击被全挡：立即发动，记未扣生命")
	t.eq(int(hide["first"]["a"]), _fp(1.2), "棍棒在 1.2 秒出手（原 2.4 秒）")
	t.eq(_raws(hide, "a")[0], _fp(40.0), "17 + 20 + 3 = 40")
	t.eq([int(P.line(hide, E.A_HIT)["bonus"]), int(P.line(hide, E.A_PREP)["bonus"])], [20, 3], "假退 +20，先手第一下 +3")
	t.eq(_fires(hide, "a").slice(0, 3), [_fp(1.2), _fp(3.6), _fp(6.0)], "从实际发动重计 2.4 秒；原 2.4 秒那下不另发")
	t.eq(int((hide["fires"] as Array)[0][3]), _fp(12.0), "照付 12 耐力")
	var g2 := _at(hide, {"what": "line", "act": E.A_GO})
	var f2 := _at(hide, {"what": "fire", "side": 0, "key": "a"})
	t.check(_at(hide, {"what": "hit", "side": 1, "key": "e1"}) < g2 and g2 < f2, "顺序：敌方首击结算 → 发动 → 棍棒出手")
	t.eq(_raws(full, "a")[0], _fp(29.0), "填满：17 + 12 = 29")
	var fe := P.line(full, E.A_PREP_END)
	t.eq([fe["why"], int(fe["t"]), int(fe["used"])], [E.E_HIT, _fp(1.2), 0], "填满：1.2 秒掉 15 生命，先手中断，一次没用上")
	t.eq(P.lines(full, E.A_PREP).size(), 0, "先手没加")
	t.eq(P.line(full, E.A_GO)["safe"], false, "这一下扣了生命：只 +12")
	t.check(_at(full, {"what": "line", "act": E.A_PREP_END}) < _at(full, {"what": "fire", "side": 0, "key": "a"}), "先手先断、后出手")
	t.eq(int(hide["my_hp"]) - int(full["my_hp"]), _fp(15.0), "两场只差被挡下的那 15")

	var e29 := P.play("a2_edge_29")
	var e30 := P.play("a2_edge_30")
	var late := P.play("a2_timeout")
	t.eq([P.line(e29, E.A_HIT)["by"], int(P.line(e29, E.A_HIT)["bonus"]), int(e29["first"]["a"])], [E.BY_HIT, 20, _fp(2.9)], "2.9 秒挨打：等到了，+20")
	t.eq([P.line(e30, E.A_HIT)["by"], int(P.line(e30, E.A_HIT)["bonus"]), int(e30["first"]["a"])], [E.BY_TIME, 12, _fp(3.0)], "敌方恰好 3 秒出手：本方同刻先到点，算超时 +12")
	t.check(P.line(e30, E.A_GO).is_empty(), "超时那一下之后的敌方首击不再触发")
	t.check(_at(e30, {"what": "fire", "side": 0, "key": "a"}) < _at(e30, {"what": "fire", "side": 1, "key": "e1"}), "3 秒同刻：本方先出手")
	t.eq([P.line(late, E.A_HIT)["by"], int(P.line(late, E.A_HIT)["bonus"]), int(late["first"]["a"])], [E.BY_TIME, 12, _fp(3.0)], "3 秒没等到：超时发动，只 +12")
	t.eq(_raws(late, "a")[0], _fp(32.0), "超时那一下也是第一次自主命中：17 + 12 + 3")
	t.eq(_raws(late, "a")[1], _fp(23.0), "第二下先手 +6")


static func run_a2_more(t: TestCase) -> void:
	t.begin("P07-L2-03 · A2 续：持续伤、多段、同刻两击之间与之后、追加、缺耐与恢复、治疗不重开、命中被取消退回")
	var dot := P.play("a2_dot")
	var de := P.line(dot, E.A_PREP_END)
	t.eq(String(de["why"]), E.E_DOT, "流血掉血：先手中断（持续伤害）")
	t.eq(_raws(dot, "a")[0], _fp(40.0), "1.5 秒斧击被挡、流血上身，棍棒 +20 +3")
	t.check(int(de["t"]) > _fp(1.5) and int(de["t"]) < int(_fires(dot, "a")[1]), "流血在棍棒第二下之前扣血")
	t.eq(_raws(dot, "a")[1], _fp(17.0), "第二下不再加")

	var multi := P.play("a2_multi")
	var mg := P.line(multi, E.A_GO)
	t.eq([mg["safe"], int(mg["amount"])], [true, 0], "两段攻击按第一段判：首段全挡")
	var me := P.line(multi, E.A_PREP_END)
	t.eq([me["why"], int(me["t"]), int(me["amount"])], [E.E_HIT, _fp(1.2), _fp(15.0)], "第二段扣了 15：同一刻先手已断")
	t.eq(_raws(multi, "a")[0], _fp(37.0), "假退 +20，先手不加（首段全挡不等于整刻免伤）")
	t.check(_at(multi, {"what": "line", "act": E.A_PREP_END}) < _at(multi, {"what": "fire", "side": 0, "key": "a"}), "两段都结算完才出手")

	var between := P.play("a2_between")
	var ref := P.play("a2_between_ref")
	var c := _at(between, {"what": "fire", "side": 0, "key": "a"})
	t.check(_at(between, {"what": "hit", "side": 1, "key": "e1"}) < c and c < _at(between, {"what": "hit", "side": 1, "key": "e2"}), "同刻两击之间：棍棒出手")
	t.eq(_raws(between, "a")[0], _fp(40.0), "两击之间那一下：+20 +3")
	var be := P.line(between, E.A_PREP_END)
	t.eq([be["why"], int(be["t"])], [E.E_HIT, _fp(1.2)], "同刻第二击扣血：先手断在这一刻")
	t.eq(_raws(between, "b")[0], _fp(8.0), "之后 1.5 秒的第二件：不加")
	t.eq(_raws(ref, "b")[0], _fp(14.0), "对照（没有第二击）：第二件拿先手第二下 +6")

	var extra := P.play("a2_extra")
	t.eq(_fires(extra, "a", "extra"), [_fp(0.5)], "0.5 秒追加了一下")
	t.eq(_raws(extra, "a")[0], _fp(17.0), "追加那一下不加，也不占先手")
	t.eq(int(extra["first"]["a"]), _fp(1.2), "暂缓照旧：自主首动仍等敌方首击")
	t.eq(_raws(extra, "a")[1], _fp(40.0), "放出的那一下 +20 +3（先手仍是第一下）")

	var short := P.play("a2_short")
	var sf := P.line(short, E.A_FAIL)
	t.eq([sf.get("why"), sf.get("short"), sf.get("by"), int(sf.get("t", -1))], [E.F_SHORT, "stamina", E.BY_HIT, _fp(1.2)], "放出那一下耐力不够：原失败，写缺耐力")
	t.eq(int(sf.get("ready_at", -1)), _fp(3.6), "冷却从这次尝试算起")
	t.eq(P.lines(short, E.A_HIT).size(), 0, "没有补加伤")
	t.check(not _fires(short, "a").is_empty() and _raws(short, "a")[0] == _fp(17.0), "耐力回来后照常出手，不带加伤")
	t.eq(int(P.line(short, E.A_PREP)["bonus"]), 3, "那之前先打中的第二件拿先手 +3")

	var heal := P.play("a2_heal")
	t.check(_at(heal, {"what": "heal", "t": _fp(1.5)}) >= 0, "1.5 秒回了 30")
	t.eq(P.lines(heal, E.A_PREP).size(), 0, "治疗不重开先手")
	t.eq(_raws(heal, "a").slice(0, 2), [_fp(29.0), _fp(17.0)], "+12 后照常")

	var undo := P.play("a2_between_ref", P.SEED, {"immune": true})
	var u := P.line(undo, E.A_UNDO)
	t.eq([int(u["prep"]), int(u["feint"])], [3, 20], "放出的那一下被对方整下取消：先手 +3 与假退 +20 一起退回")
	t.eq(int(P.hits_of(undo, "a")[0]["amount"]), 0, "那一下没打着")
	t.eq(_raws(undo, "b")[0], _fp(11.0), "先手次数退回：第二件拿到的是第一下 +3")
	t.eq(P.lines(undo, E.A_HIT).size(), 1, "假退只放一次，不再补")

	var segs := P.play("a2_between_ref", P.SEED, {"b": {"dmg": 8.0, "cd": 1.5, "cost": 5.0, "segs": 2}})
	t.eq(_raws(segs, "b").slice(0, 2), [_fp(14.0), _fp(8.0)], "自己的两段武器：先手 +6 只加第一段")
	t.eq(P.lines(segs, E.A_PREP).size(), 2, "两段只算一次命中（棍棒一次、第二件一次）")

	var selfhit := P.play("a2_hide", P.SEED, {"self_hit": 0.5})
	var se := P.line(selfhit, E.A_PREP_END)
	t.eq([se.get("why"), int(se.get("t", -1)), int(se.get("src_side", -9))], [E.E_HIT, _fp(0.5), 0], "自己打自己掉了血：先手也断")
	var sg := P.line(selfhit, E.A_GO)
	t.eq([int(sg.get("t", -1)), sg.get("safe")], [_fp(1.2), true], "自己那一下不算敌方攻击：仍等到 1.2 秒")
	t.eq(_raws(selfhit, "a")[0], _fp(37.0), "+20，不再 +3")


static func run_marks(t: TestCase) -> void:
	t.begin("P07-L2-03 · 暗记：首次步行抵达非战普通点给相邻已知未访问的普通战点标方向，最多两向；绕回、未揭示、交界、换点、猎手、核心、搜索、换章")
	var direct := P.route("r_direct")
	t.eq([int(direct["fight"]["plan"]["marks"]), int(direct["fight"]["foe_max"])], [0, _fp(140.0)], "直走：没有记号，剩 140")
	var sides := P.route("r_sides")
	var s0: Dictionary = (sides["steps"] as Array)[0]
	t.eq(s0["added"], [[P.B, P.L], [P.U, P.L]], "到 L：B 和 U 各得 L 方向一记")
	t.check((s0["skipped"] as Array).has([P.E, String(O.M_NOT_BATTLE)]), "精英不标")
	t.eq(String((sides["steps"] as Array)[1]["why"]), String(O.M_STRUCTURE), "回出生点：结构点不标")
	var s2: Dictionary = (sides["steps"] as Array)[2]
	t.check((s2["skipped"] as Array).has([P.V, String(O.M_VISITED)]) and (s2["skipped"] as Array).has([P.C, String(O.M_NOT_BATTLE)]), "到 R：访问过的战点、核心不标")
	t.eq(O.from_of(sides["marks"], P.U), [P.L, P.R], "U 记两向")
	var sf: Dictionary = sides["fight"]
	t.eq([int(sf["plan"]["marks"]), int(sf["plan"]["pct"]), int(sf["foe_max"])], [2, 40, _fp(120.0)], "绕两侧：40%，剩 120")
	t.eq([int(sf["enter"]["used"]), int(sf["marks_left"])], [2, 0], "进场偷袭：两记结算一次后清除")
	var rush := P.route("r_sides_rush")
	t.eq([int(rush["fight"]["plan"]["pct"]), int(rush["fight"]["foe_max"]), int(rush["fight"]["first"]["a"])], [30, _fp(140.0), _fp(0.9)], "绕两侧再抢先：30%，剩 140，首动 0.9")
	var back := P.route("r_back")
	t.eq(String((back["steps"] as Array)[2]["why"]), String(O.M_SEEN), "折返 L：不刷新")
	t.eq([int(back["fight"]["plan"]["marks"]), int(back["fight"]["foe_max"])], [1, _fp(130.0)], "绕回只算一记：35%，剩 130")
	var reveal := P.route("r_reveal")
	var r0: Dictionary = (reveal["steps"] as Array)[0]
	t.check((r0["skipped"] as Array).has([P.U, String(O.M_UNKNOWN)]), "到 L 时 U 没揭示：不标")
	t.eq((r0["view"] as Array).map(func(v: Dictionary) -> int: return int(v["at"])), [P.B], "地图也不显示 U")
	t.eq(O.from_of(reveal["marks"], P.U), [P.R], "揭示后到 R：只有 R 方向，不追认 L")
	var junction := P.route("r_junction")
	t.eq(String((junction["steps"] as Array)[0]["why"]), String(O.M_STRUCTURE), "交界（岔路）不标")
	t.eq(int(junction["fight"]["foe_max"]), _fp(140.0), "经岔路进场：剩 140")
	var type := P.route("r_type")
	t.eq(type["cleared"], [[P.B, O.CLR_TYPE]], "B 换成别的类型：清除")
	var enemy := P.route("r_enemy")
	t.eq(enemy["cleared"], [[P.B, O.CLR_ENEMY]], "B 换了敌人：清除")
	t.eq([int(enemy["fight"]["plan"]["marks"]), int(enemy["fight"]["foe_max"])], [0, _fp(140.0)], "换敌人后偷袭：不吃旧记号")
	var feint := P.route("r_no_ambush")
	t.eq([int(feint["fight"]["enter"]["used"]), int(feint["fight"]["enter"]["cleared"]), int(feint["fight"]["marks_left"])], [0, 2, 0], "进场没偷袭（假退）：两记清除")
	t.eq(int(feint["fight"]["foe_max"]), _fp(200.0), "没偷袭：敌人满血")
	var hunter := P.route("r_hunter")
	t.eq(hunter["fight"]["hunter"], {"used": 0, "cleared": 0}, "猎手先追上：猎手那一战不吃也不清")
	t.eq([int(hunter["fight"]["enter"]["used"]), int(hunter["fight"]["foe_max"])], [2, _fp(120.0)], "之后 B 自己那一战照用两记")
	var core := P.route("r_core")
	t.eq([String(core["fight"]["kind"]), int(core["fight"]["plan"]["marks"]), int(core["fight"]["foe_max"])], [O.F_CORE, 0, _fp(140.0)], "核心偷袭：不吃暗记")
	var search := P.route("r_search")
	t.eq([String(search["fight"]["kind"]), int(search["fight"]["plan"]["marks"])], [O.F_SEARCH, 0], "搜索遭遇：不吃暗记")
	t.eq(O.count_on(search["marks"], P.B), 1, "B 的记号留着")
	var chapter := P.route("r_chapter")
	t.eq([int((chapter["steps"] as Array)[2]["chapter_cleared"]), (chapter["view"] as Array).size()], [2, 0], "换章：全部清除")
	# directions: at most two; a third point only reports full; not walking does not mark
	var g := MapGraph.new()
	for i in 5:
		var n := MapNode.new()
		n.id = i
		n.type = &"battle" if i == 0 else &"event"
		if i == 0:
			n.content = {"enemy": "x"}
		g.add_node(n)
	for i in range(1, 5):
		g.connect_nodes(0, i)
	var st := O.marks_new("c")
	var known := func(_id: int) -> bool: return true
	O.on_arrive(st, g, 1, &"step", known)
	O.on_arrive(st, g, 2, &"step", known)
	var third := O.on_arrive(st, g, 3, &"step", known)
	t.eq(third["skipped"], [[0, String(O.M_FULL)]], "第三个方向：已满两向")
	t.eq(O.count_on(st, 0), 2, "最多两记")
	t.eq(String(O.on_arrive(st, g, 4, &"relocate", known)["why"]), String(O.M_NOT_WALK), "被事件挪过去不算步行")
	t.eq(O.view(st)[0], {"at": 0, "from": [1, 2], "pct": 40, "rush_pct": 30}, "地图显示两向和预计削血")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-L2-03 · 隔离：演练跑完，物品编号计数器、全局随机流、user:// 都不变；同一场打两次一样；真实定义不被借样改动")
	var uid0 := ItemInstance._next_uid
	var files := _user_files()
	seed(4242)
	var r0 := randi()
	seed(4242)
	for scene in P.SCENES:
		P.play(scene)
	for rid in P.ROUTE_IDS:
		P.route(rid)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	t.eq(_user_files(), files, "user:// 下文件不变")
	var a := P.play("a2_between")
	var b := P.play("a2_between")
	t.eq(JSON.stringify(a), JSON.stringify(b), "同一场打两次一样（可重放）")
	t.eq(int(P.items().get_def(P.BORROW).combat.base_stats["damage"]), 8, "借样后短剑定义照旧 8")
	t.eq(float((P.items().get_def(P.BORROW).combat.rules[0].cadence as CooldownCadence).seconds), 1.0, "短剑冷却照旧 1 秒")
	t.eq(P.items().get_def(P.BORROW).combat.rules[0].effects.size(), 1, "短剑效果没被多段借样改动")
	var mine := P.me("a1_plain", {})
	var them := P.foe("a1_plain")
	t.check(not (mine["uids"] as Dictionary).values().has((them["uids"] as Dictionary).get("e1", -1)), "双方物品编号不重")
