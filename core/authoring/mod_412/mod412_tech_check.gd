## MOD-412：科技等级配置与生成效果对应 —— 沿 [method TechsTable.fields] → [method TechsTable.generate] / [method TechsTable.build] → 只读镜像
## [method TechsTable.markdown]，逐级对照每个科技的钱 / 见识 / 材料、效果参数、`tech_<id>_<级>` 增益 ID 与节点里的引用顺序。
## 只在表格副本上改（[method clone]）；不写回 JSON、不删资产、不碰科技树布局和存档点亮，不跑正式导入工具。
class_name Mod412TechCheck
extends RefCounted


## 读一份表（只读）
static func sheets() -> Dictionary:
	return XlsxReader.read(TechsTable.PATH)


## 深拷贝一份表来改
static func clone(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


## 某张表的表头下标
static func col(s: Dictionary, sheet: String, name: String) -> int:
	return (s[sheet][0] as Array).find(name)


## 等级表里科技 [param id] 第 [param lv] 级那一行在表里的下标（表头是 0）；没有 -1
static func level_row(s: Dictionary, id: String, lv: int) -> int:
	var rows: Array = s[TechsTable.SHEET_LEVELS]
	var ci := col(s, TechsTable.SHEET_LEVELS, "科技 id")
	var cl := col(s, TechsTable.SHEET_LEVELS, "级")
	for i in range(1, rows.size()):
		var r: Array = rows[i]
		if r.size() > maxi(ci, cl) and XlsxReader.cell_text(r[ci]) == id and XlsxReader.cell_text(r[cl]) == str(lv):
			return i
	return -1


## 改一格（行不够长就补 null）
static func set_cell(s: Dictionary, sheet: String, row: int, name: String, v: Variant) -> void:
	var c := col(s, sheet, name)
	var r: Array = s[sheet][row]
	while r.size() <= c:
		r.append(null)
	r[c] = v


## 等级表追加一行：{表头: 值}
static func add_level(s: Dictionary, values: Dictionary) -> void:
	var head: Array = s[TechsTable.SHEET_LEVELS][0]
	var r: Array = []
	r.resize(head.size())
	for k in values:
		r[head.find(k)] = values[k]
	(s[TechsTable.SHEET_LEVELS] as Array).append(r)


## 独立重算：{文件: {kind: tech|buff, id, tier（buff 的级，1 起）, funds, insight, items, params, type, buffs（节点引用顺序）}}
static func expect(f: Dictionary) -> Dictionary:
	var out := {}
	for id in f:
		var t: Dictionary = f[id]
		var buffs: Array = []
		if t["effect"] == "tech_run_buff":
			for k in (t["tiers"] as Array).size():
				var bid := "tech_%s_%d" % [id, k + 1]
				buffs.append(bid)
				out[ContentPaths.authoring_file("run_buffs", bid)] = {"kind": "buff", "id": bid, "tier": k + 1,
					"type": XlsxReader.cell_text((t["params"] as Dictionary).get("effect", "")), "params": t["tiers"][k]["params"]}
		var tiers: Array = []
		for tier in t["tiers"]:
			tiers.append({"funds": int(tier["funds"]), "insight": int(tier.get("insight", 0)), "items": tier["items"]})
		var node_params: Dictionary = (t["params"] as Dictionary).duplicate()
		node_params.erase("effect")
		out[ContentPaths.authoring_file("techs", id)] = {"kind": "tech", "id": id, "type": t["effect"], "tiers": tiers, "buffs": buffs, "params": node_params}
	return out


static func _num_eq(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k in a:
			if not (b as Dictionary).has(k) or not _num_eq(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not _num_eq(a[i], b[i]):
				return false
		return true
	return a == b


## 生成结果逐级对独立重算：{rows: [{file, field, want, got, ok}], missing, extra, bad（不一致行数）}
static func compare(gen: Dictionary, f: Dictionary) -> Dictionary:
	var want := expect(f)
	var rows: Array = []
	var add := func(file: String, field: String, w: Variant, g: Variant) -> void:
		rows.append({"file": file, "field": field, "want": w, "got": g, "ok": _num_eq(w, g)})
	for file in want:
		if not gen.has(file):
			continue
		var e: Dictionary = want[file]
		var g: Dictionary = gen[file]
		if e["kind"] == "tech":
			var gt: Array = g.get("tiers", [])
			add.call(file, "级数", (e["tiers"] as Array).size(), gt.size())
			for k in mini(gt.size(), (e["tiers"] as Array).size()):
				var et: Dictionary = e["tiers"][k]
				var gk: Dictionary = gt[k]
				add.call(file, "%d 级 钱" % (k + 1), et["funds"], int(gk.get("funds", 0)))
				add.call(file, "%d 级 见识" % (k + 1), et["insight"], int(gk.get("insight", 0)))
				add.call(file, "%d 级 材料" % (k + 1), et["items"], gk.get("items", {}))
			var ge: Dictionary = g.get("effect", {})
			add.call(file, "效果构件", e["type"], ge.get("type", ""))
			add.call(file, "增益引用（次序）", e["buffs"], ge.get("buffs", []))
			for k in e["params"]:
				add.call(file, "构件参数 " + String(k), e["params"][k], ge.get(k))
		else:
			var effs: Array = g.get("effects", [])
			var g0: Dictionary = effs[0] if not effs.is_empty() else {}
			add.call(file, "效果条数", 1, effs.size())
			add.call(file, "效果类型", e["type"], g0.get("type", ""))
			var gp := g0.duplicate()
			gp.erase("type")
			var filled := fill_defaults(String(e["type"]), gp, e["params"])
			add.call(file, "%d 级 效果参数" % int(e["tier"]), e["params"], filled["params"])
			if not (filled["defaulted"] as Array).is_empty():
				rows.append({"file": file, "field": "%d 级 省略的默认值" % int(e["tier"]), "want": filled["defaulted"], "got": filled["defaulted"], "ok": true, "note": "导出时省略（等于效果脚本的默认值）"})
			add.call(file, "scope", "META", g.get("scope", ""))
	var missing: Array = want.keys().filter(func(x): return not gen.has(x))
	var extra: Array = gen.keys().filter(func(x): return not want.has(x))
	return {"rows": rows, "missing": missing, "extra": extra, "bad": rows.filter(func(r): return not bool(r["ok"])).size(), "files": want.size()}


## 导出时等于默认值的字段不写：把 [param want] 里有、[param got] 里没有的键，用效果脚本（[constant RunRegistry.RUN_EFFECTS]）新建实例的默认值补上。
## 返回 {params: 补完的, defaulted: [补了哪些键]}；脚本里没有这个属性的不补（照样算缺）
static func fill_defaults(type: String, got: Dictionary, want: Dictionary) -> Dictionary:
	var out := got.duplicate()
	var defaulted: Array = []
	var path := String(RunRegistry.RUN_EFFECTS.get(StringName(type), ""))
	var inst: Object = (load(path) as Script).new() if path != "" and ResourceLoader.exists(path) else null
	for k in want:
		if out.has(k) or inst == null:
			continue
		var v: Variant = inst.get(String(k))
		if v != null:
			out[k] = v
			defaulted.append(String(k))
	return {"params": out, "defaulted": defaulted}


## 一个问题落在哪：{sheet, id, level（没有 ""）, text}
static func locate(problem: String) -> Dictionary:
	var re := RegEx.new()
	re.compile("^(节点|等级)/([a-z0-9_]+)(?: 第 (\\S+) 级)?")
	var m := re.search(problem)
	if m == null:
		return {"sheet": "", "id": "", "level": "", "text": problem}
	return {"sheet": m.get_string(1), "id": m.get_string(2), "level": m.get_string(3), "text": problem}


## 一份表走一遍：{problems, located, built（build 的结果）, built_empty, fields_left（调用方传进去的 f 被并进了多少个科技 —— 出错时的残留）,
## partial（只调 fields + generate、不经 build 时会生成几份）, cmp（成功时对独立重算）, mirror_rows（镜像等级表行数）, tiers_total}
static func run_case(s: Dictionary) -> Dictionary:
	var problems: Array[String] = []
	var f := {}
	var built := TechsTable.build(s, problems, f)
	var p2: Array[String] = []
	var fields := TechsTable.fields(s, p2)
	var p3: Array[String] = []
	var partial := TechsTable.generate(fields, p3)
	var tiers_total := 0
	for id in f:
		tiers_total += (f[id]["tiers"] as Array).size()
	var mirror := TechsTable.markdown(f)
	var level_part := mirror.get_slice("## 等级", 1)
	var mirror_rows := 0
	for line in level_part.split("\n"):
		if line.begins_with("| ") and not line.begins_with("| 科技 id"):
			mirror_rows += 1
	return {"problems": problems, "located": problems.map(func(x): return locate(x)), "built": built, "built_empty": built.is_empty(),
		"fields_left": f.size(), "partial": partial.size(), "cmp": compare(built, f) if not built.is_empty() else {},
		"mirror_rows": mirror_rows, "tiers_total": tiers_total}


## 归表管的资产与镜像的指纹（核「没写回也没删」）
static func assets_print() -> String:
	var parts: Array[String] = []
	for file in TechsTable.owned_files():
		parts.append("%s:%s" % [file, FileAccess.get_md5(file)])
	parts.append("%s:%s" % [TechsTable.MIRROR, FileAccess.get_md5(TechsTable.MIRROR)])
	parts.append("%s:%s" % [TechsTable.PATH, FileAccess.get_md5(TechsTable.PATH)])
	parts.sort()
	return "\n".join(parts)
