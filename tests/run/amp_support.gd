## 独立伤害加成（报告 478）的测试小工具：按牌的规则造一条、读出编译带了几成
extends RefCounted


## 困兽之力 [param layers] 层，照卡牌数据来
static func fury(layers: int) -> Array[DamageAmp]:
	var ctx := RunContext.new()
	var card: RunBuffDef = load("res://data/run_buffs/card_brutus_fury.tres")
	for i in layers:
		for e in card.effects:
			(e as RunEffect).modify(ctx)
	return ctx.amps


## 压舱：武器 uid → 重量
static func ballast(weights: Dictionary) -> Array[DamageAmp]:
	var by := {}
	for uid in weights:
		by[uid] = BrutusRun.WEIGHT_PCT * int(weights[uid])
	return [DamageAmp.for_items(&"brutus_weight", by)]


## 稳手：武器 uid → 层数
static func steady(layers: Dictionary) -> Array[DamageAmp]:
	var by := {}
	for uid in layers:
		by[uid] = 10 * int(layers[uid])
	var a := DamageAmp.for_items(&"marcus_steady", by, DamageAmp.At.CONFIRMED)
	a.once = true
	return [a]


static func used(rt: CombatantRuntime, id: StringName, uid: int) -> bool:
	return rt.amps_used.has([id, uid])


## 编号 [param id] 的那几条给每件加百分之几：{uid: 百分数}；没有 = 空
static func by_item(spec: CombatantSpec, id: StringName) -> Dictionary:
	var out := {}
	for a in spec.amps:
		if a.id == id:
			for uid in a.by_item:
				out[uid] = roundi(StatMath.to_float(int(a.by_item[uid])) * 100.0)
	return out
