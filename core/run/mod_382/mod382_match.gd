## MOD-382：锻造材料格共用与自动选件（只读核查）。
## 原 Smithy.slot_picks（增广路找最大分配）与小规模全部列举对照：按 UID 核每件只用一次、排除锁定件和配方点名的材料；
## 分开记各格的门槛（材质、最低稀有度、件数）与候选的稀有度、仓内次序；列各格缺口、单格最多能填几件与实际分配。
## 不消耗材料、不锻造、不改造价。
class_name Mod382Match
extends RefCounted

## 全部列举的上限（位数 × 候选数太大就不全部列举，单列 too_big）
const MAX_UNITS := 8
const MAX_POOL := 10


## 仓库里每件的去向：locked / named（配方点名的）/ candidate；带仓内次序
static func pool_of(meta: MetaState, recipe: SmithRecipeDef) -> Array:
	var out: Array = []
	if meta == null or recipe == null:
		return out
	var at := 0
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		var why := "candidate"
		if it.is_locked_by_player():
			why = "locked"
		elif recipe.inputs.has(it.def.id) or recipe.inputs.has(String(it.def.id)):
			why = "named"
		out.append({"uid": it.uid, "id": String(it.def.id), "rarity": it.def.rarity, "material": String(it.def.material), "at": at, "why": why, "inst": it})
		at += 1
	return out


## 各格的门槛
static func slots_of(recipe: SmithRecipeDef) -> Array:
	var out: Array = []
	var k := 0
	for s in recipe.slots():
		out.append({"slot": k, "material": String(s["material"]), "min": int(s["min"]), "count": maxi(0, int(s["count"]))})
		k += 1
	return out


## 一件一个位：所属格序号（与原顺序同：门槛高的格在前，同门槛按格序）
static func units_of(recipe: SmithRecipeDef) -> Array:
	var slots := recipe.slots()
	var units: Array = []
	for i in slots.size():
		for _n in maxi(0, int(slots[i]["count"])):
			units.append(i)
	units.sort_custom(func(x: int, y: int) -> bool: return int(slots[x]["min"]) > int(slots[y]["min"]) or (int(slots[x]["min"]) == int(slots[y]["min"]) and x < y))
	return units


## 全部列举：所有分配里填满的位最多是几，最多时稀有度合计最低是几
static func exhaust(recipe: SmithRecipeDef, cands: Array) -> Dictionary:
	var slots := recipe.slots()
	var units := units_of(recipe)
	if units.size() > MAX_UNITS or cands.size() > MAX_POOL:
		return {"too_big": true, "max": -1, "min_rarity": -1}
	var fit: Array = []
	for u in units:
		var row: Array = []
		for c in cands:
			row.append(SmithRecipeDef.slot_fits(slots[int(u)], (c["inst"] as ItemInstance).def))
		fit.append(row)
	var best := {"max": 0, "min_rarity": 0}
	_walk(0, fit, cands, {}, 0, 0, best)
	return {"too_big": false, "max": best["max"], "min_rarity": best["min_rarity"]}


static func _walk(u: int, fit: Array, cands: Array, used: Dictionary, filled: int, rsum: int, best: Dictionary) -> void:
	if u >= fit.size():
		if filled > int(best["max"]) or (filled == int(best["max"]) and rsum < int(best["min_rarity"])):
			best["max"] = filled
			best["min_rarity"] = rsum
		return
	for k in cands.size():
		if not used.has(k) and bool(fit[u][k]):
			used[k] = true
			_walk(u + 1, fit, cands, used, filled + 1, rsum + int(cands[k]["rarity"]), best)
			used.erase(k)
	_walk(u + 1, fit, cands, used, filled, rsum, best)


## 整张明细
static func report(meta: MetaState, recipe: SmithRecipeDef) -> Dictionary:
	var pool := pool_of(meta, recipe)
	var cands: Array = pool.filter(func(p: Dictionary) -> bool: return p["why"] == "candidate")
	var by_uid := {}
	for p in pool:
		by_uid[int(p["uid"])] = p
	var picks := Smithy.slot_picks(meta, recipe)
	var slots := slots_of(recipe)
	var rows: Array = []
	var seen := {}
	var dup: Array = []
	var bad: Array = []
	var total := 0
	for s in slots:
		var i := int(s["slot"])
		var got: Array = []
		for inst in picks[i]:
			var it := inst as ItemInstance
			got.append(it.uid)
			if seen.has(it.uid):
				dup.append(it.uid)
			seen[it.uid] = true
			var p: Dictionary = by_uid.get(it.uid, {})
			if p.is_empty() or p["why"] != "candidate" or not SmithRecipeDef.slot_fits(recipe.slots()[i], it.def):
				bad.append(it.uid)
		var fits: Array = cands.filter(func(c: Dictionary) -> bool: return SmithRecipeDef.slot_fits(recipe.slots()[i], (c["inst"] as ItemInstance).def))
		rows.append({
			"slot": i, "material": s["material"], "min": s["min"], "count": s["count"],
			"got": got, "gap": int(s["count"]) - got.size(),
			"alone": mini(int(s["count"]), fits.size()),
			"cands": fits.map(func(c: Dictionary) -> Array: return [int(c["uid"]), int(c["rarity"]), int(c["at"])]),
			"rarities": got.map(func(u: int) -> int: return int(by_uid[u]["rarity"])),
		})
		total += got.size()
	var ex := exhaust(recipe, cands)
	var rsum := 0
	for u in seen:
		rsum += int(by_uid[u]["rarity"])
	var excluded: Array = pool.filter(func(p: Dictionary) -> bool: return p["why"] != "candidate").map(func(p: Dictionary) -> Array: return [int(p["uid"]), String(p["why"])])
	return {
		"rows": rows, "total": total, "need": units_of(recipe).size(), "dup": dup, "bad": bad,
		"excluded": excluded, "used_excluded": excluded.filter(func(e: Array) -> bool: return seen.has(int(e[0]))),
		"max": ex["max"], "too_big": ex["too_big"], "is_max": bool(ex["too_big"]) or int(ex["max"]) == total,
		"rarity_sum": rsum, "min_rarity": ex["min_rarity"],
		"pool": pool.map(func(p: Dictionary) -> Array: return [int(p["uid"]), String(p["id"]), int(p["rarity"]), int(p["at"]), String(p["why"])]),
	}


## 用原 Smithy._augment 按给定的位顺序和候选顺序分配（不排序）：看换位路径是否真的走到。
## 返回各格的 UID 与换位次数（某件已分出去、又被挪到别的位上）
static func assign_with(recipe: SmithRecipeDef, insts: Array, units: Array) -> Dictionary:
	var slots := recipe.slots()
	var pool: Array[ItemInstance] = []
	for x in insts:
		pool.append(x as ItemInstance)
	var u_typed: Array[int] = []
	for x in units:
		u_typed.append(int(x))
	var order: Array = range(pool.size())
	var owner := {}
	var swaps := 0
	for u in u_typed.size():
		var before := owner.duplicate()
		Smithy._augment(u, u_typed, slots, pool, order, owner, {})
		for k in before:
			if owner.get(k, -1) != before[k]:
				swaps += 1
	var got: Array = []
	for i in slots.size():
		got.append([])
	var keys: Array = owner.keys()
	keys.sort()
	for k in keys:
		(got[u_typed[int(owner[k])]] as Array).append(pool[int(k)].uid)
	return {"got": got, "swaps": swaps, "filled": owner.size()}


## 每格分到的稀有度多重集（换仓内顺序后比较用）
static func shape_of(r: Dictionary) -> Array:
	return (r["rows"] as Array).map(func(x: Dictionary) -> Array:
		var a: Array = (x["rarities"] as Array).duplicate()
		a.sort()
		return a)


## 开关入口：关了（或值不对）只给开关结果
static func detail(meta: MetaState, recipe: SmithRecipeDef, raw: Variant = {}) -> Dictionary:
	var k := Mod382Keys.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := report(meta, recipe)
	out["on"] = true
	return out
