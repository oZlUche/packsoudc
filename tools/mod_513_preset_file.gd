## MOD-513 预设地图文件边界对照表（每个样例一个子进程、一个系统临时隔离目录，用完删；不碰 res://data/maps）：
##     godot --headless --path . --script res://tools/mod_513_preset_file.gd -- --table
## 退出 0 = 每个样例的写入、解析、建图、公共校验与期望一致，隔离目录都删了，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const M := preload("res://core/run/mod_513/mod513_preset_file.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20265130)
	var want := randi()
	seed(20265130)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


const NAMES := {"mkdirs": "新建多层目录", "path_is_file": "目录位置被文件占用", "path_is_dir": "目标路径是目录", "null_graph": "空引用",
	"empty_graph": "空图对象", "missing": "缺文件", "truncated": "截断文本", "array_root": "数组根", "no_nodes": "缺 nodes",
	"empty_nodes": "空 nodes", "overwrite": "正常图覆盖读回"}


static func table() -> String:
	var lines: PackedStringArray = ["# MOD-513 预设地图文件的保存失败与载入判定", ""]
	lines.append("每个样例在独立子进程里跑，隔离目录在系统临时目录下（表里路径换成 `<隔离>`）。")
	lines.append("")
	lines.append("| 样例 | 写入 | 文件在 | 旧文件原样 | 建图 | 节点 | 公共校验 | 读回是 | 引擎错误 | 一致 |")
	lines.append("|---|---|---|---|---|---:|---|---|---|---|")
	for r in M.all_rows():
		var ok: bool = r.bad.is_empty() and int(r.code) == 0
		all_ok = all_ok and ok
		var errs: PackedStringArray = []
		for e in r.errors:
			errs.append(_strip(String(e)))
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [NAMES[r.case], r.save if r.save != "" else "（不写）",
			"是" if r.exists else "否", "—" if r.old_kept == null else ("是" if r.old_kept else "否"), "是" if r.loaded else "否",
			str(int(r.nodes)) if int(r.nodes) >= 0 else "—", ", ".join(PackedStringArray(r.rules)) if not r.rules.is_empty() else ("通过" if r.loaded else "—"),
			r.same_as if r.same_as != "" else "—", "；".join(errs) if not errs.is_empty() else "—", "是" if ok else "否：" + str(r.bad)])
	return "\n".join(lines)


static func _strip(s: String) -> String:
	var at := s.find(OS.get_temp_dir().path_join("mod513_"))
	if at < 0:
		return s
	var tail := s.substr(at)
	var cut := tail.find("/", OS.get_temp_dir().length() + 1)
	return s.substr(0, at) + "<隔离>" + (tail.substr(cut) if cut >= 0 else "")
