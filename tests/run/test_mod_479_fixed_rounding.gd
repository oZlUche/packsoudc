extends RefCounted
## MOD-479：定点乘除与末端整数的正负舍入。宿主 StatMath / StatAxes.factor 对照整数商余独立复算。

const K := preload("res://core/run/mod_479/mod479_keys.gd")
const R := preload("res://core/run/mod_479/mod479_ref.gd")
const C := preload("res://core/run/mod_479/mod479_chain.gd")


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(R.ONE, StatMath.ONE, "标度相同（十进制 1e4）")


## 零、正负同量：对称
static func run_zero_sign(t: TestCase) -> void:
	var c := C.new()
	t.eq([c.ask("mul", 0, 12345), c.ask("div", 0, 7), c.ask("to_int", 0), c.ask("from_percent", 0)], [0, 0, 0, 0], "零进零出")
	for pair in [[12345, 6789], [15000, 3], [33333, 3]]:
		var a: int = pair[0]
		var b: int = pair[1]
		t.eq([c.ask("mul", -a, b), c.ask("mul", a, -b), c.ask("mul", -a, -b)], [-c.ask("mul", a, b), -c.ask("mul", a, b), c.ask("mul", a, b)], "mul 正负同量对称 %s" % str(pair))
		t.eq([c.ask("div", -a, b), c.ask("div", a, -b), c.ask("div", -a, -b)], [-c.ask("div", a, b), -c.ask("div", a, b), c.ask("div", a, b)], "div 正负同量对称 %s" % str(pair))
	t.eq(c.first_diff(), {}, "宿主与独立复算一致（%d 行）" % c.rows.size())


## 半单位上下各一
static func run_half(t: TestCase) -> void:
	var c := C.new()
	t.eq([c.ask("to_int", 4999), c.ask("to_int", 5000), c.ask("to_int", 5001)], [0, 1, 1], "to_int 正：半单位下舍、恰半进、上进")
	t.eq([c.ask("to_int", -4999), c.ask("to_int", -5000), c.ask("to_int", -5001)], [0, -1, -1], "to_int 负：恰半远离零")
	t.eq([c.ask("mul", 4999, 1), c.ask("mul", 5000, 1), c.ask("mul", -5000, 1)], [0, 1, -1], "mul 积恰为半单位远离零")
	t.eq(c.rows.map(func(r: Dictionary) -> String: return r.way).slice(0, 3), ["down", "half", "up"], "舍入方向分列")
	t.eq(c.first_diff(), {}, "一致")


## 奇偶分母、负分母、零分母
static func run_den(t: TestCase) -> void:
	var c := C.new()
	t.eq([c.ask("div", 10000, 20000), c.ask("div", 10000, 30000)], [5000, 3333], "1/2 = 0.5、1/3 = 0.3333（奇分母余数不会恰半）")
	t.eq([c.ask("div", 10000, 80000), c.ask("div", -10000, 80000)], [1250, -1250], "可整除")
	t.eq([c.ask("div", 1, 20000), c.ask("div", -1, 20000), c.ask("div", 1, 30000)], [1, -1, 0], "偶分母商恰为半单位远离零；奇分母同量舍去")
	t.eq([c.ask("div", 10000, -3), c.ask("div", -10000, -3)], [-33333333, 33333333], "负分母：符号随两者")
	t.eq([c.ask("div", 10000, 0), c.ask("div", -10000, 0), c.ask("div", 0, 0)], [0, 0, 0], "零分母：宿主静默给 0（不分正负被除数）")
	t.eq(c.rows.slice(-3).map(func(r: Dictionary) -> String: return r.way), ["zero_den", "zero_den", "zero_den"], "独立账标零分母")
	t.eq(c.first_diff(), {}, "一致")


## from_percent：ONE × p 总能被 100 整除，偏置 ±50 不起作用
static func run_percent(t: TestCase) -> void:
	var c := C.new()
	var outs: Array = []
	for p in [-150, -25, -1, 0, 1, 25, 33, 150]:
		outs.append(c.ask("from_percent", p))
	t.eq(outs, [-15000, -2500, -100, 0, 100, 2500, 3300, 15000], "整数百分数精确转定点")
	t.eq(c.rows.map(func(r: Dictionary) -> String: return r.way).filter(func(w: String) -> bool: return w != "exact"), [], "全部无余数")
	t.eq(c.first_diff(), {}, "一致")


## 安全量级
static func run_safe(t: TestCase) -> void:
	t.check(R.safe(100_000_000 * StatMath.ONE, 100 * StatMath.ONE), "伤害一亿 × 倍率一百：在安全量级内")
	t.check(not R.safe(3_000_000_000 * StatMath.ONE, 1000 * StatMath.ONE), "三十亿 × 一千：超出（不测其结果）")


## 逐步定点与末端取整：真实连乘轴 stamina_cost（步长 97）
static func run_compound(t: TestCase) -> void:
	var pos := C.compound_table(StatAxes.STAMINA_COST, 0, 9)
	var neg := C.compound_table(StatAxes.STAMINA_COST, -7, -1)
	var first_pos: Array = pos.filter(func(r: Dictionary) -> bool: return r.d != 0)
	var first_neg: Array = neg.filter(func(r: Dictionary) -> bool: return r.d != 0)
	t.eq([first_pos[0].stacks, first_pos[0].host, first_pos[0].exact], [6, 8329, 8330], "正层首差在 6 层：逐步 8329，末端 8330")
	t.eq(first_pos.map(func(r: Dictionary) -> int: return r.stacks), [6, 7], "0..9 层只有 6、7 两层差 1")
	t.eq(first_neg.map(func(r: Dictionary) -> int: return r.stacks), [-7, -6, -5], "负层 -5..-7 差 +1（-1..-4 一致）")
	t.eq(pos.slice(0, 6).map(func(r: Dictionary) -> int: return r.host), [10000, 9700, 9409, 9127, 8853, 8587], "0..5 层宿主值")
	var worst := 0
	for r in pos + neg:
		worst = maxi(worst, absi(int((r as Dictionary).d)))
	t.eq(worst, 1, "最大偏差 1 个定点单位（0.01%）")
	t.eq([StatAxes.factor(StatAxes.STAMINA_COST, 5 - 2), StatAxes.factor(StatAxes.STAMINA_COST, 3)], [9127, 9127], "层数先相抵再算因子")
	t.eq(StatAxes.factor(StatAxes.STAMINA_COST, -6), StatMath.div(StatMath.ONE, StatAxes.factor(StatAxes.STAMINA_COST, 6)), "反向层 = 1 / 正层逐步值（误差带过去）")
	t.eq(StatMath.mul(StatAxes.factor(StatAxes.STAMINA_COST, 6), StatAxes.factor(StatAxes.STAMINA_COST, -6)), 10000, "6 层与 -6 层相乘仍回到 1.0")


## 加算百分比轴：宿主浮点路径与整数路径逐层一致
static func run_percent_axes(t: TestCase) -> void:
	var bad: Array = []
	var n := 0
	for axis in StatAxes.ORDER:
		if StatAxes.mode_of(axis) != StatAxes.Mode.PERCENT:
			continue
		for r in C.percent_table(axis, -40, 40):
			n += 1
			if (r as Dictionary).host != (r as Dictionary).own:
				bad.append([axis, r])
	t.eq(bad, [], "百分比轴 ±40 层共 %d 格一致（含钳到 0）" % n)
	t.eq([StatAxes.factor(StatAxes.ATTACK_SPEED, 3), StatAxes.factor(StatAxes.ATTACK_SPEED, -34), StatAxes.factor(StatAxes.DAMAGE_TAKEN, -20)], [10900, 0, 0], "单位值：+3 层 ×1.09；减到负钳 0；恰到 0")


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var c := C.new(raw)
		outs.append([c.ask("mul", -15000, 3), c.ask("div", 1, 20000), c.ask("to_int", -5000), c.ask("from_percent", -25)])
		t.eq(c.rows.size(), 4 if raw.is_empty() else 0, "明细 %s：%d 行" % [str(raw), c.rows.size()])
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var c := C.new()
		for a in [-15001, -15000, -4999, 0, 4999, 15000]:
			c.ask("mul", a, 3)
			c.ask("div", a, 7)
		reps.append(JSON.stringify(c.rows) + JSON.stringify(C.compound_table(StatAxes.STAMINA_COST, -7, 9)))
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
