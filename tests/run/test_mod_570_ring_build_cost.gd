## MOD-570：大型环图重建各阶段耗时；分阶段版与原版、重放对齐（最终图、次数、失败规则、逐次随机状态），阶段合计与余项
extends RefCounted

const X := preload("res://core/run/mod_570/mod570_cost.gd")
const G := preload("res://core/run/mod_570/mod570_gen.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod570Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod570Config.from({"map.ring_build_cost_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod570Config.from({"map.ring_build_cost_detail": "x"})).get("why", "")), "invalid", "非布尔")
	var c := Mod570Config.from({"map.ring_build_cost_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod570Run.restore(JSON.parse_string(JSON.stringify(Mod570Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod570Run.restore({}).why(), "", "旧档无键 = 缺省开")


static func run_stats(t: TestCase) -> void:
	t.begin("统计：中位数、P95、分组、阶段汇总")
	t.eq(X.median([3, 1, 2]), 2.0, "奇数个")
	t.eq(X.pct(range(1, 21), 0.95), 19.0, "20 个取第 19 个")
	t.eq(X.group_of([{"fails": []}]), "首轮通过", "一次就过")
	t.eq(X.group_of([{"fails": [{"rule": &"coverage", "message": "x"}]}, {"fails": []}]), "覆盖重试", "有覆盖拒绝")
	var rows := [{"tries": [
		{"build_us": 100, "validate_us": 10, "phases": {"铺点": 40, "余项": 60}},
		{"build_us": 50, "validate_us": 5, "phases": {"铺点": 20, "余项": 30}}]}]
	var s := X.phase_sum(rows)
	t.eq([s["build"], s["build_failed"], s["validate"]], [150, 100, 15], "build / 失败尝试 / validate")
	t.eq([s["failed"]["铺点"], s["last"]["铺点"], s["all"]["铺点"]], [40, 20, 60], "失败尝试与最后一次分开")
	t.eq(X.phase_median(rows, "铺点"), 0.03, "每次尝试中位数（毫秒）")


static func run_align(t: TestCase) -> void:
	t.begin("对齐：两根 × 两档，原版、分阶段版、重放一致；阶段合计等于 build；没有嵌套")
	var rows := X.measure(5301, 2)
	for sc: String in X.SCALES:
		for r: Dictionary in rows[sc]:
			var tag := "%s %d" % [sc, int(r["seed"])]
			t.eq(r["bad"], [], tag + " 对齐")
			t.eq(int(r["nested"]), 0, tag + " 无嵌套")
			t.eq((r["tries"] as Array).size(), int(r["attempts"]), tag + " 每次尝试一行")
			var ok := true
			for one: Dictionary in r["tries"]:
				var sum := 0
				for ph in one["phases"]:
					ok = ok and G.PHASES.has(String(ph)) and int(one["phases"][ph]) >= 0
					if String(ph) != "余项":
						sum += int(one["phases"][ph])
				ok = ok and sum <= int(one["build_us"]) and sum + int(one["phases"].get("余项", 0)) == int(one["build_us"])
				ok = ok and int(one["validate_us"]) > 0 and bool(one["built"])
			t.check(ok, tag + " 阶段名合法、非负、合计 = build")
	t.eq([int(rows["large"][0]["attempts"]), String(rows["large"][0]["group"])], [4, "覆盖重试"], "large 5301 四次，覆盖重试")
	t.eq(String(rows["medium"][1]["group"]), "首轮通过", "medium 5302 首轮通过")
	var last: Dictionary = (rows["large"][0]["tries"] as Array)[-1]
	t.eq(String(last["reached"]), "_add_portals", "过的那次走到传送")
	t.check(int(last["phases"].get("类型分配", 0)) > 0 and int(last["phases"].get("候选连边", 0)) > 0, "类型分配与候选连边都有耗时")


static func run_replay_state(t: TestCase) -> void:
	t.begin("重放：同根两次逐次随机状态相同；种子按 derive 规则")
	var cfg := X.config("medium")
	var a := X.run_replay(cfg, 5377)
	var b := X.run_replay(cfg, 5377)
	t.eq(str(a["per"]), str(b["per"]), "两次重放相同")
	var m := X.run_timed(cfg, 5377)
	t.eq(int((m["tries"] as Array)[0]["seed"]), X.my_seed(5377, 0), "第 0 次种子")
	t.eq(X.align(X.run_original(cfg, 5377), m, a), [], "medium 5377 对齐")
