extends RefCounted
## MOD-388：三档摘要与可续玩文件的对应。独立临时根目录里造空位、全满、单有 run、只剩 .prev、主件坏但上一份在、只剩 .bak、
## 缺物品库、两份版本分别超限和旧版本；四份文件实测修改时间取最大核摘要；两轮后核样本字节、时间未变。不调 open / 迁移 / 删除 / 换位。

const K := preload("res://core/run/mod_388/mod388_keys.gd")
const S := preload("res://core/run/mod_388/mod388_slots.gd")
const ROOT := "user://m388_slots"


static func _wipe(dir: String) -> void:
	var a := ProjectSettings.globalize_path(dir)
	if not DirAccess.dir_exists_absolute(a):
		return
	for d in DirAccess.get_directories_at(a):
		_wipe("%s/%s" % [dir, d])
	for f in DirAccess.get_files_at(a):
		DirAccess.remove_absolute("%s/%s" % [a, f])
	DirAccess.remove_absolute(a)


static func _fresh(tag: String) -> SaveSlots:
	var root := "%s_%s" % [ROOT, tag]
	_wipe(root)
	var s := SaveSlots.new(root)
	for n in range(1, SaveSlots.COUNT + 1):
		s.ensure_dir(n)
	return s


static func _w(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _meta_text(runs: int, version: int = MetaState.SAVE_VERSION) -> String:
	var m := MetaState.new()
	m.runs = runs
	m.extractions = runs - 1
	m.deaths = 1
	var d: Dictionary = JSON.parse_string(MetaSave.to_text(m))
	d["version"] = version
	return JSON.stringify(d)


static func _touch(path: String, t: int) -> void:
	OS.execute("touch", ["-m", "-d", "@%d" % t, ProjectSettings.globalize_path(path)])


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-388 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var s := _fresh("keys")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "1"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(S.detail(s, null, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var d := S.detail(s, null)
	t.eq([d["on"], d["first_empty"], d["orig_first_empty"]], [true, 1, 1], "空根目录：第一个空位都是 1")
	_wipe(s.root)


static func run_empty_full(t: TestCase) -> void:
	t.begin("MOD-388 · 空位与全满：exists / first_empty 与原实现同")
	var db := _db()
	var s := _fresh("full")
	for n in [1, 2, 3]:
		var c := S.compare(s, n, db)
		t.eq([c["orig"]["exists"], c["mine"]["exists"], c["diff"]], [false, false, []], "空位 %d：两边都说没有" % n)
	for n in [1, 2, 3]:
		_w(s.meta_path(n), _meta_text(n))
	t.eq([S.first_empty(s), s.first_empty()], [-1, -1], "全满：都给 -1")
	for n in [1, 2, 3]:
		var c := S.compare(s, n, db)
		t.eq([c["diff"], c["orig"]["runs"], c["mine"]["counts_from"]], [[], n, "meta"], "第 %d 位：局数 %d，与原同" % [n, n])
	_wipe(s.root)


static func run_partial(t: TestCase) -> void:
	t.begin("MOD-388 · 单有 run、只剩 .prev、主件坏但上一份在、只剩 .bak：存在 / 能解析 / 版本分开记")
	var db := _db()
	var s := _fresh("part")
	_w(s.run_path(1), "{\"version\": %d}" % RunState.SAVE_VERSION)
	var c1 := S.compare(s, 1, db)
	t.eq([c1["orig"]["exists"], c1["orig"]["has_run"], c1["orig"]["runs"], c1["diff"]], [true, true, 0, []], "单有 run：算有档、有一局、局数 0")
	t.eq([c1["rows"]["run"]["parse"], c1["rows"]["meta"]["parse"]], ["ok", "missing"], "run 能解析，meta 缺")

	_w(AtomicFile.prev_path(s.meta_path(2)), _meta_text(4))
	var c2 := S.compare(s, 2, db)
	t.eq([c2["orig"]["exists"], c2["orig"]["runs"], c2["mine"]["counts_from"], c2["diff"]], [true, 4, "meta_prev", []], "只剩 .prev：算有档，局数从上一份读出 4")

	_w(s.meta_path(3), "{broken")
	_w(AtomicFile.prev_path(s.meta_path(3)), _meta_text(5))
	var c3 := S.compare(s, 3, db)
	t.eq([c3["rows"]["meta"]["parse"], c3["rows"]["meta"]["version"], c3["rows"]["meta_prev"]["parse"]], ["bad", -1, "ok"], "主件坏：能读到文件、解析失败、版本不可读；上一份正常")
	t.eq([c3["orig"]["runs"], c3["mine"]["counts_from"], c3["orig"]["newer"], c3["diff"]], [5, "meta_prev", 0, []], "主件坏但上一份在：局数 5 来自上一份")

	var s2 := _fresh("bak")
	_w("%s/1/meta.json.1700000000.bak" % s2.root, _meta_text(9))
	var c4 := S.compare(s2, 1, db)
	t.eq([c4["orig"]["exists"], c4["mine"]["exists"], c4["rows"]["baks"], S.first_empty(s2), s2.first_empty()], [false, false, ["meta.json.1700000000.bak"], 1, 1], "只剩 .bak：不算存档，第 1 位仍是空位")
	_wipe(s.root)
	_wipe(s2.root)


static func run_versions(t: TestCase) -> void:
	t.begin("MOD-388 · 缺物品库、两份版本分别超限、旧版本：原摘要的取法与副作用")
	var db := _db()
	var s := _fresh("ver")
	_w(s.meta_path(1), _meta_text(3))
	var c1 := S.compare(s, 1, null)
	t.eq([c1["orig"]["exists"], c1["orig"]["runs"], c1["mine"]["runs"]], [true, 0, 3], "缺物品库：原摘要不读局外，局数写 0；文件里是 3（单列差异）")
	t.eq(c1["diff"].map(func(x: Array) -> String: return String(x[0])), ["runs", "extractions", "deaths"], "差异只在三项计数")

	_w(s.meta_path(2), _meta_text(3, MetaState.SAVE_VERSION + 5))
	_w(s.run_path(2), "{\"version\": %d}" % RunState.SAVE_VERSION)
	var c2 := S.compare(s, 2, db)
	t.eq([c2["orig"]["newer"], c2["mine"]["newer"], c2["orig"]["runs"], c2["mine"]["counts_from"]], [MetaState.SAVE_VERSION + 5, MetaState.SAVE_VERSION + 5, 0, "none"], "局外版本超限：newer = 那个版本，局数不读")
	_w(s.meta_path(3), _meta_text(3))
	_w(s.run_path(3), "{\"version\": %d}" % (RunState.SAVE_VERSION + 2))
	var c3 := S.compare(s, 3, db)
	t.eq([c3["orig"]["newer"], c3["diff"]], [RunState.SAVE_VERSION + 2, []], "局内版本超限：newer = 局内的版本，局数照读")
	t.check(c1["added"].is_empty() and c2["added"].is_empty() and c3["added"].is_empty(), "以上几种：原摘要没往盘上写东西")

	var s2 := _fresh("old")
	_w(s2.meta_path(1), _meta_text(3, MetaState.SAVE_VERSION - 1))
	var o1 := S.compare(s2, 1, db)
	t.eq(o1["added"], ["meta.json.v%d.bak" % (MetaState.SAVE_VERSION - 1)], "旧版本：原摘要读局外时顺手写了一份迁移前备份（交检验线参考）")
	t.eq([o1["changed"], o1["gone"], o1["mine"]["counts_from"]], [[], [], "none"], "主文件本身没改；独立复算不迁移，不读局数")
	var o2 := S.compare(s2, 1, db)
	t.eq([o2["added"], o2["changed"], o2["diff"]], [[], [], o1["diff"]], "第二轮：不再新增，结果与第一轮同")
	_wipe(s.root)
	_wipe(s2.root)


static func run_modified(t: TestCase) -> void:
	t.begin("MOD-388 · 修改时间：四份文件实测时间取最大；两轮后样本字节与时间不变")
	var db := _db()
	var s := _fresh("time")
	var run := s.run_path(1)
	var meta := s.meta_path(1)
	_w(run, "{\"version\": %d}" % RunState.SAVE_VERSION)
	_w(meta, _meta_text(2))
	_w(AtomicFile.prev_path(run), "{\"version\": %d}" % RunState.SAVE_VERSION)
	_w(AtomicFile.prev_path(meta), _meta_text(1))
	var times := [1700000100, 1700000400, 1700000300, 1700000200]
	var paths := [run, meta, AtomicFile.prev_path(run), AtomicFile.prev_path(meta)]
	for k in 4:
		_touch(paths[k], times[k])
	var got: Array = paths.map(func(p: String) -> int: return int(FileAccess.get_modified_time(p)))
	t.eq(got, times, "四份文件的实测修改时间")
	var before := S.disk(s.root)
	var c := S.compare(s, 1, db)
	t.eq([c["orig"]["modified"], c["mine"]["modified"], c["diff"]], [1700000400, 1700000400, []], "摘要时间 = 四份里最大的（局外主文件）")
	_touch(AtomicFile.prev_path(run), 1700000900)
	t.eq(S.compare(s, 1, db)["orig"]["modified"], 1700000900, "上一份更新：摘要跟着取它")
	_touch(AtomicFile.prev_path(run), 1700000300)
	var again := S.compare(s, 1, db)
	t.eq([S.disk(s.root), again["added"], again["changed"]], [before, [], []], "两轮后：所有样本的大小、时间、摘要都没变")
	t.check(not before.keys().any(func(p: String) -> bool: return not p.begins_with(s.root)), "只碰临时根目录")
	_wipe(s.root)
