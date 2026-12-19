extends RefCounted
## MOD-448：同步受伤前派发的内外伤害包隔离。探针规则链按计划逐层嵌套；超上限只在隔离 ctx 里构造，不改宿主常量。

const K := preload("res://core/run/mod_448/mod448_keys.gd")
const S := preload("res://core/run/mod_448/mod448_stack.gd")
const P := preload("res://core/run/mod_448/mod448_probe.gd")
const N := preload("res://core/run/mod_448/mod448_nest.gd")

const LIMIT := BattleContext.MAX_DAMAGE_DEPTH


static func _ctx(book: Array, levels: int, cancel_at: Array = []) -> BattleContext:
	var probe := P.new()
	probe.book = book
	var nest := N.new()
	nest.book = book
	nest.levels = levels
	nest.cancel_at = cancel_at
	var r := AbilityRule.new()
	r.trigger = probe
	r.cadence = Always.new()
	r.effects.assign([nest])
	var note := preload("res://core/run/mod_448/mod448_note.gd").new()
	note.book = book
	var r2 := AbilityRule.new()
	r2.trigger = note
	r2.cadence = Always.new()
	r2.effects.assign([nest])
	var it := CompiledItem.new()
	it.source_uid = 1
	it.def_id = &"m448_1"
	it.stats = StatSet.new()
	it.rules.assign([r, r2])
	var a := CombatantSpec.new()
	a.max_hp = StatMath.from_float(100.0)
	a.add(it)
	var b := CombatantSpec.new()
	b.max_hp = StatMath.from_float(100.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	return BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)


static func _round(levels: int, cancel_at: Array = []) -> Dictionary:
	var book: Array = []
	var ctx := _ctx(book, levels, cancel_at)
	var got := S.round_of(ctx, book, "p", 1, StatMath.from_float(20.0))
	got["ctx"] = ctx
	got["book"] = book
	return got


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-448 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: "no"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var got := _round(1)
	t.eq(S.detail(S.model("p", 1), got, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(S.detail(S.model("p", 1), got)["same"], true, "缺键：照常出明细")


static func _probe_queue(got: Dictionary) -> Array:
	var out: Array = []
	for r in got["rows"]:
		if r["at"] == "probe":
			out.append(r["queue"])
	return out


static func run_single(t: TestCase) -> void:
	t.begin("MOD-448 · 单层：当前包、挨打方、原值，结算后同步栈与普通队列分列")
	var g := _round(1)
	var p: DamagePacket = g["packet"]
	t.eq(g["ran"], S.model("p", 1)["ran"], "派发 1 层：同步层数 1")
	t.eq([g["rows"][0]["victim"], g["rows"][0]["raw"]], [1, StatMath.from_float(20.0)], "探针看到的当前包 = 根包（挨打方 1、原值 20）")
	t.eq([p.flat, p.cancelled, p.raw], [1000, false, StatMath.from_float(20.0)], "根包只带本层改动")
	t.eq([g["stack_after"], g["overflow"]], [0, []], "结算后同步栈为空，没有溢出标记")
	t.eq([g["queued"], g["queue_after"], g["notes"]], [1, 0, [["p", 0]]], "普通事件不在同步里处理：入队 1 条，排空时同步层数 0")


static func run_inner_cancel(t: TestCase) -> void:
	t.begin("MOD-448 · 内层取消，外层照常继续")
	var g := _round(2, [2])
	var back: Dictionary = g["back"][0]
	t.eq(g["ran"], [["p", 1], ["p.1", 2]], "两层：内层在第 2 层、挨打方换成对方")
	t.eq([g["rows"][1]["victim"], g["rows"][1]["raw"]], [0, StatMath.from_float(21.0)], "内层探针看到的是内层包（挨打方 0、原值 21）")
	t.eq([back["inner_cancelled"], back["inner_flat"]], [true, 2000], "内层包被取消，带着自己的改动")
	t.eq([back["restored"], back["depth"], back["victim"], back["raw"], back["flat"], back["cancelled"]], [true, 1, 1, StatMath.from_float(20.0), 1000, false],
		"回到外层：当前包复原为根包，挨打方、原值、改动都没被内层带走，取消也不外溢")
	var c := S.compare(S.model("p", 2), g)
	t.eq([c["same"], c["restore_bad"], c["leak"]], [true, [], []], "对照：层次一致，无复原失败、无改动外溢")
	t.eq([g["stack_after"], g["queued"], g["queue_after"]], [0, 2, 0], "结算后同步栈空；两层各入队 1 条普通事件，排空后清零")


static func run_limit(t: TestCase) -> void:
	t.begin("MOD-448 · 恰到上限 %d 层 / 多一层（只在隔离 ctx 构造）" % LIMIT)
	var at := _round(LIMIT)
	t.eq([at["ran"], at["overflow"]], [S.model("p", LIMIT)["ran"], []], "恰到上限：%d 层都派发，没有溢出" % LIMIT)
	t.eq(_probe_queue(at), [0, 1, 2, 3], "同步嵌套时普通队列只增不处理：第 n 层探针看到 n-1 条待处理")
	var c := S.compare(S.model("p", LIMIT), at)
	t.eq([c["same"], c["restore_bad"], c["leak"]], [true, [], []], "每一层回来都复原，没有改动外溢")
	var over := _round(LIMIT + 1)
	var m := S.model("p", LIMIT + 1)
	t.eq([over["ran"], m["blocked"]], [m["ran"], "p.1.1.1.1"], "多一层：第 5 层的包被拦下")
	t.eq(S.compare(m, over)["blocked_ran"], false, "被拦的包没有派发到任何受伤前效果")
	t.eq(over["overflow"], [LIMIT], "回放日志记 1 条受伤前溢出（上限 %d）；同时有 1 条宿主告警（预期，单列）" % LIMIT)
	var deep: Dictionary = over["back"][0]
	t.eq([deep["tag"], deep["inner_flat"], deep["restored"], deep["depth"]], ["p.1.1.1", 0, true, LIMIT], "第 4 层发出的内层包没被任何效果碰过，第 4 层照常复原")
	t.eq([over["stack_after"], over["queued"], over["queue_after"]], [0, LIMIT, 0], "溢出后同步栈照样清空，普通队列照常排空")


static func run_after(t: TestCase) -> void:
	t.begin("MOD-448 · 溢出之后再来一个包：层数从 1 重新计")
	var book: Array = []
	var ctx := _ctx(book, LIMIT + 1)
	var first := S.round_of(ctx, book, "p", 1, StatMath.from_float(20.0))
	var second := S.round_of(ctx, book, "q", 0, StatMath.from_float(30.0))
	t.eq(first["overflow"], [LIMIT], "第一个包溢出一次")
	t.eq(second["ran"], S.model("q", LIMIT + 1)["ran"], "第二个包从第 1 层起，同样嵌到上限")
	t.eq([second["rows"][0]["victim"], second["rows"][0]["raw"], second["rows"][0]["depth"]], [0, StatMath.from_float(30.0), 1], "第二个包的当前包、挨打方、原值都是自己的")
	t.eq([second["overflow"], S.overflows(ctx)], [[LIMIT], [LIMIT, LIMIT]], "第二个包自己再溢出一次，全场共 2 条，不受上一个残留影响")
	t.eq([second["stack_after"], (second["packet"] as DamagePacket).flat], [0, 1000], "结算后同步栈空，根包只带本层改动")
