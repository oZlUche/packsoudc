## MOD-364 对照表：在 user://mod364 临时目录写合成战斗，列每场主干、回调、三份重建差异、滚动删旧（原按文件名 / 按写入先后）。
## godot --headless --path . --script res://tools/mod_364_trace_family.gd -- [--out <文件>]
extends SceneTree

const A := preload("res://core/battle/battle_archive.gd")
const F := preload("res://core/run/mod_364/mod364_family.gd")
const BT := preload("res://tests/battle/test_battle_trace.gd")


static func _fight(rng_seed: int) -> Dictionary:
	var pair := BT._pair(BT._items())
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var trace := BattleTrace.new()
	var r := BattleSim.run(pair[0], pair[1], rng, 60.0, null, trace)
	return {"trace": trace, "result": r, "info": {"run_seed": 5, "chapter": "free_mode", "node": 3, "enemy": "raider", "rng_seed": rng_seed,
		"time_limit": 60, "names": [{1: "我%d" % rng_seed}, {1: "敌%d" % rng_seed}], "boards": [{"w": rng_seed}, {}]}}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		out = args[i + 1]
	var lines: Array[String] = ["# MOD-364 战斗归档三份文件对照", "", "同种子 5、同节点 3、同对手，连写三场（rng 11 / 12 / 13），保留上限 2；目录 user://mod364/…（不碰默认目录）。", "",
		"| 场 | 主干 | 回调序 | 回调时目录场数 | 留着 | 三份重建差异 |", "|---|---|---|---|---|---|"]
	var dir := F.fresh_dir("tool")
	var l := F.look([_fight(11), _fight(12), _fight(13)], dir, 2)
	for k in 3:
		var row: Dictionary = l["rows"][k]
		var cb: Dictionary = (l["calls"] as Array).filter(func(c: Dictionary) -> bool: return int(c["index"]) == k).front()
		lines.append("| %d | %s | %d | %d | %s | %s |" % [k + 1, String(row["base"]).get_file(), (l["calls"] as Array).find(cb) + 1, int(cb["stems"]),
			"是" if bool(row["kept"]) else "否（三份都删）", "无" if (row["diffs"] as Array).is_empty() else str(row["diffs"])])
	lines.append("")
	lines.append("留下（原，按文件名）：%s；按写入先后该留：%s" % [str(l["family"]["complete"]), str(l["expect_kept"])])
	F.clear(dir)
	# 同秒十场：-10 排在 -2 前
	dir = F.fresh_dir("suffix")
	var stem := "20260101-000000_5_n3_free_mode_raider"
	var order: Array = [stem]
	for k in range(2, 11):
		order.append("%s-%d" % [stem, k])
	for s in order:
		for ext in A.EXTS:
			var fa := FileAccess.open(dir.path_join(String(s) + String(ext)), FileAccess.WRITE)
			fa.store_string("{}")
			fa.close()
	A.prune(dir, 1)
	lines.append_array(["", "## 同秒十场（主干 …、-2 … -10），保留 1", "", "原按文件名留下：%s；按写入先后该留：%s" % [str(A.stems(dir)), str(F.keep_by_order(order, 1))]])
	F.clear(dir)
	DirAccess.remove_absolute(F.ROOT)
	var text := "\n".join(PackedStringArray(lines)) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
			f.close()
	quit(0)
