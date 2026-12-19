## MOD-562：大型环图重试耗时；三种跑法（原版 / 计时版 / 重放）对齐最终图、尝试次数与失败规则，统计函数
extends RefCounted

const X := preload("res://core/run/mod_562/mod562_latency.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod562Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod562Config.from({"map.ring_latency_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod562Config.from({"map.ring_latency_detail": 2})).get("why", "")), "invalid", "非布尔")
	var c := Mod562Config.from({"map.ring_latency_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod562Run.restore(JSON.parse_string(JSON.stringify(Mod562Run.save(c)))).why(), "off", "存读回")


static func run_stats(t: TestCase) -> void:
	t.begin("统计：中位数、P95、最大、偏高")
	t.eq(X.median([3, 1, 2]), 2.0, "奇数个")
	t.eq(X.median([4, 1, 2, 3]), 2.5, "偶数个")
	var xs: Array = range(1, 21)
	t.eq(X.pct(xs, 0.95), 19.0, "20 个取第 19 个")
	var rows := [{"seed": 1, "o_us": 1000}, {"seed": 2, "o_us": 1200}, {"seed": 3, "o_us": 9000}]
	var s := X.stats(rows, "o_us")
	t.eq([s["n"], s["max"], s["max_seed"]], [3, 9.0, 3], "最大值与根")
	t.eq(X.outliers(rows).map(func(r: Dictionary) -> int: return int(r["seed"])), [3], "超过中位数 3 倍")
	t.eq(X.group_of([{"fails": []}]), "首轮通过", "一次就过")
	t.eq(X.group_of([{"fails": [{"rule": &"coverage", "message": "x"}]}, {"fails": []}]), "覆盖重试", "有覆盖拒绝")
	t.eq(X.group_of([{"fails": [{"rule": &"zone_missing", "message": "x"}]}, {"fails": []}]), "其他拒因", "其他")


static func run_align(t: TestCase) -> void:
	t.begin("对齐：两根 × 两档，原版、计时版、重放的最终图、次数与失败规则相同")
	var rows := X.measure(5301, 2)
	for sc: String in X.SCALES:
		for r: Dictionary in rows[sc]:
			t.eq(r["bad"], [], "%s %d 对齐" % [sc, int(r["seed"])])
			t.check(int(r["o_us"]) > 0 and int(r["build_us"]) > int(r["validate_us"]), "%s %d build 比 validate 久" % [sc, int(r["seed"])])
	t.eq([int(rows["large"][0]["attempts"]), String(rows["large"][0]["group"])], [4, "覆盖重试"], "large 5301 四次，覆盖重试")
	t.eq(String(rows["medium"][1]["group"]), "首轮通过", "medium 5302 首轮通过")
