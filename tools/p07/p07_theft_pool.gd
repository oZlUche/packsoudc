## P07-L2-15 the theft pool (nothing is saved, no real loot is rolled, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_theft_pool.gd -- --table
##                                                                             <- A1's tables (markdown) on stdout
## Every row is built from isolated copies of real item definitions (built by definition and number, no instance is
## made), locked into a pool with a sample seed; the draws use the pool's own random numbers.
## Exit 0 = the tables were written and the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are as before.
extends CliTool

const P := preload("res://core/run/faith/p07_theft_pool.gd")

const SEED := 20261222
const BATCH := "s1:R1:m1:E1:loot"
const SAMPLES := 10000


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		print("usage: -- --table")
		finish(1)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func def_of(id: String) -> ItemDef:
	return load("res://data/items/%s.tres" % id) as ItemDef


static func e(id: String, uid: int, extra: Dictionary = {}, batch := BATCH) -> Dictionary:
	return P.entry_of_def(def_of(id), uid, batch, extra)


static func name_of(s: Dictionary, k: String) -> String:
	var en := P.entry(s, k)
	return "%s #%d" % [Names.of(def_of(String(en["id"])), "zh"), int(en["uid"])]


static func names(s: Dictionary, keys: Array) -> String:
	if keys.is_empty():
		return "（无）"
	var out := PackedStringArray()
	for k in keys:
		out.append(name_of(s, String(k)))
	return "、".join(out)


static func table() -> String:
	var lines := PackedStringArray()
	lines.append("# P07-L2-15 原掉落锁定 · A1 表")
	lines.append("")
	_screen(lines)
	_identity(lines)
	_sizes(lines)
	_repeat(lines)
	_counts(lines)
	return "\n".join(lines)


static func _screen(lines: PackedStringArray) -> void:
	lines.append("## 筛选（一份混合的隔离副本，按实例编号锁定）")
	lines.append("|实例|名称|格数|重量|结果|")
	lines.append("|---:|---|---:|---:|---|")
	var rows: Array = [["shortsword", {}], ["salve", {}], ["earth_crystal", {"count": 5}], ["gold_nugget", {}], ["bag_small", {}],
		["ticket_standard", {}], ["commission_letter", {}], ["bengshan", {}], ["bengshan_lesser", {}], ["legion_phalera", {}],
		["forge_token", {}], ["spyglass", {}], ["salve", {"guarded": true}], ["salve", {"src": P.SRC_CHEST}]]
	var entries: Array = []
	for i in rows.size():
		entries.append(e(String(rows[i][0]), i + 1, rows[i][1]))
	var s := P.lock("E1", BATCH, entries, SEED)
	for k in s["order"]:
		var en := P.entry(s, String(k))
		var why := String(en["why"])
		var note := "进池" if why == "" else "不进：" + P.text(why)
		if int(en["count"]) > 1:
			note += "（一摞 %d 个，算一件）" % int(en["count"])
		lines.append("|%d|%s|%d|%d|%s|" % [int(en["uid"]), Names.of(def_of(String(en["id"])), "zh"), int(en["cells"]), int(en["weight"]), note])
	lines.append("")


static func _identity(lines: PackedStringArray) -> void:
	lines.append("## 同名不同身份（A、B 为两把短剑，C 为小背包）")
	var abc: Array = [e("shortsword", 11), e("shortsword", 12), e("bag_small", 13)]
	var a := P.key_of(BATCH, 11)
	var b := P.key_of(BATCH, 12)
	var sd := SEED
	while P.draw(P.lock("E1", BATCH, abc, sd), 1, 1) != [a]:
		sd += 1
	var s := P.lock("E1", BATCH, abc, sd)
	lines.append("种子 %d（第一手第一件是 A）" % sd)
	lines.append("|步|操作|结果|池里|")
	lines.append("|---:|---|---|---|")
	var n := 0
	var hint := P.mark_preview(s, 1)
	n += 1
	lines.append("|%d|暗记预告|%s|%s|" % [n, P.text("mark") % P.text(String(hint["tier"])), names(s, s["pool"])])
	s = P.see_mark(s)["state"]
	n += 1
	lines.append("|%d|第 1 手候选（一件）|%s|%s|" % [n, names(s, P.draw(s, 1, 1)), names(s, s["pool"])])
	n += 1
	lines.append("|%d|第 1 手候选（两件，有眼力）|%s|%s|" % [n, names(s, P.draw(s, 1, 2)), names(s, s["pool"])])
	n += 1
	lines.append("|%d|再问一次第 1 手|%s（不重抽）|%s|" % [n, names(s, P.draw(s, 1, 2)), names(s, s["pool"])])
	var got := P.take(s, b, 1, 1)
	s = got["state"]
	n += 1
	lines.append("|%d|选 B|拿到 %s|%s（A 留池）|" % [n, name_of(s, b), names(s, s["pool"])])
	n += 1
	lines.append("|%d|再拿 B|%s|%s|" % [n, P.text(String(P.take(s, b, 2, 1)["why"])), names(s, s["pool"])])
	n += 1
	lines.append("|%d|拿 C|%s|%s|" % [n, P.text(String(P.take(s, P.key_of(BATCH, 13), 2, 1)["why"])), names(s, s["pool"])])
	n += 1
	lines.append("|%d|第 2 手候选|%s|%s|" % [n, names(s, P.draw(s, 2, 2)), names(s, s["pool"])])
	lines.append("")
	lines.append("同形不同重与一摞：")
	lines.append("|实例|名称|格数|重量|数量|拿走后记下|")
	lines.append("|---:|---|---:|---:|---:|---|")
	var light := e("salve", 31)
	var heavy := e("salve", 32, {"weight_add": 2})
	var pile := e("earth_crystal", 33, {"count": 5})
	var s3 := P.lock("E2", BATCH, [light, heavy, pile], SEED)
	for en in [light, heavy, pile]:
		var r := P.take(s3, String(en["key"]), 1, 1)["res"] as Dictionary
		lines.append("|%d|%s|%d|%d|%d|%d 格、重 %d、%d 个|" % [int(en["uid"]), Names.of(def_of(String(en["id"])), "zh"), int(en["cells"]),
			int(en["weight"]), int(en["count"]), int(r["cells"]), int(r["weight"]), int(r["count"])])
	lines.append("")


static func _sizes(lines: PackedStringArray) -> void:
	lines.append("## 0、1、2、3 件")
	lines.append("|件数|抽一件|抽两件|抽五件（全部、不重复）|暗记预告|")
	lines.append("|---:|---|---|---|---|")
	for count in [0, 1, 2, 3]:
		var entries: Array = []
		for i in count:
			entries.append(e(["salve", "shortsword", "copper_ingot"][i], 40 + i))
		var s := P.lock("E1", BATCH, entries, SEED)
		var hint := P.mark_preview(s, 1)
		var shown := P.text(String(hint["why"])) if String(hint["tier"]) == "" else P.text(String(hint["tier"]))
		lines.append("|%d|%s|%s|%s|%s|" % [count, names(s, P.draw(s, 1, 1)), names(s, P.draw(s, 1, 2)), names(s, P.draw(s, 1, 5)), shown])
	var hidden := P.lock("E1", BATCH, [e("salve", 50)], SEED)
	lines.append("|1（敌情隐藏）|—|—|—|%s|" % P.text(String(P.mark_preview(hidden, 1, true)["why"])))
	lines.append("")


static func _repeat(lines: PackedStringArray) -> void:
	lines.append("## 固定种子重复")
	var entries: Array = [e("shortsword", 61), e("salve", 62), e("arrows", 63), e("copper_ingot", 64), e("bandage", 65)]
	var s := P.lock("E1", BATCH, entries, SEED)
	lines.append("|手|第一次|再锁一次|读回后|")
	lines.append("|---:|---|---|---|")
	var again := P.lock("E1", BATCH, entries, SEED)
	var back := P.read_back(s)
	for h in range(1, 6):
		lines.append("|%d|%s|%s|%s|" % [h, names(s, P.draw(s, h, 2)), "相同" if P.draw(again, h, 2) == P.draw(s, h, 2) else "不同",
			"相同" if P.draw(back, h, 2) == P.draw(s, h, 2) else "不同"])
	lines.append("")


static func _counts(lines: PackedStringArray) -> void:
	lines.append("## 多种子频数（第一手抽一件，种子 0～%d，样本 %d）" % [SAMPLES - 1, SAMPLES])
	for group in [[["shortsword", 11], ["shortsword", 12], ["salve", 13]],
			[["shortsword", 61], ["salve", 62], ["arrows", 63], ["copper_ingot", 64], ["bandage", 65]]]:
		var entries: Array = []
		for pair in group:
			entries.append(e(String(pair[0]), int(pair[1])))
		var counts := {}
		var s0 := P.lock("E1", BATCH, entries, 0)
		for sd in SAMPLES:
			var k := String(P.draw(P.lock("E1", BATCH, entries, sd), 1, 1)[0])
			counts[k] = int(counts.get(k, 0)) + 1
		lines.append("|实例|名称|次数|占比|应为|")
		lines.append("|---:|---|---:|---:|---:|")
		for k in s0["order"]:
			var c := int(counts.get(k, 0))
			lines.append("|%d|%s|%d|%.1f%%|%.1f%%|" % [int(P.entry(s0, String(k))["uid"]), Names.of(def_of(String(P.entry(s0, String(k))["id"])), "zh"),
				c, 100.0 * c / SAMPLES, 100.0 / entries.size()])
		lines.append("")
