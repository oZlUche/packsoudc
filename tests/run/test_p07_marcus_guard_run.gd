## P07-L1-20 A1：马库斯协防接进实战受击（[P07MarcusGuardRun] 把 L2-19 的 [P07MarcusGuard] 挂到单位上）——
## 同一次物理攻击关与开对照：两面 5 挡 5 / 7，伤害 4 最多记 4；10+5 对天生 11 / 14 取 12 / 14；生效编号只记主盾一次、
## 事件数不变；加固只加一次；庇护照旧择一；主盾没了副盾接替、恢复后回原值；不是盾的物品层只当独立来源；敌人和别的角色不挂
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")


static func _shield(uid: int, block: float, id := "round_shield") -> CompiledItem:
	var it := H._compiled(uid, id, {"block": block})
	it.tags = [&"shield"] as Array[StringName]
	return it


## 防守方单位：[param on] = 挂协防（马库斯），否则原规则
static func _def(items: Array, on: bool, innate := 0.0) -> CombatantSpec:
	var spec := H._spec(100.0, items)
	if innate > 0.0:
		spec.baseline = StatSet.new()
		spec.baseline.set_base(BattleStats.BLOCK, StatMath.from_float(innate))
	if on:
		spec.block_rule = P07MarcusGuardRun.rule_for(P07MarcusGuardRun.shields_of(spec))
	return spec


## 一次攻击打完：{hp, block（实际挡掉的点数）, uid（记的来源）, hits（受击事件数）}
static func _hit(amount: float, defender: CombatantSpec) -> Dictionary:
	var ctx := H._battle(P._attacker(amount), defender)
	P._run(ctx)
	var hits := 0
	var block := 0
	var uid := -999
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and ev.side == 1:
			hits += 1
			block = StatMath.to_int(int(ev.payload.get("block", 0)))
			uid = int(ev.payload.get(DamageResolver.BLOCK_UID, -999))
	return {"hp": P._hp(ctx, 1), "block": block, "uid": uid, "hits": hits}


static func run_same_hit(t: TestCase) -> void:
	t.begin("P07-L1-20 A1 · 同一次攻击关与开：两面圆盾 5 → 原规则挡 5、协防挡 7；生效编号都是主盾、只记一次，受击事件数一样")
	var off := _hit(10.0, _def([_shield(2, 5.0), _shield(3, 5.0)], false))
	var on := _hit(10.0, _def([_shield(2, 5.0), _shield(3, 5.0)], true))
	t.eq([off["block"], off["hp"]], [5, 95], "关：挡 5，掉 5")
	t.eq([on["block"], on["hp"]], [7, 97], "开：主盾 5 + 副盾 5×40% = 7，掉 3")
	t.eq([off["uid"], on["uid"]], [2, 2], "生效编号：主盾（同值按原稳定次序，编号小的）")
	t.eq([off["hits"], on["hits"]], [1, 1], "一次攻击一条受击事件")
	var small := _hit(4.0, _def([_shield(2, 5.0), _shield(3, 5.0)], true))
	t.eq([small["block"], small["hp"]], [4, 100], "伤害 4：最多记 4（不按面板 7 记）")
	var one := _hit(10.0, _def([_shield(2, 5.0)], true))
	t.eq(one["block"], 5, "单盾 5：5")
	var three := _hit(20.0, _def([_shield(2, 5.0), _shield(3, 5.0), _shield(4, 5.0)], true))
	t.eq(three["block"], 9, "三面 5：5 + 10×40% = 9")
	var four := _hit(20.0, _def([_shield(2, 5.0), _shield(3, 5.0), _shield(4, 5.0), _shield(5, 5.0)], true))
	t.eq(four["block"], 11, "四面 5（四盾对照）：5 + 3×2 = 11")
	var four_off := _hit(20.0, _def([_shield(2, 5.0), _shield(3, 5.0), _shield(4, 5.0), _shield(5, 5.0)], false))
	t.eq(four_off["block"], 5, "其他角色四面 5：5")


static func run_other_sources(t: TestCase) -> void:
	t.begin("P07-L1-20 A1 · 独立来源：盾 10+5 对天生 11 取盾组 12（记主盾）、对天生 14 取 14（记天生）；不是盾的物品层只当独立来源")
	var a := _hit(20.0, _def([_shield(2, 10.0), _shield(3, 5.0)], true, 11.0))
	t.eq([a["block"], a["uid"]], [12, 2], "盾组 12 胜出，记主盾")
	var b := _hit(20.0, _def([_shield(2, 10.0), _shield(3, 5.0)], true, 14.0))
	t.eq([b["block"], b["uid"]], [14, 0], "天生 14 胜出，记天生（编号 0）")
	var b_off := _hit(20.0, _def([_shield(2, 10.0), _shield(3, 5.0)], false, 11.0))
	t.eq(b_off["block"], 11, "关着：原规则取最高 11")
	var tie := _hit(20.0, _def([_shield(2, 5.0), _shield(3, 5.0)], true, 7.0))
	t.eq([tie["block"], tie["uid"]], [7, 0], "盾组 7 对天生 7：同值照旧记天生")
	var sword := H._compiled(4, "shortsword", {"block": 6.0})
	var mixed := _hit(20.0, _def([_shield(2, 5.0), _shield(3, 5.0), sword], true))
	t.eq([mixed["block"], mixed["uid"]], [7, 2], "短剑带 6 格挡（不是盾）：不进盾组，只和盾组 7 比，盾组胜")
	# A2 预览：盾 10 与 5 合成 12，另有天生 14 → 预览 14 / 原规则 14（增量 0），明细写盾组 12 与其他来源胜出
	UiText.lang = "zh"
	var v := P07MarcusGuardRun.view_of(_def([_shield(2, 10.0), _shield(3, 5.0)], true, 14.0))
	t.eq([v["on"], v["value"], v["off_value"]], [true, 14, 14], "预览：14 / 原规则 14，增量 0")
	var rows := "\n".join(P07MarcusGuardRun.lines(v["pick"], {2: "大盾", 3: "圆盾"}))
	t.check(rows.contains("盾组 12") and rows.contains("当前由其他来源提供格挡：天生 14"), "明细：%s" % rows)
	var w := P07MarcusGuardRun.view_of(_def([_shield(2, 10.0), _shield(3, 5.0)], true, 11.0))
	t.eq([w["value"], w["off_value"]], [12, 11], "天生 11：预览 12 / 原规则 11，增量 1")


static func run_modifiers(t: TestCase) -> void:
	t.begin("P07-L1-20 A1 · 修正只加一次：加固 8 加在 7 上 = 15；庇护照旧择一；主盾没了副盾接替，恢复后回 7")
	var rt := CombatantRuntime.from_spec(_def([_shield(2, 5.0), _shield(3, 5.0)], true), 1)
	t.eq(rt.stat_int(BattleStats.BLOCK), 7, "协防 7")
	rt.shift_axis(StatAxes.BLOCK, 8)
	t.eq(rt.stat_int(BattleStats.BLOCK), 15, "加固 8：7 + 8（不按每面盾各加）")
	rt.shift_axis(StatAxes.BLOCK, -8)
	var main: Dictionary = rt.block_layers[0]
	rt.block_layers.remove_at(0)     # 主盾失效（将来的「盾碎」）
	rt.mark_dirty()
	t.eq([rt.stat_int(BattleStats.BLOCK), rt.block_uid()], [5, 3], "主盾没了：副盾接替主盾，5，编号换成它")
	rt.block_layers.insert(0, main)
	rt.mark_dirty()
	t.eq([rt.stat_int(BattleStats.BLOCK), rt.block_uid()], [7, 2], "恢复：回到 7，主盾编号回来")
	var pick := rt.block_pick()
	t.eq([pick["main"], (pick["seconds"] as Array).size(), StatMath.to_int(int(pick["second_part"]))], [2, 1, 2], "结果里有主盾、副盾、副盾折算 2")
	var aegis_spec := _def([_shield(2, 5.0), _shield(3, 5.0)], true)
	var ctx := H._battle(P._attacker(10.0), aegis_spec)
	ctx.sides[1].set_aegis_layer(&"test", StatMath.from_float(6.0))
	P._run(ctx)
	t.eq(P._hp(ctx, 1), 97, "庇护 6 对协防 7：用格挡 7")
	var ctx2 := H._battle(P._attacker(10.0), _def([_shield(2, 5.0), _shield(3, 5.0)], true))
	ctx2.sides[1].set_aegis_layer(&"test", StatMath.from_float(8.0))
	P._run(ctx2)
	t.eq(P._hp(ctx2, 1), 98, "庇护 8 对协防 7：用庇护 8")


static func run_scope(t: TestCase) -> void:
	t.begin("P07-L1-20 A1 · 只给马库斯本人：角色判定、开关、教程章；没挂规则的单位（敌人、别的角色）快照与原规则一致")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var marcus: CharacterDef = null
	var brutus: CharacterDef = null
	for ch in c.characters:
		if ch.id == &"marcus":
			marcus = ch
		elif ch.id == &"brutus":
			brutus = ch
	t.check(P07MarcusGuardRun.applies(marcus) and not P07MarcusGuardRun.applies(brutus) and not P07MarcusGuardRun.applies(null), "只认马库斯")
	var run := RunState.new()
	run.character = marcus
	P07MarcusGuardRun.start(run, true)
	t.check(P07MarcusGuardRun.active(run), "马库斯 + 开关：有")
	P07MarcusGuardRun.start(run, false)
	t.check(not P07MarcusGuardRun.active(run), "开关关：没有")
	P07MarcusGuardRun.start(run, true, true)
	t.check(not P07MarcusGuardRun.active(run), "教程章：没有")
	run.character = brutus
	P07MarcusGuardRun.start(run, true)
	t.check(not P07MarcusGuardRun.active(run), "布鲁图斯：没有")
	var spec := _def([_shield(2, 5.0), _shield(3, 5.0)], false)
	P07MarcusGuardRun.attach(run, spec)
	t.check(not spec.block_rule.is_valid(), "不是马库斯：不挂")
	var enemy := CombatantRuntime.from_spec(spec, 1)
	t.eq([enemy.stat_int(BattleStats.BLOCK), enemy.block_uid(), enemy.snapshot().has("block_pick")], [5, 2, false], "没挂：原规则 5，快照不带协防结果")
	var off := P07MarcusGuardRun.off_pick(enemy, P07MarcusGuardRun.shields_of(spec))
	t.eq([StatMath.to_int(int(off["value"])), int(off["uid"])], [5, 2], "关着算的对照 = 原规则")
	var on_rt := CombatantRuntime.from_spec(_def([_shield(2, 5.0), _shield(3, 5.0)], true), 1)
	t.check(on_rt.snapshot().has("block_pick"), "挂了：快照带协防结果（给面板与回放）")
