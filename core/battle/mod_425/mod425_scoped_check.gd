## MOD-425：编译期按件修饰的抽取与实际挂载 —— 沿 [method ScopedMod.matches]、[method ScopedMod.choose] 与编译器第 7 步（按件），
## 独立从参战实例（不带按件修饰编译一遍得到的单位）、标签、有效规则列候选，自己按同一个种子公式挑；
## 再把「前 i 条按件修饰」逐条加进入参重编译，比这一步真正变了的件：选中的 uid、基础值缩放（含例外）、修饰、附加规则（绑定只听自己）与来源记录。
## 未选件逐项不变；全部做完再编译一遍不带按件修饰的，核没有残留（原规则、定义没被改）。只用通用修饰，不改编译器。
class_name Mod425ScopedCheck
extends RefCounted


## 一件编译结果的快照：{uid, def, stats: {键: [base, flat, percent]}, rules（条数）, attached: [...], bound: [每条 OnItemFired 的 source_uids]}
static func snap(item: CompiledItem) -> Dictionary:
	var st := {}
	var ks: Array = item.stats.keys()
	ks.sort()
	for k in ks:
		var v := item.stats.ensure(StringName(String(k)))
		st[String(k)] = [v.base, v.flat, v.percent]
	var bound: Array = []
	for r in item.rules:
		if (r as AbilityRule).trigger is OnItemFired:
			bound.append(((r as AbilityRule).trigger as OnItemFired).source_uids.duplicate())
	return {"uid": item.source_uid, "def": String(item.def_id), "stats": st, "rules": item.rules.size(), "attached": item.attached.duplicate(true), "bound": bound}


## 整个单位按 uid 的快照
static func snap_spec(spec: CombatantSpec) -> Dictionary:
	var out := {}
	for it in spec.items:
		out[(it as CompiledItem).source_uid] = snap(it)
	return out


## 复制一份入参，只换按件修饰列表
static func with_scoped(inp: CompileInput, scoped: Array) -> CompileInput:
	var c := CompileInput.new()
	c.seed = inp.seed
	c.faith = inp.faith
	c.skip_tags = inp.skip_tags.duplicate()
	c.item_mods = inp.item_mods.duplicate()
	for s in scoped:
		c.scoped.append(s)
	return c


## 独立的挑法（和 choose 同一种：洗牌式逐个抽，种子 hash("种子:scoped:下标")）
static func pick_of(uids: Array[int], pick: int, p_seed: int) -> Array[int]:
	if pick <= 0 or uids.size() <= pick:
		return uids
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var pool := uids.duplicate()
	var out: Array[int] = []
	for _i in pick:
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


static func seed_of(inp: CompileInput, i: int) -> int:
	return hash("%d:scoped:%d" % [inp.seed, i])


## 逐条走：{base（不带按件修饰的快照）, non_fighters: [棋盘上不参战的 uid], steps: [{index, empty, candidates, active_start（只按开局规则算的候选）,
## expected（自己挑的）, actual（这一步真变了的件）, ok_pick, base_ok, mods_ok, rules_ok, origin_ok, bound_ok, others_same}], residue_ok, originals_ok}
static func walk(board: GridInventory, inp: CompileInput) -> Dictionary:
	var scopes: Array = inp.scoped.duplicate()
	var originals := _originals(board, scopes)
	var base_spec := BattleCompiler.compile(board, with_scoped(inp, []))
	var base := snap_spec(base_spec)
	var fighters: Array = base.keys()
	var non_fighters: Array[int] = []
	for inst in board.items():
		if not fighters.has((inst as ItemInstance).uid):
			non_fighters.append((inst as ItemInstance).uid)
	non_fighters.sort()
	var prev := base
	var active := {}     # uid → 到这一步为止有没有规则
	for uid in base:
		active[uid] = int(base[uid]["rules"]) > 0
	var steps: Array = []
	for i in scopes.size():
		var scope := scopes[i] as ScopedMod
		var cur := snap_spec(BattleCompiler.compile(board, with_scoped(inp, scopes.slice(0, i + 1))))
		var changed: Array[int] = []
		for uid in cur:
			if JSON.stringify(cur[uid]) != JSON.stringify(prev[uid]):
				changed.append(int(uid))
		changed.sort()
		var row := {"index": i, "empty": scope == null or scope.is_empty(), "actual": changed}
		if bool(row["empty"]):
			row.merge({"candidates": [], "active_start": [], "expected": [] as Array[int], "ok_pick": changed.is_empty(), "base_ok": true, "mods_ok": true,
				"rules_ok": true, "origin_ok": true, "bound_ok": true, "others_same": changed.is_empty()})
			steps.append(row)
			prev = cur
			continue
		var cands: Array[int] = []
		var cands_start: Array[int] = []
		var keys: Array = base.keys()
		keys.sort()
		for uid in keys:
			var def := board.get_item(int(uid)).def
			var tag_ok := scope.tags.is_empty() or scope.tags.any(func(x): return def.tags.has(x))
			if tag_ok and (not scope.require_active or bool(active[uid])):
				cands.append(int(uid))
			if tag_ok and (not scope.require_active or int(base[uid]["rules"]) > 0):
				cands_start.append(int(uid))
		var expected := pick_of(cands, scope.pick, seed_of(inp, i))
		var exp_sorted := expected.duplicate()
		exp_sorted.sort()
		row["candidates"] = cands
		row["active_start"] = cands_start
		row["expected"] = expected
		row["ok_pick"] = exp_sorted == changed
		var base_ok := true
		var mods_ok := true
		var rules_ok := true
		var origin_ok := true
		var bound_ok := true
		for uid in expected:
			var p: Dictionary = prev[uid]
			var c: Dictionary = cur[uid]
			var want := StatSet.new()
			for k in p["stats"]:
				var v := want.ensure(StringName(k))
				v.base = int(p["stats"][k][0])
				v.flat = int(p["stats"][k][1])
				v.percent = int(p["stats"][k][2])
			for mod in scope.mods:
				(mod as StatModifier).apply_to(want, 1)
			for k in want.keys():
				var key := StringName(String(k))
				var v := want.ensure(key)
				var got: Array = c["stats"].get(String(k), [0, 0, 0])
				var want_base := roundi(float(v.base) * scope.base_scale) if not is_equal_approx(scope.base_scale, 1.0) and not scope.base_scale_except.has(key) else v.base
				if int(got[0]) != want_base:
					base_ok = false
				if int(got[1]) != v.flat or int(got[2]) != v.percent:
					mods_ok = false
			if int(c["rules"]) != int(p["rules"]) + scope.rules.size():
				rules_ok = false
			var add_att: Array = (c["attached"] as Array).slice((p["attached"] as Array).size())
			var want_att: Array = []
			if scope.origin != &"":
				for j in scope.rules.size():
					want_att.append({"rule_index": int(p["rules"]) + j, "origin": scope.origin})
			if JSON.stringify(add_att) != JSON.stringify(want_att):
				origin_ok = false
			for b in (c["bound"] as Array).slice((p["bound"] as Array).size()):
				if b != [uid]:
					bound_ok = false
			if not scope.rules.is_empty():
				active[uid] = true
		var others_same := true
		for uid in cur:
			if not expected.has(int(uid)) and JSON.stringify(cur[uid]) != JSON.stringify(prev[uid]):
				others_same = false
		row.merge({"base_ok": base_ok, "mods_ok": mods_ok, "rules_ok": rules_ok, "origin_ok": origin_ok, "bound_ok": bound_ok, "others_same": others_same})
		steps.append(row)
		prev = cur
	var again := snap_spec(BattleCompiler.compile(board, with_scoped(inp, [])))
	return {"base": base, "non_fighters": non_fighters, "steps": steps, "residue_ok": JSON.stringify(again) == JSON.stringify(base),
		"originals_ok": _originals(board, scopes) == originals,
		"ok": steps.all(func(s): return s["ok_pick"] and s["base_ok"] and s["mods_ok"] and s["rules_ok"] and s["origin_ok"] and s["bound_ok"] and s["others_same"])}


## 原件指纹：每件定义的规则条数与基础值、每条按件修饰里规则的触发绑定（编译后不该被改）
static func _originals(board: GridInventory, scopes: Array) -> String:
	var parts: Array[String] = []
	for inst in board.items():
		var def := (inst as ItemInstance).def
		if def.combat != null:
			parts.append("%d:%s:%d:%s" % [(inst as ItemInstance).uid, def.id, def.combat.rules.size(), JSON.stringify(def.combat.base_stats)])
	for s in scopes:
		if s == null:
			continue
		for r in (s as ScopedMod).rules:
			var trig: Variant = (r as AbilityRule).trigger
			parts.append("rule:%s" % (str((trig as OnItemFired).source_uids) if trig is OnItemFired else "-"))
	parts.sort()
	return "\n".join(parts)
