## MOD-470：资产目录枚举与按类型装载 —— 隔离临时目录里的样本与真实资产目录（只读），独立列名、顺序、重数、类型，与 ContentPaths 对照（核对模块：core/run/mod_470/）
extends RefCounted

const M := preload("res://core/run/mod_470/mod470_asset_dir_check.gd")


static func _names(paths: Array) -> Array:
	return paths.map(func(p: String) -> String: return p.get_file())


static func run_sandbox(t: TestCase) -> void:
	t.begin("MOD-470 · 隔离样本：乱序写入的 .tres / .res 按字节序列出（大写在前、item10 在 item2 前）；多点文件名照认；大写后缀、备份、子目录、像资源的目录名都不认")
	var root := M.sandbox("t1")
	M.build(root)
	var r := M.compare(root, "BuffDef")
	t.check(r.same_names and r.same_order, "枚举与装载顺序与独立一致")
	t.eq(r.names, ["B_upper.tres", "a_first.res", "item10.tres", "item2.tres", "m.v2.tres", "mid.res", "plain.tres", "z_last.tres"], "八个，按字节序")
	t.eq(r.types, ["RecipeDef", "BuffDef", "BuffDef", "BuffDef", "RecipeDef", "RecipeDef", "Resource", "BuffDef"], "实际类型逐项")
	t.check(r.same_typed, "BuffDef 筛选与独立一致")
	t.eq(_names(r.typed), ["a_first.res", "item10.tres", "item2.tres", "z_last.tres"], "BuffDef 四个，顺序不变")
	t.eq(r.dropped, 4, "另外四个（配方三个、普通资源一个）被筛掉，不报")
	var rr := M.compare(root, "RecipeDef")
	t.eq(_names(rr.typed), ["B_upper.tres", "m.v2.tres", "mid.res"], "RecipeDef 三个")
	t.check(rr.same_typed, "RecipeDef 筛选与独立一致")
	var sub := M.compare(root.path_join("sub"))
	t.eq(sub.names, ["inner.tres"], "子目录要单独列，上一层不进来")
	M.drop(root)
	t.check(not DirAccess.dir_exists_absolute(root), "隔离目录删掉了")


static func run_ids(t: TestCase) -> void:
	t.begin("MOD-470 · 作者 id：只认小写 .json，多点文件名去掉最后一个后缀；大写 .JSON、.json.bak 不认")
	var root := M.sandbox("t2")
	M.build(root)
	var r := M.compare_ids(root)
	t.check(r.same, "与独立一致")
	t.eq(r.ids, ["a_first", "two.dots"], "a_first 与 two.dots（id 里带点）")
	M.drop(root)


static func run_empty_missing(t: TestCase) -> void:
	t.begin("MOD-470 · 空目录与缺目录：都返回空，不报错")
	var root := M.sandbox("t3")
	var r := M.compare(root, "BuffDef")
	t.eq([r.names, r.typed, M.compare_ids(root).ids], [[], [], []], "空目录：全空")
	M.drop(root)
	r = M.compare(root, "BuffDef")
	t.eq([r.names, r.loaded, r.typed, M.compare_ids(root).ids], [[], [], [], []], "缺目录：全空")
	t.check(r.same_names and r.same_typed, "与独立一致")


static func run_remap(t: TestCase) -> void:
	t.begin("MOD-470 · .remap 与同名共存只核枚举与重数：a.tres 与 a.tres.remap 列两次；只有 b.res.remap 列出 b.res；两层 .remap 与 .json.remap 不认")
	var root := M.sandbox("t4")
	M.build_remap(root)
	var r := M.names_only(root)
	t.check(r.same_names, "与独立一致")
	t.eq(r.names, ["a.tres", "a.tres", "b.res"], "a.tres 两次（重数 2）、b.res 一次")
	t.eq(r.dups, ["a.tres"], "重复的是 a.tres")
	t.eq([r.ids, r.own_ids], [[], []], "c.json.remap 不进作者 id")
	M.drop(root)


static func run_real(t: TestCase) -> void:
	t.begin("MOD-470 · 真实资产目录只读逐项：枚举、装载顺序、类型筛选都与独立一致；作者目录 id 一致；目录与导出配置没被改动")
	var r := M.real()
	for row in r.rows:
		t.check(row.same_names and row.same_order and row.dups.is_empty(), "%s：%d 个，枚举与顺序一致、无重复" % [row.dir, row.names.size()])
		if row.has("same_typed"):
			t.check(row.same_typed and row.dropped == 0, "%s：类型筛选一致、没有被筛掉的" % row.dir)
	for row in r.ids:
		t.check(row.same and not row.ids.is_empty(), "%s：%d 个 id 一致" % [row.dir, row.ids.size()])
	t.check(r.untouched, "没被改动")
