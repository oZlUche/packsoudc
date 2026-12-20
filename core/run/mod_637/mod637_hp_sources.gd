## MOD-637：饱食（吃下的食物）与通用属性牌在开战、过步到期时给生命上限的来源与持续范围（只查来源，不修、不复测修复）。
##
## 两条路：
## - 通用属性牌（体魄 / 强健，RunBuffDef 的 StatBonus）、灰灯食堂那一锅：走 [method RunState.buff_context] → effective_baseline 折进基线**基值**
## - 吃下的食物（FoodModule）：开战编译时往 [member CompileInput.baseline_mods] 加 ADD 修饰（MOD-628 已知：开场会多计一份）
## 本文件拆来源、算独立期望、拍编译前后与生命池定点原值。
class_name Mod637HpSources
extends RefCounted

const SWITCH := &"run.hp_source_trace"


## 数据扫描：吃得下且带生命上限的食物、改生命上限的局内 buff（含通用牌）。返回 {foods, buffs, scanned}
static func scan(items: ItemDatabase, buff_defs: Dictionary) -> Dictionary:
	var foods: Array = []
	var n_items := 0
	if items != null:
		for iid in items.all_ids():
			n_items += 1
			var d := items.get_def(StringName(String(iid)))
			if d == null or d.combat == null or not FoodModule.is_edible(d) or not d.combat.base_stats.has("max_hp"):
				continue
			foods.append({"id": String(d.id), "max_hp": float(d.combat.base_stats["max_hp"]), "steps": FoodModule.steps_of(d)})
	var buffs: Array = []
	for id in buff_defs:
		var bd := buff_defs[id] as RunBuffDef
		if bd == null:
			continue
		for e in bd.effects:
			if e is StatBonus and (e as StatBonus).stat == BattleStats.MAX_HP:
				buffs.append({"id": String(id), "mode": "MULT" if (e as StatBonus).mode == StatBonus.Mode.MULT else "ADD", "amount": (e as StatBonus).amount})
	foods.sort_custom(func(a, b): return String(a["id"]) < String(b["id"]))
	buffs.sort_custom(func(a, b): return String(a["id"]) < String(b["id"]))
	return {"foods": foods, "buffs": buffs, "scanned": {"items": n_items, "run_buffs": buff_defs.size()}}


## 这一刻的来源明细（整数）
static func breakdown(run: RunState) -> Dictionary:
	var base_hp := float(run.player_baseline.base_stats.get("max_hp", 0.0)) if run.player_baseline != null else 0.0
	var lv := LevelModule.of(run)
	var cards := RunBuffs.context(lv.defs() if lv != null else [])
	var meal_ctx := RunContext.new()
	var meal := MealModule.of(run)
	if meal != null:
		meal.modify(meal_ctx)
	var ctx := run.buff_context()
	var eff := run.effective_baseline()
	var food := FoodModule.of(run)
	var food_hp := 0.0
	var rows: Array = []
	if food != null and not food.paused:
		for e in food.entries:
			var hp := float(food.stats_of(e).get(BattleStats.MAX_HP, 0.0))
			food_hp += hp
			rows.append({"id": String(e["id"]), "left": int(e["left"]), "hp": hp})
	elif food != null:
		for e in food.entries:
			rows.append({"id": String(e["id"]), "left": int(e["left"]), "hp": float(food.stats_of(e).get(BattleStats.MAX_HP, 0.0)), "paused": true})
	return {"base": base_hp, "card_flat": float(cards.stat_bonus.get(BattleStats.MAX_HP, 0.0)), "card_pct": float(cards.stat_mult.get(BattleStats.MAX_HP, 0.0)),
		"meal_flat": float(meal_ctx.stat_bonus.get(BattleStats.MAX_HP, 0.0)), "ctx_flat": float(ctx.stat_bonus.get(BattleStats.MAX_HP, 0.0)), "ctx_pct": float(ctx.stat_mult.get(BattleStats.MAX_HP, 0.0)),
		"eff_base": float(eff.base_stats.get("max_hp", 0.0)) if eff != null else base_hp, "food_hp": food_hp, "food": rows, "food_paused": food != null and food.paused}


## 独立期望（整数）：角色基线 ×（1 + 牌 / 饭的乘算%）+ 牌 / 饭的加算 + 吃下的食物（只算一次）+ 物品生命
static func expected(b: Dictionary, item_hp: float) -> int:
	return roundi(float(b["base"]) * (1.0 + float(b["ctx_pct"]) / 100.0) + float(b["ctx_flat"]) + float(b["food_hp"]) + item_hp)


## 编译与开场：spec.max_hp、编译基线三项、运行时生命池定点原值；[param preview] 走预览编译
static func compiled(run: RunState, preview: bool = true) -> Dictionary:
	var spec := run.compile_player(preview)
	var v := spec.baseline.ensure(BattleStats.MAX_HP)
	var items := 0
	for it in spec.items:
		items += (it as CompiledItem).stats.total_of(BattleStats.MAX_HP)
	var rt := CombatantRuntime.from_spec(spec, 0)
	return {"spec": spec, "max_hp": StatMath.to_int(spec.max_hp), "base_raw": v.base, "flat_raw": v.flat, "pct_raw": v.percent, "items_hp": StatMath.to_int(items),
		"pool_raw": rt.resources.maximum(BattleStats.RES_HP), "pool": StatMath.to_int(rt.resources.maximum(BattleStats.RES_HP))}


## 打一场：开场与战后（side 0）[当前, 上限]
static func fight(spec: CombatantSpec, foe: CombatantSpec, rng_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var res := BattleSim.run(spec, foe, rng)
	var i0: Array = (res.initial["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0])
	var f0: Array = (res.final["sides"][0]["resources"] as Dictionary).get(BattleStats.RES_HP, [0, 0]) if not res.final.is_empty() else [0, 0]
	return {"initial": [int(i0[0]), int(i0[1])], "final": [int(f0[0]), int(f0[1])], "winner": res.winner}


static func on(switches: Dictionary) -> bool:
	return bool(switches.get(String(SWITCH), true)) if switches != null else true
