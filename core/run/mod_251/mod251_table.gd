## MOD-251 出手时间表：挂旁听打一场（[method fight]），按装备实例和时刻查（[method of_item] / [method at]），对账（[method check]）。
class_name Mod251Table
extends RefCounted


## 用原 BattleSim.run_context 打一场；开着且原 trace 为空时挂旁听。返回 {result, tap（关 = null）, first（开战排定）}
static func fight(ctx: BattleContext, sec: float, cfg: Mod251Config = null) -> Dictionary:
	var first := Mod251Clock.first_schedule(ctx)
	var tap: Mod251Tap = null
	if (cfg == null or cfg.why() == "") and ctx.trace == null:
		tap = Mod251Tap.attach(ctx)
	var res := BattleSim.run_context(ctx, sec)
	return {"result": res, "tap": tap, "first": first}


static func of_item(tap: Mod251Tap, side: int, uid: int) -> Array:
	return tap.rows.filter(func(r: Dictionary) -> bool: return int(r["side"]) == side and int(r["uid"]) == uid)


## 某时刻（定点）这一方的尝试
static func at(tap: Mod251Tap, side: int, t: int) -> Array:
	return tap.rows.filter(func(r: Dictionary) -> bool: return int(r["side"]) == side and int(r["at"]) == t)


## 对账（按一件装备的行，时间顺序）：每次尝试都在原排定时刻（不提前、不补打）；下次就绪 = 此刻 + 此刻一轮（受寒时 × (1 + 减半前层数 × 每层%)）；
## 跳过也重新排期；冷却不低于下限
static func check(rows: Array, chill_per_stack: float = 0.0) -> Array:
	var bad: Array = []
	for r in rows:
		var tag := "%d:%d@%d" % [int(r["uid"]), int(r["order"]), int(r["at"])]
		if int(r["due"]) >= 0 and int(r["at"]) != int(r["due"]):
			bad.append(tag + " not_at_due")
		if int(r["ready_at"]) < 0:
			bad.append(tag + " not_rescheduled")
			continue
		var want := int(r["period"])
		if bool(r["halved"]) and int(r["chill_before"]) > 0:
			want = maxi(CooldownCadence.MIN_PERIOD, StatMath.mul(want, StatMath.ONE + StatMath.from_float(int(r["chill_before"]) * chill_per_stack / 100.0)))
		if int(r["gap"]) != want:
			bad.append(tag + " gap %d != %d" % [int(r["gap"]), want])
		if int(r["gap"]) < CooldownCadence.MIN_PERIOD:
			bad.append(tag + " below_min")
	for i in range(1, rows.size()):
		if int(rows[i]["at"]) == int(rows[i - 1]["at"]) and int(rows[i]["order"]) == int(rows[i - 1]["order"]) and int(rows[i]["uid"]) == int(rows[i - 1]["uid"]):
			bad.append("%d@%d double" % [int(rows[i]["uid"]), int(rows[i]["at"])])
	return bad
