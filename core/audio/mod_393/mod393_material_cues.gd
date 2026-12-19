## MOD-393：物品拿放的材质选择与音效表对应 —— 沿 [method SfxMaterial.of]、[method SfxMaterial.pick_cue]、[method SfxMaterial.place_cue]
## 与 [method CueTable.resolve]、[method CueTable.cue] 逐项还原：每组每个标签命没命中（标签 / 材质字段 / 都有）、第一个命中的是谁、没命中时按包还是按布；
## 再把拿起 / 放下的音效键分三列查：分类、查表（别名先解一层）、文件在不在。只读：不播放、不改表、不碰素材和音量。
class_name Mod393MaterialCues
extends RefCounted

## 选中的原因
const BY_GROUP := "group"      # 某组某标签第一个命中
const BY_BAG := "bag"          # 一组都没中，是包 → 皮
const BY_DEFAULT := "default"  # 一组都没中，不是包 → 布
const BY_NULL := "null"        # 没有定义 → 布
## 查表的结果
const FOUND := "found"
const MISSING := "missing"           # 表里没有这个名字（也不是别名）
const EMPTY_FILES := "empty_files"   # 表里有，但 files 是空的


## 一件物品的材质归类过程：{id, material, tags, is_bag, hits: [{group, tag, via: tag|material|both}], chosen, reason, tag（命中的那个）, pick, place}
## hits 列出**所有**命中（后面被前面挡住的也列），chosen 只看第一个。
static func trace(def: ItemDef) -> Dictionary:
	var row := {"id": "", "material": "", "tags": [], "is_bag": false, "hits": [], "chosen": SfxMaterial.CLOTH, "reason": BY_NULL, "tag": ""}
	if def != null:
		row["id"] = String(def.id)
		row["material"] = def.material
		row["tags"] = def.tags.map(func(x): return String(x))
		row["is_bag"] = def.is_bag
		for g in SfxMaterial.GROUPS:
			for tag in g[1]:
				var by_tag: bool = def.tags.has(tag)
				var by_mat: bool = def.material != "" and StringName(def.material) == tag
				if by_tag or by_mat:
					(row["hits"] as Array).append({"group": String(g[0]), "tag": String(tag), "via": "both" if by_tag and by_mat else ("tag" if by_tag else "material")})
		if not (row["hits"] as Array).is_empty():
			var first: Dictionary = row["hits"][0]
			row["chosen"] = StringName(first["group"])
			row["reason"] = BY_GROUP
			row["tag"] = first["tag"]
		elif def.is_bag:
			row["chosen"] = SfxMaterial.LEATHER
			row["reason"] = BY_BAG
		else:
			row["reason"] = BY_DEFAULT
	row["pick"] = StringName("bag.pick." + String(row["chosen"]))
	row["place"] = StringName("bag.place." + String(row["chosen"]))
	return row


## 一个音效键在表里：{cue, resolved, alias（是不是别名）, lookup: found|missing|empty_files, files: [{file, path, exists}], all_exist}
static func lookup(table: CueTable, name: StringName) -> Dictionary:
	var resolved := table.resolve(name)
	var c := table.cue(name)
	var state := MISSING
	if not c.is_empty():
		state = EMPTY_FILES if (c.get("files", []) as Array).is_empty() else FOUND
	var files: Array = []
	var all_exist := state == FOUND
	for f in c.get("files", []):
		var path := CueTable.ASSET_ROOT + String(f)
		var ok := ResourceLoader.exists(path) or FileAccess.file_exists(path)
		all_exist = all_exist and ok
		files.append({"file": String(f), "path": path, "exists": ok})
	return {"cue": name, "resolved": resolved, "alias": resolved != name, "lookup": state, "files": files, "all_exist": all_exist}


## 一件物品整条：归类（与 SfxMaterial 的实际结果对照）+ 拿起 / 放下各查一次
static func check(def: ItemDef, table: CueTable) -> Dictionary:
	var tc := trace(def)
	var pick := lookup(table, tc["pick"])
	var place := lookup(table, tc["place"])
	var agrees: bool = tc["chosen"] == SfxMaterial.of(def) and tc["pick"] == SfxMaterial.pick_cue(def) and tc["place"] == SfxMaterial.place_cue(def)
	return {"trace": tc, "pick": pick, "place": place, "agrees": agrees,
		"ok": agrees and bool(pick["all_exist"]) and bool(place["all_exist"])}


## 全库走一遍：{rows: [check…], by_class: {metal: n…}, by_reason: {group: n…}, shadowed: 被前组挡住的件数, bad: [没对上 / 缺声的 id]}
static func catalog(db: ItemDatabase, table: CueTable) -> Dictionary:
	var rows: Array = []
	var by_class := {}
	var by_reason := {}
	var shadowed := 0
	var bad: Array[String] = []
	var ids: Array = db.all_ids()
	ids.sort_custom(func(a, b): return String(a) < String(b))
	for id in ids:
		var r := check(db.get_def(id), table)
		rows.append(r)
		var tc: Dictionary = r["trace"]
		by_class[String(tc["chosen"])] = int(by_class.get(String(tc["chosen"]), 0)) + 1
		by_reason[tc["reason"]] = int(by_reason.get(tc["reason"], 0)) + 1
		var groups := {}
		for h in tc["hits"]:
			groups[h["group"]] = true
		if groups.size() > 1:
			shadowed += 1
		if not bool(r["ok"]):
			bad.append(String(id))
	return {"rows": rows, "by_class": by_class, "by_reason": by_reason, "shadowed": shadowed, "bad": bad}


## 三个材质 × 拿起 / 放下 一共 6 个键各查一次（不管有没有物品走到）
static func cue_grid(table: CueTable) -> Array:
	var out: Array = []
	for m in [SfxMaterial.METAL, SfxMaterial.LEATHER, SfxMaterial.CLOTH]:
		for verb in ["pick", "place"]:
			out.append(lookup(table, StringName("bag.%s.%s" % [verb, m])))
	return out
