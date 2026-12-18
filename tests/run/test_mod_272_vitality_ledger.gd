## MOD-272：跨场体力上限与实际增减（真 Vitality；真 RunState 的休息点与直接改动；存读不重放）。
extends RefCounted

const Q := preload("res://core/run/mod_272/mod272_vitality_ledger.gd")
const B := preload("res://tests/run/test_blessed_fusion_312.gd")


static func cut(r: Dictionary, keys: Array) -> Array:
	return keys.map(func(k): return r[k])


static func run_spend_restore(t: TestCase) -> void:
	t.begin("MOD-272 · 只剩一点超扣、扣到 0 再扣、满值休息：请求值和实际值分列，没动就不发信号")
	var v := Vitality.new(5, 1)
	var got: Array = []
	v.changed.connect(func(c: int, m: int, d: int, r: StringName): got.append([c, m, d, String(r)]))
	var l := Q.attach(v)
	t.eq(l.spend(3, &"battle_lost"), 1, "实扣 1（照原返回）")
	t.eq(cut(l.rows[0], ["op", "requested", "actual", "before", "after", "depleted", "signal", "signal_delta"]),
		[Q.OP_SPEND, -3, -1, 1, 0, true, true, -1], "要扣 3、实扣 1、耗尽")
	t.eq(l.spend(1, &"flee"), 0, "空了再扣：实扣 0")
	t.eq(cut(l.rows[1], ["requested", "actual", "signal", "depleted"]), [-1, 0, false, true], "请求过、没动、没发信号")
	l.restore(5, &"rest")
	t.eq(cut(l.rows[2], ["requested", "actual", "after", "depleted"]), [5, 5, 5, false], "休息：要回 5、回满 5")
	t.eq(l.restore(2, &"rest"), 0, "满值再休息：实回 0")
	t.eq(cut(l.rows[3], ["requested", "actual", "signal"]), [2, 0, false], "满值：请求 2、实 0、不发")
	t.eq([l.signals, got.size()], [2, 2], "原信号 2 次 = 账上看到 2 次")
	t.eq(got, [[0, 5, -1, "battle_lost"], [5, 5, 5, "rest"]], "原信号照旧：实际差额")
	l.detach()


static func run_max(t: TestCase) -> void:
	t.begin("MOD-272 · 上限下调截断、空格扩容（当前不涨、照发差额 0）、补满扩容、上限不变不发、零上限")
	var v := Vitality.new(5, 4)
	var l := Q.attach(v)
	l.set_max(3, &"curse")
	t.eq(cut(l.rows[0], ["max_before", "max_after", "before", "after", "truncated", "filled", "empty_added", "signal_delta"]),
		[5, 3, 4, 3, 1, 0, 0, -1], "5 → 3：截掉 1")
	l.set_max(5, &"level_card", false)
	t.eq(cut(l.rows[1], ["max_after", "after", "filled", "empty_added", "signal", "signal_delta"]), [5, 3, 0, 2, true, 0], "只添 2 个空格：当前不涨，照发（差额 0）")
	l.set_max(7, &"level_card", true)
	t.eq(cut(l.rows[2], ["max_after", "after", "filled", "empty_added"]), [7, 5, 2, 0], "补满扩容：当前同量涨 2")
	l.set_max(7, &"same")
	t.eq(cut(l.rows[3], ["signal", "actual", "max_after"]), [false, 0, 7], "上限不变：不发")
	t.eq(l.signals, 3, "三次发了信号")
	var z := Vitality.new(0)
	var lz := Q.attach(z)
	t.eq([lz.spend(1), lz.restore(1)], [0, 0], "零上限：扣、回都是 0")
	t.check(not bool(lz.rows[0]["signal"]) and not bool(lz.rows[1]["signal"]) and bool(lz.rows[0]["depleted"]), "不发信号，耗尽")
	lz.set_max(2, &"grow", true)
	t.eq(cut(lz.rows[2], ["max_before", "max_after", "after", "filled", "signal"]), [0, 2, 2, 2, true], "零上限扩到 2：补满 2")
	lz.detach()


static func run_others_and_rebind(t: TestCase) -> void:
	t.begin("MOD-272 · 别的调用方直接动：只凭信号记一行（请求值未知）；换局解绑；读档不发信号、账读回不重放")
	var v := Vitality.new(5, 5)
	var l := Q.attach(v)
	v.spend(2, &"smite")
	v.set_max(6, &"level_card", false)
	t.eq(cut(l.rows[0], ["op", "requested", "actual", "before", "after"]), [Q.OP_SIGNAL, null, -2, 5, 3], "直接扣：只有实际值")
	t.eq(cut(l.rows[1], ["op", "max_before", "max_after", "empty_added"]), [Q.OP_SIGNAL, 5, 6, 1], "直接加空格：前值按记下的上限算")
	var saved := v.to_dict()
	var back := Vitality.from_dict(saved)
	var got: Array = []
	back.changed.connect(func(c: int, _m: int, d: int, _r: StringName): got.append([c, d]))
	t.eq([back.current, back.maximum, got.size()], [3, 6, 0], "读档：3 / 6，没发信号")
	var keep := l.to_dict()
	l.rebind(back)
	v.spend(1, &"old_run")
	t.eq(l.rows.size(), 2, "换局后旧对象再变不记")
	l.restore(1, &"rest")
	t.eq(cut(l.rows[2], ["op", "before", "after", "bound"]), [Q.OP_RESTORE, 3, 4, true], "新对象接着记")
	var re := Q.from_dict(JSON.parse_string(JSON.stringify(keep)), back)
	t.eq([re.rows.size(), int(re.signals), back.current], [2, 2, 4], "账读回：两行、信号数照旧、体力不变（不重放扣费）")
	t.check(re.rows.all(func(r): return bool(r["restored"])), "读回的行标了读回")
	re.spend(1, &"battle_lost")
	t.eq([re.rows.size(), back.current, re.rows.back()["actual"]], [3, 3, -1], "读回后继续记")
	t.eq(cut(l.rows.back(), ["op", "actual"]), [Q.OP_SIGNAL, -1], "同一对象上另一本账发起的：这本只凭信号记")
	l.detach()
	re.detach()
	v.spend(1)
	back.spend(1)
	t.eq([l.rows.size(), re.rows.size()], [4, 3], "都解开后不再记")


static func run_real_run(t: TestCase) -> void:
	t.begin("MOD-272 · 真局：真休息点满值时回 0、扣过后回到满；战败扣费仍由原路扣、原调用方判耗尽")
	var s := B._run()
	var l := Q.attach(s.vitality)
	var rest: MapNode = null
	for id in s.map.node_ids():
		if s.map.get_node(id).type == &"rest":
			rest = s.map.get_node(id)
			break
	t.check(rest != null, "图上有休息点")
	if rest == null:
		return
	var full := s.vitality.maximum
	s.events._proceed(rest, &"rest")
	t.eq(l.rows.size(), 0, "满值休息：原路回 0、不发信号、账上没有行")
	l.spend(full - 1, &"battle_lost")
	rest.content.erase("used_rest")
	s.events._proceed(rest, &"rest")
	var last: Dictionary = l.rows.back()
	t.eq(cut(last, ["op", "reason", "before"]), [Q.OP_SIGNAL, "rest", 1], "原休息路：只凭信号记")
	t.eq(last["after"], mini(full, 1 + s.node_rules.rest_restore + s.buff_context().rest_bonus), "回到 1 + 休息量（封顶）")
	l.spend(99, &"battle_lost")
	t.eq(cut(l.rows.back(), ["requested", "actual", "depleted"]), [-99, -int(last["after"]), true], "超扣到 0：耗尽，原调用方用 is_depleted 判")
	t.check(s.vitality.is_depleted(), "原对象也耗尽")
	l.detach()
