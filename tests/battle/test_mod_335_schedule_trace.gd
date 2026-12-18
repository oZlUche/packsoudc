## MOD-335：同刻排程与失效规则的实际出手 —— 空堆、逆序入堆、同刻多条、效果恰好到期、移除后再加同名效果、先出手致死；
## 逐项比所属实例、出手事件与下一时刻，分开失效、触发失败和结局截断；跟踪开着和 BattleSim 原样跑同种子事件和胜方相同
extends RefCounted

const ES := preload("res://tests/battle/test_effect_system.gd")
const TR := preload("res://tests/battle/test_battle_trace.gd")
const M := preload("res://core/battle/mod_335/mod335_schedule_trace.gd")


static func _sec(v: float) -> int:
	return StatMath.from_float(v)


static func _weapon(uid: int, dmg: float, cd: float, costs: Array = []) -> CompiledItem:
	return ES._compiled(uid, "w%d" % uid, {}, [ES._rule(OnSchedule.new(), ES._cooldown(cd), [ES._damage(dmg)], costs)])


static func _rng(s: int = 335) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## 自己身上的周期 buff：每 [param cd] 秒扣自己 1 点；[param dur] = 0 就不到期
static func _dot(id: String, cd: float, dur: float) -> BuffDef:
	var d := BuffDef.new()
	d.id = StringName(id)
	d.duration_sec = dur
	d.stackable = dur <= 0.0     # 可叠层的永远不到期
	d.rules = [ES._rule(OnSchedule.new(), ES._cooldown(cd), [ES._self_damage(1.0)])] as Array[AbilityRule]
	return d


## 用跟踪版一刻一刻推到 [param t] 秒（和 test_effect_system._advance_to 一样，只是走 Mod335 的那一刻）
static func _advance(ctx: BattleContext, t: float, rows: Array[Dictionary]) -> void:
	if ctx.trace == null:
		ctx.trace = BattleTrace.new()
	var limit := _sec(t)
	while ctx.now < limit:
		var next := BattleSim._next_instant(ctx)
		if next < 0 or next > limit:
			break
		ctx.now = maxi(ctx.now, next)
		M.resolve_instant(ctx, rows)
	ctx.now = maxi(ctx.now, limit)


static func _of(rows: Array[Dictionary], key: String, value: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in rows:
		if r[key] == value:
			out.append(r)
	return out


static func run_heap(t: TestCase) -> void:
	t.begin("MOD-335 · 堆序：空堆、逆序入堆、同刻按次序键")
	var h := ScheduleHeap.new()
	t.eq([h.peek_time(), h.pop(), M.pop_order([])], [-1, [], []], "空堆：顶是 -1、弹出空、什么都不出")
	var pairs := [[300, 2], [200, 100001], [200, 1], [200, 100000], [100, 5], [200, 0]]
	var want := [[100, 5], [200, 0], [200, 1], [200, 100000], [200, 100001], [300, 2]]
	t.eq(M.pop_order(pairs), want, "乱序入堆：先比时刻，同刻 side 0 在前、各方按登记序")
	var rev := pairs.duplicate()
	rev.reverse()
	t.eq(M.pop_order(rev), want, "逆序入堆：弹出顺序和入堆历史无关")


static func run_same_instant(t: TestCase) -> void:
	t.begin("MOD-335 · 同刻多条：双方各两件同冷却，逐条比所属、次序、出手事件与下一时刻")
	var a := ES._spec(1000.0, [_weapon(1, 1.0, 1.0), _weapon(2, 1.0, 1.0)])
	var b := ES._spec(1000.0, [_weapon(11, 1.0, 1.0), _weapon(12, 1.0, 1.0)])
	var out := M.run(a, b, _rng(), 3.5)
	var rows: Array[Dictionary] = out["rows"]
	var first := int(rows[0]["t"]) if not rows.is_empty() else -1
	var at := _of(rows, "t", first)
	t.eq(at.map(func(r: Dictionary) -> int: return int(r["order"])), [0, 1, 100000, 100001], "同一刻四条：side 0 两条在前，各方按登记序")
	t.eq(at.map(func(r: Dictionary) -> Array: return [r["side"], r["key_side"], r["uid"]]), [[0, 0, 1], [0, 0, 2], [1, 1, 11], [1, 1, 12]], "所属一方 = 次序键里的那一方，来源物品对得上")
	t.check(at.all(func(r: Dictionary) -> bool: return r["kind"] == M.FIRED and r["item_fired"] and int(r["next"]) == first + _sec(1.0)), "四条都出手、发出手事件、下一次排在一秒后")
	t.eq(M.same_instant(rows).size(), 3, "3.5 秒里有三个同刻时刻（1、2、3 秒）")
	t.eq(M.counts(rows)[M.FIRED], 12, "一共出手 12 次")
	var plain := BattleSim.run(a, b, _rng(), 3.5)
	t.check(M.compare(out["result"], plain)["same"], "跟踪开着和 BattleSim 原样跑：同种子事件、胜方、时长一样")


static func run_kill_first(t: TestCase) -> void:
	t.begin("MOD-335 · 先出手致死：同一刻 side 0 先打死对面，对面那条到了时刻也不再出手（结局截断）")
	var a := ES._spec(100.0, [_weapon(1, 50.0, 1.0)])
	var b := ES._spec(50.0, [_weapon(11, 500.0, 1.0)])
	var out := M.run(a, b, _rng(), 5.0)
	var rows: Array[Dictionary] = out["rows"]
	var res: BattleResult = out["result"]
	t.eq(rows.map(func(r: Dictionary) -> String: return "%d:%s" % [r["order"], r["kind"]]), ["0:fired", "100000:cut"], "side 0 出手，side 1 同刻的那条截断")
	t.eq([rows[1]["reason"], rows[1]["t"], rows[1]["side"]], ["death", rows[0]["t"], 1], "截断原因是有人倒下，时刻相同，属于 side 1")
	t.eq(res.winner, 0, "side 0 赢（对面的重击没打出来）")
	t.check(M.compare(res, BattleSim.run(a, b, _rng(), 5.0))["same"], "和原样跑一致")


static func run_expire_exact(t: TestCase) -> void:
	t.begin("MOD-335 · 效果恰好到期：buff 两秒到期、规则每秒一次，第二秒那条先被到期移除，弹出时失效")
	var ctx := ES._battle(ES._spec(100.0, []), ES._spec(100.0, []))
	var me := ctx.sides[0] as CombatantRuntime
	me.apply_buff(_dot("burn_test", 1.0, 2.0), 1, ctx.now)
	var rows: Array[Dictionary] = []
	_advance(ctx, 3.0, rows)
	var mine := _of(rows, "buff", "burn_test")
	t.eq(mine.map(func(r: Dictionary) -> Array: return [r["t"], r["kind"]]), [[_sec(1.0), M.FIRED], [_sec(2.0), M.STALE]], "1 秒出手，2 秒失效（到期先于出手）")
	t.eq([mine[0]["next"], mine[0]["item_fired"], mine[1]["next"]], [_sec(2.0), false, -1], "出手后排到 2 秒；buff 规则没有来源物品、不发出手事件；失效的不再排")
	t.eq(_sec(100.0) - me.resources.current(BattleStats.RES_HP), _sec(1.0), "只扣了 1 点")


static func run_readd(t: TestCase) -> void:
	t.begin("MOD-335 · 移除后再加同名效果：旧条目失效，新实例按新时刻出手")
	var ctx := ES._battle(ES._spec(100.0, []), ES._spec(100.0, []))
	var me := ctx.sides[0] as CombatantRuntime
	var def := _dot("hex_test", 1.0, 0.0)
	me.apply_buff(def, 1, ctx.now)
	var rows: Array[Dictionary] = []
	_advance(ctx, 0.5, rows)
	var old := me.rules.filter(func(r: RuleRuntime) -> bool: return r.buff != null and r.buff.def == def)
	t.eq([M.queued_at(ctx.schedule, old[0]) if not old.is_empty() else -2], [_sec(1.0)], "旧实例排在 1 秒")
	me.remove_buff_stacks(&"hex_test", 99)
	me.apply_buff(def, 1, ctx.now)
	var fresh := me.rules.filter(func(r: RuleRuntime) -> bool: return r.buff != null and r.buff.def == def)
	t.check(not fresh.is_empty() and not old.is_empty() and fresh[0] != old[0], "再加：是一个新的规则实例")
	t.eq(M.queued_at(ctx.schedule, fresh[0]) if not fresh.is_empty() else -2, _sec(1.5), "新实例排在 1.5 秒")
	_advance(ctx, 2.0, rows)
	t.eq(_of(rows, "buff", "hex_test").map(func(r: Dictionary) -> Array: return [r["t"], r["kind"]]), [[_sec(1.0), M.STALE], [_sec(1.5), M.FIRED]], "1 秒旧条目失效，1.5 秒新实例出手")


static func run_failed(t: TestCase) -> void:
	t.begin("MOD-335 · 触发失败：每场一次的规则第二回付不起，冷却照走、照常再排")
	var once := UsesCost.new()
	var a := ES._spec(1000.0, [_weapon(1, 1.0, 1.0, [once])])
	var out := M.run(a, ES._spec(1000.0, []), _rng(), 3.5)
	var rows: Array[Dictionary] = out["rows"]
	t.eq(rows.map(func(r: Dictionary) -> Array: return [r["kind"], r["reason"], r["item_fired"]]),
		[[M.FIRED, "", true], [M.FAILED, "cost", false], [M.FAILED, "cost", false]], "第一回出手，之后付不起（原因 cost，不发出手事件）")
	t.check(rows.all(func(r: Dictionary) -> bool: return int(r["next"]) == int(r["t"]) + _sec(1.0)), "每回都排到一秒后")
	t.check(M.compare(out["result"], BattleSim.run(a, ES._spec(1000.0, []), _rng(), 3.5))["same"], "和原样跑一致")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-335 · 真实对战：毒刀长剑短剑对小刀药膏，耐力见底；跟踪开关前后同种子事件、胜方一样，逐条不变量成立")
	var db := TR._items()
	for s in [117, 335, 4242]:
		var pair := TR._pair(db)
		var out := M.run(pair[0], pair[1], _rng(s), 60.0)
		var rows: Array[Dictionary] = out["rows"]
		var cmp := M.compare(out["result"], BattleSim.run(pair[0], pair[1], _rng(s), 60.0))
		t.check(cmp["same"], "种子 %d：事件 %s、胜方 %s 一致" % [s, cmp["events"], cmp["winner"]])
		var c := M.counts(rows)
		t.check(int(c[M.FIRED]) > 0 and int(c[M.FAILED]) > 0, "种子 %d：有出手也有付不起（%s）" % [s, c])
		var bad: Array[String] = []
		for i in rows.size():
			var r := rows[i]
			if int(r["key_side"]) != int(r["side"]):
				bad.append("%d 归属" % i)
			if int(r["t"]) > int(r["now"]):
				bad.append("%d 早弹" % i)
			if r["kind"] in [M.FIRED, M.FAILED, M.SKIP] and int(r["next"]) >= 0 and int(r["next"]) <= int(r["now"]):
				bad.append("%d 下一时刻没往后" % i)
			if r["kind"] == M.FIRED and int(r["uid"]) != 0 and not r["item_fired"]:
				bad.append("%d 出手没事件" % i)
			if i > 0 and r["kind"] != M.CUT and int(rows[i - 1]["now"]) == int(r["now"]) and rows[i - 1]["kind"] != M.CUT \
					and ScheduleHeap._less([r["t"], r["order"]], [rows[i - 1]["t"], rows[i - 1]["order"]]):
				bad.append("%d 同刻倒序" % i)
		t.eq(bad, [] as Array[String], "种子 %d：%d 行逐条：归属、不早弹、再排往后、出手有事件、同刻不倒序" % [s, rows.size()])
