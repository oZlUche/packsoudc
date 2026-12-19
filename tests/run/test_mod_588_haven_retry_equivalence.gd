## MOD-588：覆盖补位后提前结束当次尝试，与原 generate 整次对照（只在副本上）。
## 副本完整流程要与原 generate 逐根一致；早停的成图、尝试次数相同，差只在 failure_tally 与末次诊断；正式配置不变
extends RefCounted


static func run_config(t: TestCase) -> void:
	t.begin("MOD-588 开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.eq(Mod588Config.from({}).why(), "", "缺省开")
	t.eq(Mod588Config.from({"map.haven_retry_equivalence_detail": false}).why(), "off", "关")
	t.eq(Mod588Config.from({"map.haven_retry_equivalence_detail": "no"}).why(), "invalid", "非布尔")
	var c := Mod588Config.from({"map.haven_retry_equivalence_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod588Run.restore(JSON.parse_string(JSON.stringify(Mod588Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod588Run.restore({}).why(), "", "旧档无记录 = 缺省开")
	t.check(Mod588Run.HOST_POINTS.size() >= 5, "宿主接点列出")


static func run_large_mixed(t: TestCase) -> void:
	t.begin("MOD-588 large 5377：混合拒因；早停成图与次数同，少记 isolated / reachable / zone_missing 各 1")
	var r := Mod588Equiv.run_root(Mod588Equiv.config("large"), 5377)
	t.check(bool(r["orig_aligned"]), "副本完整流程与原 generate 整次一致")
	t.eq(String(r["class"]), Mod588Equiv.MIXED, "混合拒因")
	t.eq(int(r["rep"]["attempts"]), 18, "第 18 次成图")
	t.check(bool(r["same_graph"]), "早停成图相同")
	t.check(bool(r["same_attempts"]), "早停尝试次数相同")
	t.eq(r["tally_diff"], {"isolated": [1, 0], "reachable": [1, 0], "zone_missing": [1, 0]}, "failure_tally 只差这三条")
	t.eq(int(r["first_diff"]), 1, "首个不同在第 2 次")
	t.eq(r["rows"][1]["ear_rules"], ["coverage"], "那次早停只记覆盖")
	t.check((r["rows"][1]["rep_rules"] as Array).has("zone_missing"), "那次完整流程另有 zone_missing")
	var keep := 0
	for row: Dictionary in r["rows"]:
		t.check(String(row["cls"]) in [Mod588Equiv.KEEP, Mod588Equiv.FINE], "补位已缺的都终判仍缺 #%d" % int(row["i"]))
		t.check(bool(row["seed_same"]) and bool(row["fill_types_same"]), "派生种子与补位时类型相同 #%d" % int(row["i"]))
		t.eq(int(row["added"]), 0, "后续步骤没加 rest / shop #%d" % int(row["i"]))
		if String(row["cls"]) == Mod588Equiv.KEEP:
			keep += 1
			t.check(bool(row["stopped"]), "补位已缺即早停 #%d" % int(row["i"]))
			t.check(bool(row["cov_text_same"]), "覆盖诊断文字与终判相同 #%d" % int(row["i"]))
	t.eq(keep, 17, "17 次补位已缺")
	t.eq(r["dia_tally_diff"], {"adjacent": [0, 12]}, "early_diag 多记 12 次 adjacent（相邻那步没跑）")


static func run_large_cov_only(t: TestCase) -> void:
	t.begin("MOD-588 large 5301：只有覆盖拒绝；早停整次无差")
	var r := Mod588Equiv.run_root(Mod588Equiv.config("large"), 5301)
	t.check(bool(r["orig_aligned"]), "整次一致")
	t.eq(String(r["class"]), Mod588Equiv.COV_ONLY, "只有覆盖拒绝")
	t.check(bool(r["same_graph"]) and bool(r["same_attempts"]), "成图、次数相同")
	t.eq(r["tally_diff"], {}, "failure_tally 相同")
	t.eq(int(r["first_diff"]), -1, "逐次拒因无差")


static func run_medium(t: TestCase) -> void:
	t.begin("MOD-588 medium：首轮成功 5301；只有覆盖拒绝 5306（早停那次后面各步会取随机数，结束状态不同，下次重设种子无影响）")
	var cfg := Mod588Equiv.config("medium")
	var a := Mod588Equiv.run_root(cfg, 5301)
	t.eq(String(a["class"]), Mod588Equiv.FIRST_OK, "首轮成功")
	t.check(bool(a["orig_aligned"]) and bool(a["same_graph"]), "整次一致、早停同图")
	var b := Mod588Equiv.run_root(cfg, 5306)
	t.eq(String(b["class"]), Mod588Equiv.COV_ONLY, "只有覆盖拒绝")
	t.check(bool(b["same_graph"]) and bool(b["same_attempts"]), "早停同图同次数")
	t.check(bool(b["rows"][0]["stopped"]), "第 1 次早停")
	t.check(not bool(b["rows"][0]["state_same"]), "早停那次结束随机状态不同")
	t.check(bool(b["rows"][1]["seed_same"]), "下一次派生种子相同")


static func run_exhaust(t: TestCase) -> void:
	t.begin("MOD-588 耗尽：large 5333 上限 1；末次诊断早停只剩覆盖，early_diag 保住 reachable")
	var r := Mod588Equiv.run_root(Mod588Equiv.config("large"), 5333, 1, false)
	t.eq(String(r["class"]), Mod588Equiv.EXHAUSTED, "耗尽")
	t.check(not bool(r["rep"]["ok"]) and not bool(r["ear"]["ok"]), "两边都没成图")
	t.eq(r["rep"]["last_rules"], ["coverage", "reachable"], "完整流程末次拒因")
	t.eq(r["ear"]["last_rules"], ["coverage"], "早停末次拒因")
	t.check(not bool(r["same_last"]), "早停末次诊断文字不同")
	t.check(bool(r["dia_same_last"]), "early_diag 末次诊断文字相同")
	t.eq(r["tally_diff"], {"reachable": [1, 0]}, "failure_tally 少 reachable 1")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-588 同根两次结果相同；正式配置不变")
	var formal: RingMapConfig = (load(Mod588Equiv.CHAPTER) as Resource).get("map_source").generator_config
	var before := _snap(formal)
	var cfg := Mod588Equiv.config("small")
	for m in ["replay", "early", "early_diag"]:
		var x := Mod588Equiv.copy_run(cfg, 5301, m)
		var y := Mod588Equiv.copy_run(cfg, 5301, m)
		t.eq(String(x["graph"]), String(y["graph"]), "%s 成图相同" % m)
		t.eq(str(x["tally"]), str(y["tally"]), "%s failure_tally 相同" % m)
		t.eq(String(x["last_text"]), String(y["last_text"]), "%s 末次诊断相同" % m)
	t.eq(_snap(formal), before, "正式配置跑完不变")
	t.check(formal != cfg, "用的是副本")


static func _snap(r: Resource) -> String:
	var parts: Array[String] = []
	for p: Dictionary in r.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE:
			parts.append("%s=%s" % [p["name"], var_to_str(r.get(p["name"]))])
	return "\n".join(parts)
