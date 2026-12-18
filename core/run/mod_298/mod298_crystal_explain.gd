## MOD-298：魔晶石掉落滚品与剩余次数的逐件解释（只读）。
## 照 CrystalRoll.reroll_id / roll_charges 与 EnemyPlacer.roll_crystals、搜索那一路（派生流）的判断和取随机顺序逐件说明：
## 滚不滚（不滚的原因）、同家族候选（照稀有度上限过滤后）、挑到哪一件、形状不同没换、按所得定义的满次数、抽到几次；
## 以及内容条目读回时的次数（缺记录 = 满、越界夹回）。都在副本上算，不改传入的条目、实例和随机流。
class_name Mod298CrystalExplain
extends RefCounted

const KEY := &"loot.crystal_explain"


## 随机流副本（种子和当前位置都一样）
static func copy_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng == null:
		return null
	var c := RandomNumberGenerator.new()
	c.seed = rng.seed
	c.state = rng.state
	return c


## 搜索那一路的派生流（照 SearchSession：主流的当前位置 + 第几次搜索；不消耗主流）
static func search_stream(main: RandomNumberGenerator, searches_done: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([main.state, searches_done, "crystal"])
	return r


## 这件为什么不滚：&"" = 滚；not_found / no_wear（没耐久，如果果之心）/ not_crystal
static func roll_why(def: ItemDef) -> StringName:
	if def == null:
		return &"not_found"
	if not def.tags.has(CrystalRoll.TAG):
		return &"not_crystal"
	if def.wear == null:
		return &"no_wear"
	return &""


## 换品这一步的说明（照 CrystalRoll.reroll_id 吃流）：{keep_why, cands, pick, to}
## keep_why：&"" = 在家族里挑了；no_family / blessed / capped_empty（上限过滤后一件不剩）
static func _reroll(def: ItemDef, items: ItemDatabase, rng: RandomNumberGenerator, rarity_cap: int) -> Dictionary:
	var out := {"keep_why": &"", "cands": [], "pick": -1, "to": def.id}
	if def.crystal_family == &"":
		out["keep_why"] = &"no_family"
		return out
	if def.is_blessed():
		out["keep_why"] = &"blessed"
		return out
	var fam: Array = []
	for id in CrystalRoll.family(items, def.crystal_family):
		if rarity_cap < 0 or items.get_def(id).rarity <= rarity_cap:
			fam.append(id)
	out["cands"] = fam
	if fam.is_empty():
		out["keep_why"] = &"capped_empty"
		return out
	var k := rng.randi_range(0, fam.size() - 1)
	out["pick"] = k
	out["to"] = fam[k]
	return out


static func _row(at: int, id: StringName) -> Dictionary:
	return {"at": at, "id": id, "why": &"", "fixed": false, "keep_why": &"", "cands": [], "pick": -1, "picked": id,
		"shape_kept": true, "out": id, "max": -1, "charges": -1}


## 敌人持物一路：照 EnemyPlacer.roll_crystals 解释。条目先复制，传入的不动。返回 {entries, rows, draws}
static func explain_enemy(placed: Array, items: ItemDatabase, rng: RandomNumberGenerator,
		fixed: Array[StringName] = [], rarity_cap: int = -1) -> Dictionary:
	var entries: Array = []
	var rows: Array = []
	var draws := 0
	for at in placed.size():
		var e: Dictionary = (placed[at] as Dictionary).duplicate(true)
		entries.append(e)
		var d := items.get_def(StringName(String(e.get("id", ""))))
		var row := _row(at, StringName(String(e.get("id", ""))))
		row["why"] = roll_why(d)
		if row["why"] != &"":
			rows.append(row)
			continue
		if fixed.has(d.id):
			row["fixed"] = true
		else:
			var r := _reroll(d, items, rng, rarity_cap)
			draws += 1 if int(r["pick"]) >= 0 else 0
			row["keep_why"] = r["keep_why"]
			row["cands"] = r["cands"]
			row["pick"] = r["pick"]
			row["picked"] = r["to"]
			var nd := items.get_def(r["to"])
			if nd != null and nd.shape.cells_rotated(0) == d.shape.cells_rotated(0):
				e["id"] = String(nd.id)
				d = nd
			else:
				row["shape_kept"] = false
		row["out"] = d.id
		row["max"] = d.wear.max_charges
		var c := CrystalRoll.roll_charges(d, rng)
		draws += 1
		row["charges"] = c
		e[CrystalRoll.CHARGES] = c
		rows.append(row)
	return {"entries": entries, "rows": rows, "draws": draws}


## 搜索一路的换品：照 CrystalRoll.reroll_ids 解释（不设上限、不看形状）。返回 {ids, rows, draws}
static func explain_search_ids(ids: Array[StringName], items: ItemDatabase, crng: RandomNumberGenerator) -> Dictionary:
	var out: Array[StringName] = []
	var rows: Array = []
	var draws := 0
	for at in ids.size():
		var d := items.get_def(ids[at]) if items != null else null
		var row := _row(at, ids[at])
		row["why"] = roll_why(d)
		if row["why"] == &"":
			var r := _reroll(d, items, crng, -1)
			draws += 1 if int(r["pick"]) >= 0 else 0
			row["keep_why"] = r["keep_why"]
			row["cands"] = r["cands"]
			row["pick"] = r["pick"]
			row["picked"] = r["to"]
			row["out"] = r["to"]
			row["max"] = items.get_def(r["to"]).wear.max_charges
		out.append(row["out"])
		rows.append(row)
	return {"ids": out, "rows": rows, "draws": draws}


## 搜索一路的次数：照 CrystalRoll.roll_charges_of 对新进的实例逐个解释（实例不动）。返回 {rows, draws}
static func explain_search_charges(insts: Array, crng: RandomNumberGenerator) -> Dictionary:
	var rows: Array = []
	var draws := 0
	for at in insts.size():
		var inst := insts[at] as ItemInstance
		var d := inst.def if inst != null else null
		var row := _row(at, d.id if d != null else &"")
		row["why"] = roll_why(d)
		if row["why"] == &"":
			row["max"] = d.wear.max_charges
			row["charges"] = CrystalRoll.roll_charges(d, crng)
			draws += 1
		rows.append(row)
	return {"rows": rows, "draws": draws}


## 读回一条内容的次数（照 CrystalRoll.restore）：{has, raw, max, got, clamped}；缺记录 = 满（新建实例本来就满）
static func restore_view(def: ItemDef, entry: Dictionary) -> Dictionary:
	var out := {"has": entry.has(CrystalRoll.CHARGES), "raw": entry.get(CrystalRoll.CHARGES, null), "max": -1, "got": -1, "clamped": false}
	if def == null or def.wear == null:
		return out
	out["max"] = def.wear.max_charges
	if not bool(out["has"]):
		out["got"] = def.wear.max_charges
		return out
	var v := int(entry[CrystalRoll.CHARGES])
	out["got"] = clampi(v, 0, def.wear.max_charges)
	out["clamped"] = int(out["got"]) != v
	return out


## 对照敌人一路：两份流副本分别跑解释和 EnemyPlacer.roll_crystals（在条目副本上），比条目和之后的下一个随机值
static func check_enemy(placed: Array, items: ItemDatabase, rng: RandomNumberGenerator,
		fixed: Array[StringName] = [], rarity_cap: int = -1) -> Dictionary:
	var a := copy_rng(rng)
	var b := copy_rng(rng)
	var e := explain_enemy(placed, items, a, fixed, rarity_cap)
	var want: Array = placed.duplicate(true)
	EnemyPlacer.roll_crystals(want, items, b, fixed, rarity_cap)
	var same := JSON.stringify(e["entries"]) == JSON.stringify(want)
	var na := a.randf()
	var nb := b.randf()
	return {"ok": same and na == nb, "same_entries": same, "same_next": na == nb, "want": want, "got": e["entries"], "draws": e["draws"]}


## 对照搜索一路：换品与原 reroll_ids、次数与原 roll_charges_of（在新建实例上）同流一致，主流不被派生流消耗
static func check_search(ids: Array[StringName], items: ItemDatabase, crng: RandomNumberGenerator) -> Dictionary:
	var a := copy_rng(crng)
	var b := copy_rng(crng)
	var e := explain_search_ids(ids, items, a)
	var want := CrystalRoll.reroll_ids(ids, items, b)
	var insts: Array = []
	for id in want:
		var d := items.get_def(id)
		if d != null:
			insts.append(ItemInstance.create_preview(d, 0, insts.size() + 1))
	var ec := explain_search_charges(insts, a)
	CrystalRoll.roll_charges_of(insts, b)
	var same_c := true
	for at in insts.size():
		var r: Dictionary = (ec["rows"] as Array)[at]
		var inst := insts[at] as ItemInstance
		if int(r["charges"]) >= 0 and int(r["charges"]) != inst.charges():
			same_c = false
	var na := a.randf()
	var nb := b.randf()
	var same_ids: bool = e["ids"] == want
	return {"ok": same_ids and same_c and na == nb, "same_ids": same_ids, "same_charges": same_c, "same_next": na == nb,
		"want": want, "got": e["ids"], "rows": e["rows"], "charge_rows": ec["rows"]}
