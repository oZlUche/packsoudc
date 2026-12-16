## QA-Nature-Graft（修复线）：对手完全不吃【枯萎】时，接枝不转、不占这一战的机会、新生原样留下；
## 不给枯萎点、层数、记点、凋零或收割（裁定 2026-12-16 第 5 条）；免疫解除后下一笔照常转；同一原因只提示一次
extends RefCounted

const P := preload("res://core/run/faith/p07_nature_graft_practice.gd")
const C := preload("res://core/run/faith/p07_nature_graft.gd")
const E := preload("res://core/run/faith/p07_nature_graft_effect.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


## 到点就撤掉对手对【枯萎】的免疫（只给测试用）
class Lift extends CombatEffect:
	func apply(ctx: RuleContext) -> void:
		ctx.owner.immune_buffs.erase(NatureCycle.WITHER)


## [param scene] 的一场，对手免疫【枯萎】、[param lift_at] 秒撤掉（< 0 = 不撤）：与 [method P07NatureGraftPractice.run] 同样的表
static func _fight(scene: String, mode: String, tune: Dictionary, lift_at: float) -> Dictionary:
	var mine := P.me(scene, mode, tune)
	var foe := P.foe_spec(scene, tune)
	if lift_at >= 0.0:
		foe.set_rules.append(P._once(lift_at, Lift.new()))
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var res := BattleSim.run(mine["spec"] as CombatantSpec, foe, rng, P.SECONDS)
	var lines := C.lines_of(res.log)
	return {"lines": lines, "account": C.account(lines), "renewal": C.stacks_of(res.log, 0, NatureCycle.RENEWAL),
		"wither": C.stacks_of(res.log, 1, NatureCycle.WITHER), "end": res.duration}


## 最后的层数（[[t, delta, stacks], ...]；空 = 0）
static func _last(rows: Array) -> int:
	return int((rows.back() as Array)[2]) if not rows.is_empty() else 0


static func _acts(lines: Array, act: String) -> Array:
	return lines.filter(func(l: Dictionary) -> bool: return String(l.get("act", "")) == act)


static func run_check(t: TestCase) -> void:
	t.begin("QA-Nature-Graft · 判定：对手完全不吃【枯萎】才算免疫")
	var spec := P.foe_spec("a2_immune")
	var rt := CombatantRuntime.from_spec(spec, 1)
	t.check(C.immune_to_wither(rt), "名单里有【枯萎】：免疫")
	rt.immune_buffs.erase(NatureCycle.WITHER)
	t.check(not C.immune_to_wither(rt), "撤掉：不免疫")
	t.check(not C.immune_to_wither(null), "没有对手：不算免疫（另按「不在场」处理）")
	var plain := CombatantRuntime.from_spec(P.foe_spec("a2_twice"), 1)
	t.check(not C.immune_to_wither(plain), "普通对手：不免疫")


static func run_immune(t: TestCase) -> void:
	t.begin("QA-Nature-Graft · 完全免疫：新生原样留下，不转、不占机会，凋零和收割与不接枝一样")
	var im := P.play("a2_immune")
	var g: Dictionary = im["graft"]
	var sk := P.line(g, E.A_SKIP)
	t.eq([String(sk.get("why", "")), int(sk.get("n", 0))], [C.G_IMMUNE, 10], "1 秒实回 10：10 层不转，写明对手不吃")
	t.eq(g["renewal"], im["base"]["renewal"], "新生与不接枝时一样（10 层，不剩 5）")
	t.eq([P.lines(g, E.A_GRAFT).size(), P.lines(g, E.A_FOUND).size(), P.lines(g, E.A_NOT_TAKEN).size()], [0, 0, 0], "没有转出、没有发现、也不写没落下")
	t.eq(String(g["account"]["end"].get("why", "")), C.E_IMMUNE, "收尾：对手不吃")
	t.eq(g["sig"], im["base"]["sig"], "受伤、出手、回血、状态与结束和不接枝逐行一样")
	var tune := {"cards": {"decay": 1, "reap": 1}}
	var dr := P.play("a2_immune", P.SEED, tune)
	t.check(P.nature_in(P.nature_rule(tune["cards"])).decay_percent > 0.0 and P.nature_in(P.nature_rule(tune["cards"])).harvest_at > 0.0, "布置：带凋零与收割")
	t.eq(String(P.line(dr["graft"], E.A_SKIP).get("why", "")), C.G_IMMUNE, "带凋零与收割：照样不转")
	t.eq(dr["graft"]["sig"], dr["base"]["sig"], "凋零扣的生命上限、收割与不接枝一样（不多给枯萎点）")
	t.eq(dr["graft"]["harvest_stacks"], dr["base"]["harvest_stacks"], "收割层数一样")
	var tw := P.play("a2_twice", P.SEED, {"immune": true})
	var skips: Array = _acts(tw["graft"]["lines"], E.A_SKIP)
	t.eq(skips.size(), 1, "两笔都够两层、对手一直不吃：只提示一次")
	t.eq(tw["graft"]["renewal"], tw["base"]["renewal"], "两笔新生都原样留下")
	t.eq(String(tw["graft"]["account"]["end"].get("why", "")), C.E_IMMUNE, "收尾：对手不吃")


static func run_lifted(t: TestCase) -> void:
	t.begin("QA-Nature-Graft · 免疫解除后：机会还在，下一笔够两层的照常转一半、落下就满足")
	var tune := {"immune": true}
	var base := _fight("a2_twice", P.MODE_BASE, tune, 2.0)
	var g := _fight("a2_twice", P.MODE_GRAFT, tune, 2.0)
	var sk: Array = _acts(g["lines"], E.A_SKIP)
	t.eq(sk.size(), 1, "1 秒那笔：对手还不吃，提示一次")
	if sk.size() == 1:
		t.eq([String(sk[0]["why"]), int(sk[0]["t"])], [C.G_IMMUNE, _fp(1.0)], "1 秒：不转，写对手不吃")
	var gr: Array = _acts(g["lines"], E.A_GRAFT)
	t.eq(gr.size(), 1, "2 秒撤掉免疫后，3 秒那笔才转")
	if gr.size() == 1:
		t.eq([int(gr[0]["t"]), int(gr[0]["n"]), int(gr[0]["keep"]), int(gr[0]["move"]), int(gr[0]["landed"])], [_fp(3.0), 10, 5, 5, 5], "3 秒：10 层留 5 转 5，落下 5")
	t.eq(String(g["account"]["end"].get("why", "")), C.E_FOUND, "收尾：满足（免疫那笔没耗掉机会）")
	t.eq(_last(g["wither"]) - _last(base["wither"]), 5, "撤掉免疫后对手身上的枯萎比不接枝多 5 层（%s / %s）" % [_last(g["wither"]), _last(base["wither"])])
	var never := _fight("a2_twice", P.MODE_GRAFT, tune, -1.0)
	t.eq(String(never["account"]["end"].get("why", "")), C.E_IMMUNE, "对照：一直不撤，收尾仍是对手不吃")
