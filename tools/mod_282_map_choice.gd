## MOD-282 开局地图来源对照表（真章节资产；隔离 user:// 临时预设，用完删掉）：
##     godot --headless --path . --script res://tools/mod_282_map_choice.gd -- --table
## 退出 0 = 表写完了，每张图和原入口同种子同规模出的一样、章节资产没动，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_282/mod282_map_choice.gd")
const T := preload("res://tests/map/test_mod_282_map_choice.gd")
const SEED := 20262820

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对原入口 %s" % ["不变" if same_rand else "有变",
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


static func _same(src: MapSource, p: Dictionary, run_seed: int, sid: StringName) -> bool:
	var other := src.duplicate(false) as MapSource
	var g := other.resolve(run_seed, sid)
	return (g == null and not bool(p["ok"])) or (g != null and JSON.stringify(g.to_dict()).md5_text() == p["content"])


static func _row(name: String, src: MapSource, run_seed: int, sid: StringName) -> String:
	var p := Q.plan(src, run_seed, sid)
	var same := _same(src, p, run_seed, sid)
	all_ok = all_ok and same
	return "| %s | %d | %s | %s | %s | %d | %d | %s | %s | %s | %s | %s |" % [name, run_seed, String(sid) if sid != &"" else "—",
		String(p["scale_used"]) if String(p["scale_used"]) != "" else "—", "是" if bool(p["scale_known"]) else "否",
		int(p["nodes"]), int(p["rings"]), p["seeds"], String(p["topology"]).left(8), String(p["content"]).left(8),
		p["code"], "是" if same else "否"]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 来源 | 种子 | 请求规模 | 实际规模 | 认得 | 点数 | 环 / 层 | 内容种子 | 地形指纹 | 内容指纹 | 结论 | = 原入口 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var free := T.chapter("free_mode").map_source
	var hour := T.chapter("clockwork_hourglass").map_source
	var pro := T.chapter("prologue").map_source
	var sigs := [T.asset_sig(free), T.asset_sig(hour), T.asset_sig(pro)]
	for sid in [&"small", &"large", &"small", &"", &"no_such_scale"]:
		rows.append(_row("自由模式（环形）", free, 7, sid))
	for sid in [&"small", &"large", &""]:
		rows.append(_row("发条沙漏", hour, 7, sid))
	var re := pro.duplicate(false) as MapSource
	re.reroll_content_seeds = true
	var fixed := pro.duplicate(false) as MapSource
	fixed.reroll_content_seeds = false
	for s in [1, 2]:
		rows.append(_row("序章预设 · 重掷", re, s, &""))
	for s in [1, 2]:
		rows.append(_row("序章预设 · 固定", fixed, s, &""))
	var nogen := free.duplicate(false) as MapSource
	nogen.generator_id = &"no_such_generator"
	rows.append(_row("无效生成器", nogen, 5, &""))
	var miss := pro.duplicate(false) as MapSource
	miss.preset_path = T.MISSING
	rows.append(_row("预设缺文件", miss, 1, &""))
	var file := MapPreset.load_graph(pro.preset_path)
	var broken := MapGraph.from_dict(file.to_dict())
	for e in broken.edges_of(broken.entry_ids[0]):
		broken.remove_edge(e)
	MapPreset.save(broken, T.TMP)
	var bad := pro.duplicate(false) as MapSource
	bad.preset_path = T.TMP
	rows.append(_row("预设不连通（临时文件）", bad, 1, &""))
	MapPreset.save(file, T.TMP)
	rows.append(_row("同一路径修好后", bad, 1, &""))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(T.TMP))
	var after := [T.asset_sig(free), T.asset_sig(hour), T.asset_sig(pro)]
	all_ok = all_ok and after == sigs
	rows.append_array(["", "章节资产（配置、last_error）前后：%s。指纹只列前 8 位。" % ("一样" if after == sigs else "变了")])
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
