## MOD-490、492（QA-Entrust-Coverage 事件和掉落第 2 项）：掉落规则的珍宝权重 treasure_weights 与额外奖励权重 bounty_weights.*
## 键只收规范十进制。运行时按 str(档位) 查键，04 / 03 / +4 查不到：单独 04 → 权重 0、额外奖励池空；3 与 03 并存 → 03 那份悄悄失效。
## 修：导入报错并定位表与键，不并权；规范写法、三张正式表副本、存盘读回与固定种子结果照旧
extends RefCounted

const TABLES := ["standard", "prologue", "slice_ruins"]
const SEEDS := 30


static func _data(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/authoring/drop_rules/%s.json" % name))


static func _import(data: Dictionary) -> Array:
	var rep := ImportReport.new()
	rep.source = "drop_rules/%s.json" % String(data.get("id", ""))
	var r := ContentImporter.import_of("drop_rules", data, ContentImporter.Context.new(), rep)
	return [r, rep]


## 这条报告里有一条错：指到 [param path]，消息里带着键
static func _has(rep: ImportReport, path: String, key: String) -> bool:
	return rep.errors.any(func(e: Dictionary) -> bool: return String(e["path"]) == path and String(e["message"]).contains("键 '%s'" % key))


static func _readback(r: DropRule) -> DropRule:
	var path := "user://qa_mod490_rule.tres"
	ResourceSaver.save(r, path)
	var b := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as DropRule
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return b


## 固定种子：珍宝档位、精英额外奖励的稀有度
static func _picks(r: DropRule, db: ItemDatabase) -> Array:
	var tiers: Array = []
	var bounty: Array = []
	for i in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = i + 7
		tiers.append(DropResolver._pick_rarity(r, null, rng))
		if not r.bounty_rarities(&"elite").is_empty():
			rng.seed = i + 7
			var id := DropResolver.bounty_pick(r, db, &"elite", rng)
			bounty.append(-1 if id == &"" else db.get_def(id).rarity)
	return [tiers, bounty]


static func run_reject_noncanonical(t: TestCase) -> void:
	t.begin("MOD-490、492 · 单独 04、3 与 03 并存、+4：珍宝 / 额外奖励权重都拒绝，定位表与键，不并权")
	var bad := [{"04": 7}, {"3": 1, "03": 9, "4": 2}, {"+4": 7}]
	var keys := ["04", "03", "+4"]
	for i in bad.size():
		var w: Dictionary = bad[i]
		# 只坏珍宝表
		var d := _data("standard")
		d["treasure_weights"] = w
		var res := _import(d)
		var rep: ImportReport = res[1]
		t.check(not rep.ok(), "珍宝 %s：导入失败" % str(w))
		t.check(_has(rep, "treasure_weights", keys[i]), "珍宝 %s：错误指到 treasure_weights 的键 '%s'" % [str(w), keys[i]])
		t.check(rep.errors.all(func(e: Dictionary) -> bool: return String(e["path"]) == "treasure_weights"), "珍宝 %s：别的表不报错" % str(w))
		t.check(rep.errors.all(func(e: Dictionary) -> bool: return String(e["source"]) == "drop_rules/standard.json"), "珍宝 %s：错误带出处文件" % str(w))
		# 只坏额外奖励表（精英）
		var d2 := _data("standard")
		(d2["bounty_weights"] as Dictionary)["elite"] = w
		var rep2: ImportReport = _import(d2)[1]
		t.check(not rep2.ok(), "精英额外奖励 %s：导入失败" % str(w))
		t.check(_has(rep2, "bounty_weights.elite", keys[i]), "精英额外奖励 %s：错误指到 bounty_weights.elite 的键 '%s'" % [str(w), keys[i]])
		t.check(rep2.errors.all(func(e: Dictionary) -> bool: return String(e["path"]) == "bounty_weights.elite"), "精英额外奖励 %s：别的表不报错" % str(w))
	# 3 与 03 并存：只报 03，3 本身合法
	var d3 := _data("standard")
	d3["treasure_weights"] = {"3": 1, "03": 9, "4": 2}
	var rep3: ImportReport = _import(d3)[1]
	t.eq(rep3.errors.size(), 1, "3 与 03 并存：只报一条（03）")
	t.check(not _has(rep3, "treasure_weights", "3"), "合法的 3 不报")
	# 原有档位范围与正权重检查照旧
	var d4 := _data("standard")
	(d4["bounty_weights"] as Dictionary)["elite"] = {"5": 1}
	t.check(_has(_import(d4)[1], "bounty_weights.elite", "5"), "额外奖励 5 档照旧拒绝（首版不出神话）")
	var d5 := _data("standard")
	d5["treasure_weights"] = {"bad": 1}
	t.check(_has(_import(d5)[1], "treasure_weights", "bad"), "非数字键照旧拒绝")
	var d6 := _data("standard")
	d6["treasure_weights"] = {"4": 0}
	t.check(not (_import(d6)[1] as ImportReport).ok(), "零权重照旧拒绝")


static func run_canonical_and_formal(t: TestCase) -> void:
	t.begin("MOD-490、492 · 规范写法与三张正式表副本：导入通过，存盘读回权重不变，固定种子结果与正式资产一致")
	var db := ItemDatabase.new()
	db.load_dir()
	for w in [{"4": 7}, {"3": 10, "4": 2}]:
		var d := _data("standard")
		d["treasure_weights"] = w
		(d["bounty_weights"] as Dictionary)["elite"] = w
		var res := _import(d)
		var rep: ImportReport = res[1]
		t.check(rep.ok(), "规范 %s：导入通过 %s" % [str(w), rep.to_text()])
		if not rep.ok():
			continue
		var r: DropRule = res[0]
		var b := _readback(r)
		var weights := [b.treasure_weight(3), b.treasure_weight(4), b.bounty_weight(&"elite", 3), b.bounty_weight(&"elite", 4)]
		t.eq(weights, [float(w.get("3", 0)), float(w["4"]), float(w.get("3", 0)), float(w["4"])], "规范 %s：读回权重" % str(w))
		t.eq(_picks(b, db), _picks(r, db), "规范 %s：读回后固定种子结果不变" % str(w))
		t.check(not (_picks(b, db)[1] as Array).has(-1), "规范 %s：额外奖励池不空" % str(w))
	for name in TABLES:
		var res := _import(_data(name))
		var rep: ImportReport = res[1]
		t.check(rep.ok(), "正式表 %s 副本：导入通过 %s" % [name, rep.to_text()])
		if not rep.ok():
			continue
		var b := _readback(res[0])
		var formal := load(ContentPaths.asset_file("drop_rules", name)) as DropRule
		t.check(formal != null, "正式资产 %s 在" % name)
		if formal == null:
			continue
		t.eq(b.treasure_weights, formal.treasure_weights, "%s：珍宝权重读回 = 正式资产" % name)
		t.eq(b.bounty_weights, formal.bounty_weights, "%s：额外奖励权重读回 = 正式资产" % name)
		t.eq(_picks(b, db), _picks(formal, db), "%s：固定种子结果 = 正式资产" % name)
