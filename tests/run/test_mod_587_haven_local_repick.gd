## MOD-587：覆盖失败的尝试在独立副本上局部重选。原贪心重放要与原图逐次一致；mrv / 撤回一次 / 完整搜索各自接原后续与原校验；
## 小图上完整搜索与子集暴力互相核对；同一输入两次结果相同；正式配置不变
extends RefCounted


static func run_config(t: TestCase) -> void:
	t.begin("MOD-587 开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.eq(Mod587Config.from({}).why(), "", "缺省开")
	t.eq(Mod587Config.from({"map.haven_local_repick_detail": false}).why(), "off", "关")
	t.eq(Mod587Config.from({"map.haven_local_repick_detail": 1}).why(), "invalid", "非布尔")
	var c := Mod587Config.from({"map.haven_local_repick_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod587Run.restore(JSON.parse_string(JSON.stringify(Mod587Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod587Run.restore({}).why(), "", "旧档无记录 = 缺省开")
	t.check(Mod587Run.HOST_POINTS.size() >= 6, "宿主接点列出")


static func run_small(t: TestCase) -> void:
	t.begin("MOD-587 小图：完整搜索与子集暴力结论一致；原贪心会漏掉有解的图")
	var b := Mod587Small.batch(Mod587Repick.config("small"), 1, 80)
	var s: Dictionary = b["sum"]
	t.eq(int(s["n"]), 80, "80 张")
	t.eq(int(s["disagree"]), 0, "搜索与暴力无分歧")
	t.eq(int(s["skipped"]), 0, "暴力都做了")
	t.eq(int(s["budget"]), 0, "搜索未耗尽预算")
	t.check(int(s["none"]) > 0, "有真无解的图")
	t.check(int(s["orig_miss"]) > 0, "原贪心漏掉有解的图")
	t.check(int(s["mrv_miss"]) <= int(s["orig_miss"]), "最少候选优先漏得不多于原贪心")
	t.eq(int(s["solvable"]) + int(s["none"]), 80, "有解 + 无解 = 全部")


static func run_large(t: TestCase) -> void:
	t.begin("MOD-587 large 5301：原重放对齐；mrv、撤回一次都仍失败；完整搜索救回一次，其余真无解")
	var cfg := Mod587Repick.config("large")
	var r := Mod587Repick.run_root(cfg, 5301)
	t.check(bool(r["same"]), "带记录的生成器与原版整次一致")
	var rows: Array = r["rows"]
	t.eq(rows.size(), 3, "覆盖被拒 3 次")
	var found := 0
	for s: Dictionary in rows:
		t.check(bool(s["aligned"]), "原重放与原图一致 #%d" % int(s["i"]))
		t.eq(String(s["mrv"]["outcome"]), Mod587Repick.STILL, "mrv 仍失败 #%d" % int(s["i"]))
		t.eq(String(s["undo_best"]), Mod587Repick.STILL, "撤回一次仍失败 #%d" % int(s["i"]))
		t.eq(int(s["mrv"]["quota_state"]), int(s["orig"]["quota_state"]), "覆盖补位前随机状态相同 #%d" % int(s["i"]))
		t.eq(int(s["dfs"]["quota_state"]), int(s["orig"]["quota_state"]), "搜索补位前随机状态相同 #%d" % int(s["i"]))
		t.eq(int(s["mrv"]["cov_state"]), int(s["orig"]["cov_state"]), "覆盖补位不取随机数 #%d" % int(s["i"]))
		var d := String(s["dfs"]["dfs"])
		t.check(d == "found" or d == "none", "搜索有结论 #%d" % int(s["i"]))
		if d == "found":
			found += 1
			t.eq(String(s["dfs"]["outcome"]), Mod587Repick.RESCUED, "找到即过整套校验")
			t.check(str(s["dfs"]["types"]) != str(s["orig"]["types"]), "救回的图类型与原不同")
		else:
			t.eq(String(s["dfs"]["outcome"]), Mod587Repick.STILL, "none 时仍失败")
	t.eq(found, 1, "完整搜索救回 1 次")
	t.check(int(r["dfs_at"]) >= 0 and int(r["dfs_at"]) < int(r["orig_at"]), "改用完整搜索会更早成图")
	t.eq(int(r["local_at"]), int(r["orig_at"]), "局部重选不改这根的成图次数")


static func run_medium(t: TestCase) -> void:
	t.begin("MOD-587 medium 5301：无覆盖被拒，原图不变")
	var r := Mod587Repick.run_root(Mod587Repick.config("medium"), 5301)
	t.check(bool(r["same"]), "整次一致")
	t.eq((r["rows"] as Array).size(), 0, "无覆盖被拒")
	t.eq(int(r["local_at"]), int(r["orig_at"]), "成图次数不变")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-587 同一尝试重跑两次结果相同；正式配置不变")
	var cfg := Mod587Repick.config("large")
	var formal: RingMapConfig = (load(Mod587Repick.CHAPTER) as Resource).get("map_source").generator_config
	var before := _snap(cfg)
	var formal_before := _snap(formal)
	var g := Mod587Gen.new()
	g.generate(cfg, 5301)
	var att: Dictionary = {}
	for a: Dictionary in g.tries:
		if Mod587Repick.rules_of(a["fails"]).has("coverage") and bool(a["reached_typing"]):
			att = a
			break
	t.check(not att.is_empty(), "取到一次覆盖被拒")
	for m in ["orig", "mrv", "dfs"]:
		var x := Mod587Repick.variant(cfg, att, m)
		var y := Mod587Repick.variant(cfg, att, m)
		t.eq(str(x["picks"]), str(y["picks"]), "%s 选点相同" % m)
		t.eq(String(x["outcome"]), String(y["outcome"]), "%s 结果相同" % m)
		t.eq(int(x["end_state"]), int(y["end_state"]), "%s 结束随机状态相同" % m)
	t.eq(_snap(cfg), before, "配置副本跑完不变")
	t.eq(_snap(formal), formal_before, "正式配置跑完不变")
	t.check(formal != cfg, "用的是副本")


static func _snap(r: Resource) -> String:
	var parts: Array[String] = []
	for p: Dictionary in r.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE:
			parts.append("%s=%s" % [p["name"], var_to_str(r.get(p["name"]))])
	return "\n".join(parts)
