## MOD-468：剩余耐久对应的图档与破损稀有度。
## 原 WearProfile.art_variant(剩余)：满 → -1（本图）；≤ 0 → 0（碎图）；其余 ceil(剩余 × (张数 − 1) ÷ 满)（浮点）夹在 1～张数 − 1。
## 原 ItemInstance.charges / is_broken / rarity / spend_charge：缺次数按满；== 0 才算碎，碎了稀有度降 broken_rarity_drop 档（不低于 0）；扣次不低于 0。
## 这里用整数区间独立还原图号（(剩余 × 档数 + 满 − 1) ÷ 满）与稀有度，用留在原格的普通物品逐次扣到零、零再扣、存读回，和原值对照；
## 单列「可能取到而清单里没有这张图」的值。只按清单说有没有图，不加载图片，不算渲染通过；不重算名称前缀或战后扣次；只读，不改宿主。
class_name Mod468Art
extends RefCounted

const MANIFEST := "res://assets/items/manifest.json"
const NONE := -999     # 「缺次数」：不写 charges


static func wear(max_c: int, levels: int, drop: int) -> WearProfile:
	var w := WearProfile.new()
	w.max_charges = max_c
	w.art_levels = levels
	w.broken_rarity_drop = drop
	return w


static func def_of(id: String, rarity: int, w: WearProfile) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName("mod468_" + id)
	d.shape = ItemShape.new()
	d.shape.cells = [Vector2i.ZERO] as Array[Vector2i]
	d.rarity = rarity
	d.wear = w
	return d


## 验收情形：满次、张数、破损降档、稀有度、起始剩余（NONE = 不写）
static func scenes() -> Array:
	return [
		{"name": "满九次四图", "max": 9, "levels": 4, "drop": 1, "rarity": 2, "start": NONE},
		{"name": "不能整除", "max": 7, "levels": 4, "drop": 1, "rarity": 2, "start": NONE},
		{"name": "图数多于次数", "max": 3, "levels": 10, "drop": 1, "rarity": 2, "start": NONE},
		{"name": "单图", "max": 5, "levels": 1, "drop": 1, "rarity": 2, "start": NONE},
		{"name": "缺次数", "max": 4, "levels": 4, "drop": 1, "rarity": 2, "start": NONE},
		{"name": "次数超满", "max": 4, "levels": 4, "drop": 1, "rarity": 2, "start": 6},
		{"name": "次数为负", "max": 4, "levels": 4, "drop": 1, "rarity": 2, "start": -2},
		{"name": "破损降档超过当前档", "max": 3, "levels": 4, "drop": 3, "rarity": 1, "start": NONE},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


# ---------- 独立还原 ----------

## 剩 c 次的图号（-1 = 本图）
static func band(c: int, max_c: int, levels: int) -> int:
	if c >= max_c:
		return -1
	if c <= 0:
		return 0
	var steps := maxi(1, levels - 1)
	@warning_ignore("integer_division")
	var v := (c * steps + max_c - 1) / max_c
	return clampi(v, 1, steps)


static func rarity_of(c: int, rarity: int, drop: int) -> int:
	return maxi(0, rarity - drop) if c == 0 else rarity


## 每张变体图对应的剩余区间：[[图号, 从, 到], …]（满次单列为 -1）
static func intervals(max_c: int, levels: int) -> Array:
	var out: Array = []
	for c in range(0, max_c + 1):
		var v := band(c, max_c, levels)
		if not out.is_empty() and int((out[-1] as Array)[0]) == v:
			(out[-1] as Array)[2] = c
		else:
			out.append([v, c, c])
	return out


## 能取到、但不在 c0～c<张数 − 1> 里的图号
static func unpainted(max_c: int, levels: int, have: Array = []) -> Array:
	var out: Array = []
	for row: Array in intervals(max_c, levels):
		var v := int(row[0])
		if v < 0:
			continue
		var listed := have.has("c%d" % v) if not have.is_empty() else v < levels
		if not listed and not out.has(v):
			out.append(v)
	return out


# ---------- 原入口 ----------

static func _db_with(d: ItemDef) -> ItemDatabase:
	var db := ItemDatabase.new()
	db.register(d)
	return db


## 逐次扣到零，零再扣一次，再存读回；每步原值与还原值
static func run(s: Dictionary) -> Dictionary:
	var w := wear(int(s["max"]), int(s["levels"]), int(s["drop"]))
	var d := def_of(String(s["name"]).md5_text().substr(0, 6), int(s["rarity"]), w)
	var inst := ItemInstance.create_preview(d, 0, 1)
	inst.uid = 46801
	if int(s["start"]) != NONE:
		inst.state[WearProfile.CHARGES_KEY] = int(s["start"])
	var g := GridInventory.new(Vector2i(3, 3), 468)
	g.place(inst, Vector2i(1, 1), 0)
	var steps: Array = []
	var bad: Array = []
	var guard := 0
	while true:
		var c := inst.charges()
		var step := {"c": c, "art": w.art_variant(c), "want": band(c, int(s["max"]), int(s["levels"])),
			"rar": inst.rarity(), "want_rar": rarity_of(c, int(s["rarity"]), int(s["drop"])), "broken": inst.is_broken()}
		steps.append(step)
		if int(step["art"]) != int(step["want"]) or int(step["rar"]) != int(step["want_rar"]):
			bad.append("剩 %d：图 %d / %d，稀有度 %d / %d" % [c, int(step["art"]), int(step["want"]), int(step["rar"]), int(step["want_rar"])])
		if c <= 0 or guard > 40:
			break
		var left := inst.spend_charge(1)
		if left != maxi(0, c - 1):
			bad.append("扣次 %d → %d" % [c, left])
		guard += 1
	# 零（或负）再扣
	var before := inst.charges()
	var again := inst.spend_charge(1)
	var after := inst.charges()
	var want_again := -1 if before < 0 else 0
	if again != want_again or after != before:
		bad.append("零再扣：返回 %d、剩 %d（扣前 %d）" % [again, after, before])
	var in_place := g.cell_uid(Vector2i(1, 1)) == inst.uid and inst.origin == Vector2i(1, 1) and g.item_count() == 1
	if not in_place:
		bad.append("没留在原格")
	# 存读回（经 JSON）
	var raw: Variant = JSON.parse_string(JSON.stringify(inst.to_dict()))
	var back := ItemInstance.from_dict(raw as Dictionary, _db_with(d))
	var rb := {"c": back.charges(), "art": w.art_variant(back.charges()), "rar": back.rarity()}
	if int(rb["c"]) != after or int(rb["art"]) != w.art_variant(after) or int(rb["rar"]) != inst.rarity():
		bad.append("读回 %s" % [rb])
	return {"name": s["name"], "steps": steps, "again": [before, again, after], "readback": rb, "in_place": in_place,
		"intervals": intervals(int(s["max"]), int(s["levels"])), "unpainted": unpainted(int(s["max"]), int(s["levels"])), "bad": bad}


# ---------- 实装道具与清单 ----------

static func manifest_variants() -> Dictionary:
	if not FileAccess.file_exists(MANIFEST):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not (data is Dictionary):
		return {}
	var out := {}
	var vs: Variant = (data as Dictionary).get("variants", {})
	if vs is Dictionary:
		for id: Variant in vs:
			out[String(id)] = (vs[id] as Array).map(func(x: Variant) -> String: return String(x)) if vs[id] is Array else []
	return out


## 实装的有耐久道具：每件能取到的图号、清单里的、能取到而没画的（赐福版先看自己再看原件）
static func content_rows(db: ItemDatabase) -> Array:
	var mv := manifest_variants()
	var rows: Array = []
	var ids := db.all_ids()
	ids.sort()
	for id: Variant in ids:
		var d := db.get_def(StringName(String(id)))
		if d == null or d.wear == null:
			continue
		var have: Array = []
		for k in [String(d.id), String(d.blessed_of) if d.is_blessed() else ""]:
			if k != "" and mv.has(k):
				have = mv[k]
				break
		var taken: Array = []
		for row: Array in intervals(d.wear.max_charges, d.wear.art_levels):
			if int(row[0]) >= 0:
				taken.append(int(row[0]))
		var missing: Array = []
		for v: int in taken:
			if not have.has("c%d" % v):
				missing.append(v)
		rows.append({"id": String(d.id), "max": d.wear.max_charges, "levels": d.wear.art_levels, "drop": d.wear.broken_rarity_drop,
			"rarity": d.rarity, "taken": taken, "have": have, "missing": missing,
			"out_of_levels": unpainted(d.wear.max_charges, d.wear.art_levels)})
	return rows


static func look(cfg: Mod468Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod468Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run(s))
	return {"rows": rows}
