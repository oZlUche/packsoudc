## MOD-372 证据表：隔离目录 user://mod372/tool，上限二连写三场（先固定第一场），再测重名覆盖、排前即清、固定无关文件、写到固定目录、写入失败（后两种会让引擎报错，只在这里跑）。
## godot --headless --path . --script res://tools/mod_372_diag_pin.gd
extends SceneTree

const D := preload("res://core/battle/battle_diagnostics.gd")
const P := preload("res://core/battle/battle_diag_pack.gd")
const T := preload("res://tests/run/test_mod_372_pin.gd")
const X := preload("res://core/run/mod_372/mod372_pin.gd")


func _init() -> void:
	var dirs := X.fresh("tool")
	var out: Array[String] = ["# MOD-372 诊断包与观看记录逐步", "", "| 步 | 动作 | 结果 | 计数变化 | battles | viewing | pinned |", "| --- | --- | --- | --- | --- | --- | --- |"]
	var n := [0]
	var log_step := func(what: String, res: String, delta: Variant) -> void:
		n[0] += 1
		var s := X.snapshot(dirs)
		out.append("| %d | %s | %s | %s | %s | %s | %s |" % [n[0], what, res, JSON.stringify(delta) if delta != null else "", ", ".join((s["battles"] as Dictionary).keys()),
			", ".join((s["viewing"] as Dictionary).keys()), ", ".join((s["pinned"] as Dictionary).keys())])
	var w1 := X.write_one(dirs, T._pack(1), T._view(1), "20261219-000001_mod372_1", 2)
	log_step.call("写 1（上限 2）", String(w1["pack_path"]).get_file(), w1["delta"])
	var p := X.pin_one(String(w1["pack_path"]), dirs["pinned"])
	log_step.call("固定 1", "同字节 %s、读回 %s、重跑一致 %s" % [str(p["same_bytes"]), str(p["readable"]), str(p["rerun_same"])], p["delta"])
	for k in [2, 3]:
		var w := X.write_one(dirs, T._pack(k), T._view(k), "20261219-00000%d_mod372_%d" % [k, k], 2)
		log_step.call("写 %d" % k, "写完还在 %s" % str(w["pack_kept"]), w["delta"])
	var w0 := X.write_one(dirs, T._pack(4), T._view(4), "20261219-000002_mod372_2", 2)
	log_step.call("同主干再写（覆盖 2）", String(w0["pack_path"]).get_file(), w0["delta"])
	var we := X.write_one(dirs, T._pack(5), T._view(5), "0_early", 2)
	log_step.call("写排在前面的主干", "回路径 %s、写完还在 %s" % [String(we["pack_path"]).get_file(), str(we["pack_kept"])], we["delta"])
	X.put(dirs["battles"].path_join("notes.txt"), "x")
	var pj := X.pin_one(dirs["battles"].path_join("notes.txt"), dirs["pinned"])
	log_step.call("固定无关文件 notes.txt", "回 %s、读得回 %s" % [String(pj["dst"]).get_file(), str(pj["readable"])], pj["delta"])
	var pm := X.pin_one(dirs["battles"].path_join("nope" + P.EXT), dirs["pinned"])
	log_step.call("固定缺失源", "回 \"%s\"" % String(pm["dst"]), pm["delta"])
	var ws := X.write_one({"battles": dirs["pinned"], "viewing": dirs["viewing"]}, T._pack(6), {}, "zz_6", 1)
	log_step.call("写入目录指到固定目录（上限 1）", String(ws["pack_path"]).get_file(), ws["delta"])
	var c0 := D.failures
	X.put(dirs["root"].path_join("blocked"), "file")
	var wf := D.write(T._pack(10), "x", dirs["root"].path_join("blocked/sub"), 2)
	log_step.call("写入目录被同名文件挡住", "回 \"%s\"" % wf, {"failures": D.failures - c0})
	X.clear(dirs["root"])
	print("\n".join(out))
	quit(0)
