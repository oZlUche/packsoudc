## MOD-513：预设地图文件的保存失败与载入判定（隔离临时目录；会打错误的样例都在子进程里跑）
extends RefCounted

const M := preload("res://core/run/mod_513/mod513_preset_file.gd")


static func _by(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		out[r.case] = r
	return out


static func run_all_cases(t: TestCase) -> void:
	t.begin("MOD-513 · 11 个样例：写入、解析、建图、公共校验与期望一致，隔离目录用完即删")
	var rows := M.all_rows()
	t.eq(rows.size(), 11, "11 个样例")
	for r in rows:
		t.check(r.bad.is_empty() and int(r.code) == 0, "%s：%s" % [r.case, "一致" if r.bad.is_empty() else str(r.bad)])
	t.check(not DirAccess.dir_exists_absolute("res://data/maps/mod513"), "没碰正式预设目录")
	var s := _by(rows)
	t.eq(s["path_is_file"].save, "Can't open file", "目录被文件占着：打不开，旧文件原样")
	t.eq(s["null_graph"].save, "Invalid parameter", "空引用：参数错，不建文件")
	t.check(s["empty_graph"].loaded and s["empty_graph"].nodes == 0 and s["empty_graph"].errors.is_empty(), "空图对象：存得下、读得回、不报错，只有公共校验报 nodes")
	t.check(s["empty_nodes"].loaded and s["empty_nodes"].rules == ["nodes"], "空 nodes：载入通过，公共校验报 nodes")
	t.eq(s["truncated"].errors.size(), 2, "截断文本：引擎解析错误 + 「不是一张地图」两条")
	t.eq(s["overwrite"].same_as, "elite", "覆盖读回是新图")
