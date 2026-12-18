## MOD-300：敌方持有物掉落与最低件数补足，只读明细。
##
## 沿原 DropResolver.roll 的次序，在一条随机流的复制上逐段记下：BOSS 保底与额外掉落（只记结果，算珍宝段，不计持有物）、
## 持有物逐件（不参与的原因 / 随身必掉 / 包 / 掷骰概率与掷出的数）、spoils、guaranteed_drops（逐条说明收不收）、
## 最低件数（min_drops：要几件、已有几件、扣掉多少必掉、候选与补到的）、普通敌人最低占比（M、K、ceil(M × r)、要补几件、补到的），
## 再到珍宝段。另在第二条同起点的随机流上跑原 roll，比对掉落顺序、多重集合、珍宝与下一随机值。只读：内容、规则、原随机流都不动。
class_name Mod300Held
extends RefCounted

const K := preload("res://core/run/mod_300/mod300_keys.gd")
const R := preload("res://core/loot/drop_resolver.gd")


static func _rng(seed_: int, state: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	g.state = state
	return g


## 这件持有物为什么不参与随机掉落（空 = 参与）
static func skip_why(def: ItemDef) -> String:
	if def == null:
		return "no_def"
	if def.is_unique():
		return "unique"
	if def.is_lesser():
		return "lesser"
	if def.is_ticket():
		return "ticket"
	if def.is_commission():
		return "commission"
	return ""


static func _count(ids: Array) -> Dictionary:
	var out := {}
	for id in ids:
		out[String(id)] = int(out.get(String(id), 0)) + 1
	return out


## 明细。rng 用 (seed, state) 给出起点，原流不动
static func explain(content: Dictionary, rule: DropRule, ctx: LootContext, items: ItemDatabase, seed_: int, state: int,
		boss: bool = false, regular: bool = false, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if rule == null or items == null:
		return {"on": true, "why": "no_rule"}
	var rng := _rng(seed_, state)
	var carried := R.carried_ids(content)
	var dropped: Array[StringName] = []
	var src: Array[String] = []     # 与 dropped 一一对应：held / carried / bag / spoils / guaranteed / min / floor
	var treasure: Array[StringName] = []
	var extra: Array = []
	if boss and rule.boss_rarity >= 0:
		var pick := R.rarity_guarantee(rule.boss_rarity, rule, items, carried, rng)
		extra.append({"kind": "boss", "rarity": rule.boss_rarity, "id": String(pick)})
		if pick != &"":
			treasure.append(pick)
	if ctx != null and ctx.extra_drop_rarity >= 0:
		var ex := R.rarity_guarantee(ctx.extra_drop_rarity, rule, items, carried, rng)
		extra.append({"kind": "extra", "rarity": ctx.extra_drop_rarity, "id": String(ex)})
		if ex != &"":
			treasure.append(ex)

	var held: Array = []
	var forced := 0
	var i := 0
	for e in R.carried_entries(content):
		var id: StringName = e["id"]
		var def := items.get_def(id)
		var row := {"index": i, "id": String(id), "carried": bool(e["carried"])}
		i += 1
		var why := skip_why(def)
		if why != "":
			row["step"] = "skip"
			row["why"] = why
		elif rule.carried_always_drop and bool(e["carried"]):
			row["step"] = "carried"
			dropped.append(id)
			src.append("carried")
			forced += 1
		elif def.is_bag:
			row["step"] = "bag"
			row["drop"] = rule.bags_always_drop
			if rule.bags_always_drop:
				dropped.append(id)
				src.append("bag")
		else:
			var p := R.owned_chance(rule, ctx, def)
			var x := rng.randf()
			row.merge({"step": "roll", "p": p, "x": x, "hit": x < p})
			if x < p:
				dropped.append(id)
				src.append("held")
		held.append(row)

	var spoils: Array = []
	for raw in content.get("spoils", []):
		var sid := StringName(String(raw))
		var ok := items.get_def(sid) != null
		spoils.append({"id": String(sid), "drop": ok})
		if ok:
			dropped.append(sid)
			src.append("spoils")
			forced += 1

	var guaranteed: Array = []
	for raw in content.get("guaranteed_drops", []):
		var gid := StringName(String(raw))
		var gd := items.get_def(gid)
		var why := ""
		if not carried.has(gid):
			why = "not_carried"
		elif gd == null:
			why = "no_def"
		elif skip_why(gd) != "":
			why = skip_why(gd)
		elif dropped.has(gid):
			why = "already"
		guaranteed.append({"id": String(gid), "why": why if why != "" else "ok"})
		if why == "":
			dropped.append(gid)
			src.append("guaranteed")

	var min_part := {"min": rule.min_drops, "forced": forced, "have": R._non_bag_count(dropped, items), "left": [], "added": []}
	if rule.min_drops > 0 and R._non_bag_count(dropped, items) - forced < rule.min_drops:
		var left: Array[StringName] = []
		for id in carried:
			var d := items.get_def(id)
			if d != null and not d.is_bag and skip_why(d) == "" and not dropped.has(id):
				left.append(id)
		min_part["left"] = Array(left).map(func(s: StringName) -> String: return String(s))
		while R._non_bag_count(dropped, items) - forced < rule.min_drops and not left.is_empty():
			var kk := rng.randi_range(0, left.size() - 1)
			dropped.append(left[kk])
			src.append("min")
			(min_part["added"] as Array).append(String(left[kk]))
			left.remove_at(kk)

	var floor_part := {"regular": regular, "share": R.held_floor_of(rule, ctx)}
	if regular:
		var m := 0
		var pool: Array[StringName] = []
		for id in carried:
			if R.is_droppable(items.get_def(id)):
				pool.append(id)
		m = pool.size()
		var kept := 0
		var kept_src := {}
		for j in dropped.size():
			var at := pool.find(dropped[j])
			if at >= 0:
				pool.remove_at(at)
				kept += 1
				kept_src[src[j]] = int(kept_src.get(src[j], 0)) + 1
		var share: float = floor_part["share"]
		var target := ceili(float(m) * share - 0.000001) if share > 0.0 and m > 0 else 0
		var before := dropped.size()
		var added := R.top_up(carried, dropped, share, rule, items, rng)
		for _j in added:
			src.append("floor")
		floor_part.merge({"m": m, "kept": kept, "kept_src": kept_src, "target": target, "need": maxi(0, target - kept), "added": added,
			"ids": Array(dropped.slice(before)).map(func(s: StringName) -> String: return String(s))})

	var tries := ctx.rolls if ctx != null else 1
	var missing := 0
	for _t in maxi(0, tries):
		if rng.randf() >= R.treasure_chance(rule, ctx):
			continue
		var rarity := R._pick_rarity(rule, ctx, rng)
		var cands := R.treasure_candidates(rule, items, rarity, carried)
		if cands.is_empty():
			for r in rule.treasure_rarities():
				if r != rarity:
					cands = R.treasure_candidates(rule, items, r, carried)
					if not cands.is_empty():
						break
		if cands.is_empty():
			missing += 1
			continue
		treasure.append(R._pick_weighted(cands, ctx, items, rng))

	var real_rng := _rng(seed_, state)
	var real := R.roll(content, rule, ctx, items, real_rng, boss, false, regular)
	var mine := {"dropped": Array(dropped).map(func(s: StringName) -> String: return String(s)),
		"treasure": Array(treasure).map(func(s: StringName) -> String: return String(s)), "treasure_missing": missing, "state": rng.state}
	var theirs := {"dropped": Array(real["dropped"]).map(func(s: StringName) -> String: return String(s)),
		"treasure": Array(real["treasure"]).map(func(s: StringName) -> String: return String(s)), "treasure_missing": int(real["treasure_missing"]), "state": real_rng.state}
	return {"on": true, "why": "ok", "extra": extra, "held": held, "spoils": spoils, "guaranteed": guaranteed, "min": min_part, "floor": floor_part,
		"src": src, "result": mine, "real": theirs, "same": mine == theirs, "same_multiset": _count(mine["dropped"]) == _count(theirs["dropped"])}
