## MOD-355：校准样本去重与跨局误归类（自造隔离文件 user://test_mod355/<情形>/，跑完删掉）
extends RefCounted

const Q := preload("res://core/run/mod_355/mod355_sample_admission.gd")
const ROOT := "user://test_mod355"


static func wipe(path: String = ROOT) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		wipe(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


## 一种行写进文件：元素是字典（按 JSON 写）或字符串（原样写，造坏行）
static func put(dir: String, kind: String, rows: Array) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join(kind + ".jsonl"), FileAccess.WRITE)
	for r in rows:
		f.store_line(r if r is String else JSON.stringify(r))
	f.close()


static func snap(run: String, steps: int, seed_: int = 7, build: String = "git:aaa", source: String = "auto") -> Dictionary:
	return {"schema": 2, "version": "1.0", "build": build, "source": source, "run_id": run, "seed": seed_, "chapter": "c1",
		"steps": steps, "searches": 0, "board_size": [8, 6], "layout": []}


static func result(run: String, seed_: int = 7, build: String = "git:aaa", source: String = "auto") -> Dictionary:
	return {"schema": 2, "version": "1.0", "build": build, "source": source, "run_id": run, "seed": seed_, "chapter": "c1", "outcome": "win", "steps": 9}


static func battle(run: String, battle_id: String, seed_: int = 7) -> Dictionary:
	var r := {"schema": 2, "version": "1.0", "build": "git:aaa", "source": "auto", "seed": seed_, "winner": 0, "battle_id": battle_id}
	if run != "":
		r["run_id"] = run
	return r


static func verdicts(res: Dictionary, kind: String) -> Array:
	return (res["files"][kind]["lines"] as Array).map(func(l): return [l["line"], l["verdict"], l["reason"], l["same_as"]])


static func _agree(t: TestCase, res: Dictionary, tag: String) -> void:
	for kind in res["files"]:
		t.check(bool(res["files"][kind]["same"]), "%s · %s：逐行结论与原审计计数一致" % [tag, kind])
	t.check(bool(res["chains_same"]), "%s：记录链与原审计一致" % tag)
	t.check(bool(res["unchanged"]), "%s：输入文件没改" % tag)


static func run_duplicates_and_conflict(t: TestCase) -> void:
	t.begin("MOD-355 · 同局重复行去掉、同键冲突留先读到的；坏行记行号；交换顺序留下的跟着换")
	wipe()
	var d := ROOT.path_join("dup")
	var a := snap("run-a", 1)
	var b := snap("run-a", 1)
	b["layout"] = [{"id": "club", "origin": [0, 0], "rot": 0}]
	put(d, "snapshots", [a, a, "{bad", b, snap("run-a", 2)])
	put(d, "runs", [result("run-a")])
	var res := Q.scan(d)
	t.eq(verdicts(res, "snapshots"), [[1, "kept", "", 0], [2, "duplicate", "", 1], [3, "bad_line", "", 0], [4, "excluded", "conflict", 1], [5, "kept", "", 0]], "逐行结论")
	_agree(t, res, "重复")
	var e := ROOT.path_join("dup_swapped")
	put(e, "snapshots", [b, a, snap("run-a", 2)])
	put(e, "runs", [result("run-a")])
	var res2 := Q.scan(e)
	var kept2: Array = (res2["files"]["snapshots"]["lines"] as Array).filter(func(l): return l["verdict"] == "kept")
	t.eq((kept2[0]["row"]["layout"] as Array).size(), 1, "换了顺序：留下的是带 club 的那行（先读先留）")
	_agree(t, res2, "换序")
	wipe()


static func run_seed_and_outcome(t: TestCase) -> void:
	t.begin("MOD-355 · 跨局同种子不并局；缺结局与结局缺字段都列成没结局")
	wipe()
	var d := ROOT.path_join("seed")
	var miss := result("run-c")
	miss.erase("outcome")
	put(d, "snapshots", [snap("run-a", 1), snap("run-a", 2), snap("run-b", 1), snap("run-c", 1, 9)])
	put(d, "runs", [result("run-a"), miss])
	var res := Q.scan(d)
	t.eq(res["seeds_shared"], {"7": ["run-a", "run-b"]}, "种子 7 有两局")
	t.eq([res["runs"]["run-a"]["snapshots"], res["runs"]["run-b"]["snapshots"]], [2, 1], "各算各的")
	t.eq(res["no_outcome"], ["run-b", "run-c"], "没结局：run-b 没写，run-c 的结局缺 outcome 被排除")
	t.eq(verdicts(res, "runs")[1], [2, "excluded", "missing_field", 0], "缺 outcome 的那行排除原因")
	t.eq(res["original_chains"]["snapshots_without_result"], 2, "原审计同样数到 2 局")
	t.check(not ("snapshots_without_result" in res["warnings"]), "原审计不为它记警告")
	t.eq(res["groups"]["git:aaa"]["complete_runs"], 1, "完整记录链的局：1")
	_agree(t, res, "种子")
	wipe()


static func run_versions_and_sources(t: TestCase) -> void:
	t.begin("MOD-355 · 同局跨构建、来源混杂：分组分母分开数；严格模式退出码")
	wipe()
	var d := ROOT.path_join("mix")
	put(d, "snapshots", [snap("run-a", 1), snap("run-a", 2, 7, "git:bbb"), snap("run-b", 1, 8, "git:aaa", "human")])
	put(d, "runs", [result("run-a", 7, "git:bbb"), result("run-b", 8, "git:aaa", "human")])
	var res := Q.scan(d)
	t.eq(res["mixed_runs"], ["run-a"], "run-a 跨了两个构建")
	t.eq(res["groups"]["git:aaa"], {"snapshots": 2, "runs": 1, "assumptions": 0, "complete_runs": 1}, "git:aaa 分母")
	t.eq(res["groups"]["git:bbb"], {"snapshots": 1, "runs": 1, "assumptions": 0, "complete_runs": 0}, "git:bbb 分母（跨构建的局不算完整）")
	t.eq(res["sources"], {"auto": {"snapshots": 2, "runs": 1, "assumptions": 0}, "human": {"snapshots": 1, "runs": 1, "assumptions": 0}}, "来源分开数")
	t.check("mixed_builds" in res["severe"] and "mixed_sources" in res["warnings"], "原审计：混构建严重、混来源警告")
	t.eq(res["exit_code"], DataAudit.EXIT_OK, "不严格：0")
	t.eq(Q.scan(d, {"strict": true})["exit_code"], DataAudit.EXIT_REJECT, "严格：2")
	t.eq(Q.scan(d, {"strict": true, "allow_mixed": true})["exit_code"], DataAudit.EXIT_OK, "放行混合：0")
	var only := Q.scan(d, {"source": "human"})
	t.eq(only["files"]["snapshots"]["counts"]["filtered"], 2, "只看真人：筛掉 2 行")
	_agree(t, only, "筛来源")
	_agree(t, res, "混合")
	wipe()


static func run_battles(t: TestCase) -> void:
	t.begin("MOD-355 · 战斗行归局：写了 run_id、只写 battle_id、都没写；归到没快照没结局的局")
	wipe()
	var d := ROOT.path_join("battle")
	put(d, "snapshots", [snap("run-a", 1)])
	put(d, "runs", [result("run-a")])
	put(d, "assumptions", [battle("run-a", "run-a:1"), battle("", "run-a:2"), battle("", "loose"), battle("run-z", "run-z:1"), battle("run-a", "run-a:1")])
	var res := Q.scan(d)
	t.eq(res["runs"]["run-a"]["assumptions"], 2, "run-a 两场（一场靠 battle_id 前缀）")
	t.eq(res["runs"]["run-a"]["by_battle"], 1, "靠前缀归的 1 场")
	t.eq(res["orphans"], [{"kind": "assumptions", "line": 3}], "第 3 行归不回局")
	t.eq(res["battles_unattached"], ["run-z"], "run-z 只有战斗行")
	t.eq(verdicts(res, "assumptions")[4], [5, "duplicate", "", 1], "第 5 行同第 1 行")
	t.eq(res["original_chains"]["runs_with_snapshots"], 1, "原记录链不看战斗行")
	_agree(t, res, "战斗")
	wipe()


static func run_items_and_legacy(t: TestCase) -> void:
	t.begin("MOD-355 · 给了物品库：认不得的件、摆不回去照原排除；老格式行没局标识不进记录链；变更版本（未知 schema）")
	wipe()
	var db := ItemDatabase.new()
	db.load_dir()
	var d := ROOT.path_join("items")
	var unk := snap("run-a", 2)
	unk["layout"] = [{"id": "no_such_item", "origin": [0, 0], "rot": 0}]
	var old := snap("", 3)
	old.erase("schema")
	old.erase("run_id")
	var future := snap("run-a", 4)
	future["schema"] = 99
	put(d, "snapshots", [snap("run-a", 1), unk, old, future])
	put(d, "runs", [result("run-a")])
	var uid := ItemInstance._next_uid
	var res := Q.scan(d, {}, db)
	t.eq(ItemInstance._next_uid, uid, "编号流不变")
	t.eq((verdicts(res, "snapshots") as Array).map(func(v): return v[2]), ["", "unknown_item", "", "unknown_schema"], "排除原因")
	t.eq(res["orphans"], [{"kind": "snapshots", "line": 3}], "老格式行没有局标识：归不回局")
	_agree(t, res, "物品")
	t.eq(Q.scan(ROOT.path_join("none"))["files"], {}, "空目录：没有文件")
	wipe()
