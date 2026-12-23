# MOD-645：格阵附加点之间的连边顺序和实际通行 —— 真实格阵生成器（原入口）与两遍铺点再连边的隔离副本，按坐标对齐
extends RefCounted

const SEED := 6451


static func _base() -> Array:
	var cfg := Mod645Cases.real_config()
	return [HourglassMapGenerator.new().shape(cfg), cfg]


static func _case(base: LatticeShape, cfg: HourglassMapConfig, id: String) -> Dictionary:
	for c in Mod645Cases.all(base, cfg):
		if c["id"] == id:
			return c
	return {}


static func _edges(d: Dictionary) -> int:
	return (d["only_a"] as Array).size() + (d["only_b"] as Array).size()


## 现配置：核心、钟房只连线段格，不用附加点互连；两入口、两种顺序边集相同且通过校验
static func run_real_config(t: TestCase) -> void:
	t.begin("MOD-645 · 现配置的附加点不互连，两入口一致")
	var pair := _base()
	var base: LatticeShape = pair[0]
	var cfg: HourglassMapConfig = pair[1]
	t.eq(base.extras.size(), 2, "大档两点：核心与钟房")
	var keys := {}
	for x in base.extras:
		keys["%d:%d" % [int(x["row"]), int(x["col"])]] = true
	var cross := 0
	for x in base.extras:
		for lc in x.get("links", []):
			cross += 1 if keys.has("%d:%d" % [int(x["row"]), int(lc)]) else 0
	t.eq(cross, 0, "没有一条声明指向另一个附加点")
	for sid in [&"small", &"medium", &"large"]:
		var c2 := cfg.duplicate(true) as HourglassMapConfig
		c2.apply_scale(sid)
		var s2 := HourglassMapGenerator.new().shape(c2)
		var lanes := c2.lane_cols()
		var ok := true
		for x in s2.extras:
			for lc in x.get("links", []):
				ok = ok and lanes.has(int(lc))
		t.check(ok, "%s 档：声明都落在线段格" % sid)
	var res := Mod645Survey.one(base, _case(base, cfg, "real"), SEED)
	for entry in [Mod645Probe.ORIGINAL, Mod645Probe.TWO_PASS]:
		t.eq(_edges(res["diffs"][entry]), 0, "%s：交换核心与钟房后边集不变" % entry)
		for order in ["declared", "swapped"]:
			t.check(bool(res["runs"][entry][order]["check"]["ok"]), "%s %s：校验通过" % [entry, order])
	t.eq(_edges(res["cross"]["declared"]) + _edges(res["cross"]["swapped"]), 0, "两入口边集相同")
	t.eq((res["cross"]["declared"]["id_moved"] as Array).size() + (res["cross"]["declared"]["seed_moved"] as Array).size(), 0, "两入口编号与种子逐格相同")
	t.check(res["rng_same"] and res["untouched"], "随机流同、原配置未变")


## 单向声明：原入口里后声明的点先铺就连不上，成孤点、校验不过；副本两种顺序都连上
static func run_one_way(t: TestCase) -> void:
	t.begin("MOD-645 · 单向声明的先后")
	var pair := _base()
	var res := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "one_way"), SEED)
	var o: Dictionary = res["runs"][Mod645Probe.ORIGINAL]
	t.check(bool(o["declared"]["check"]["ok"]), "原序：校验通过")
	t.check(not bool(o["swapped"]["check"]["ok"]), "交换：校验不过")
	t.check((o["swapped"]["check"]["rules"] as Array).has("isolated"), "交换：孤点")
	var lost: Dictionary = o["swapped"]["rows"][0]
	t.eq(lost["key"], "6:3", "孤点在 6:3")
	t.eq(int(lost["degree"]), 0, "一条边都没有")
	t.check(not lost["from_entry"] and not lost["to_goal"], "出生点到不了，也走不到终点")
	t.eq(res["diffs"][Mod645Probe.ORIGINAL]["only_a"], ["6:2|6:3"], "原入口交换后少的就是这条")
	var p: Dictionary = res["runs"][Mod645Probe.TWO_PASS]
	t.check(bool(p["declared"]["check"]["ok"]) and bool(p["swapped"]["check"]["ok"]), "副本：两种顺序都通过")
	t.eq(_edges(res["diffs"][Mod645Probe.TWO_PASS]), 0, "副本：交换后边集不变")
	var link: Dictionary = p["swapped"]["rows"][0]["links"][0]
	t.check(int(link["edges"]) == 1 and link["go"] and link["back"], "副本：6:3 到 6:2 一条，双向可走")


## 双向声明：两边都只连一条；原入口和副本一样
static func run_two_way(t: TestCase) -> void:
	t.begin("MOD-645 · 双向声明只连一条")
	var pair := _base()
	var res := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "two_way"), SEED)
	for entry in [Mod645Probe.ORIGINAL, Mod645Probe.TWO_PASS]:
		for order in ["declared", "swapped"]:
			var run: Dictionary = res["runs"][entry][order]
			t.eq(int(run["snap"]["parallel"]), 0, "%s %s：没有平行边" % [entry, order])
			t.check(bool(run["check"]["ok"]), "%s %s：通过" % [entry, order])
		t.eq(_edges(res["diffs"][entry]), 0, "%s：交换后边集不变" % entry)


## 重复列：原入口连出平行边（校验不拦），副本只连一条
static func run_dup_link(t: TestCase) -> void:
	t.begin("MOD-645 · 同一列写两次")
	var pair := _base()
	var res := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "dup_link"), SEED)
	var o: Dictionary = res["runs"][Mod645Probe.ORIGINAL]["declared"]
	t.eq(int(o["snap"]["parallel"]), 2, "原入口：两组平行边")
	t.check(bool(o["check"]["ok"]), "原入口：校验照样通过")
	t.eq(int(o["rows"][0]["links"][0]["edges"]), 2, "6:2 到线段格两条")
	var p: Dictionary = res["runs"][Mod645Probe.TWO_PASS]["declared"]
	t.eq(int(p["snap"]["parallel"]), 0, "副本：没有平行边")
	t.eq(int(p["edges"]), int(o["edges"]) - 2, "副本少两条")
	t.eq(_edges(res["diffs"][Mod645Probe.ORIGINAL]) + _edges(res["diffs"][Mod645Probe.TWO_PASS]), 0, "两入口各自交换后不变")


## 重复格：先写的占格，后写的整点跳过；谁占格看先后（两入口一样），交换后可能成孤点
static func run_dup_cell(t: TestCase) -> void:
	t.begin("MOD-645 · 两点落同一格")
	var pair := _base()
	var res := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "dup_cell"), SEED)
	for entry in [Mod645Probe.ORIGINAL, Mod645Probe.TWO_PASS]:
		var d: Dictionary = res["runs"][entry]["declared"]
		var s: Dictionary = res["runs"][entry]["swapped"]
		t.check(String(d["rows"][1]["place"]).begins_with("重复格跳过"), "%s：后一点跳过" % entry)
		t.eq(d["snap"]["nodes"]["6:2"]["event"], String(HourglassMapConfig.CLOCK_ROOM_EVENT), "%s 原序：格里是先写的那点" % entry)
		t.eq(s["snap"]["nodes"]["6:2"]["event"], "", "%s 交换：换成另一点" % entry)
		t.check(not bool(s["check"]["ok"]), "%s 交换：占格的点只连缺失列，校验不过" % entry)
		t.eq((res["diffs"][entry]["type_moved"] as Array), ["6:2"], "%s：内容随顺序变" % entry)
	t.eq(_edges(res["cross"]["declared"]) + _edges(res["cross"]["swapped"]), 0, "两入口同序边集相同")


## 自指、缺失列、占格：不连、不报错；自指加交换在原入口里同样丢路
static func run_self_missing_occupied(t: TestCase) -> void:
	t.begin("MOD-645 · 自指、缺失列、占格")
	var pair := _base()
	var sf := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "self"), SEED)
	var link: Dictionary = sf["runs"][Mod645Probe.ORIGINAL]["declared"]["rows"][0]["links"][1]
	t.check(link["what"] == "自指" and int(link["edges"]) == 0, "自指不连")
	t.check(not bool(sf["runs"][Mod645Probe.ORIGINAL]["swapped"]["check"]["ok"]), "原入口交换：6:3 只剩自指与后置点，成孤点")
	t.check(bool(sf["runs"][Mod645Probe.TWO_PASS]["swapped"]["check"]["ok"]), "副本交换：连上")
	var ms := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "missing"), SEED)
	var r0: Array = ms["runs"][Mod645Probe.ORIGINAL]["declared"]["rows"]
	t.check(r0[0]["links"][1]["what"] == "缺失列" and r0[1]["links"][1]["what"] == "缺失列", "空列与越界列都记缺失")
	t.check(bool(ms["runs"][Mod645Probe.ORIGINAL]["declared"]["check"]["ok"]), "有一条到线段格就通过")
	var oc := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "occupied"), SEED)
	var rows: Array = oc["runs"][Mod645Probe.ORIGINAL]["declared"]["rows"]
	t.eq(rows[0]["place"], "占格跳过", "落在线段格上的点整点跳过")
	t.eq(rows[1]["links"][0]["what"], "既有格", "另一点声明的那列连的是线段格本身")
	for entry in [Mod645Probe.ORIGINAL, Mod645Probe.TWO_PASS]:
		t.eq(_edges(oc["diffs"][entry]), 0, "%s：占格例交换后不变" % entry)


## 三点链：原入口倒序后中间那点成孤点；副本两种顺序边集相同
static func run_chain(t: TestCase) -> void:
	t.begin("MOD-645 · 三点链")
	var pair := _base()
	var res := Mod645Survey.one(pair[0], _case(pair[0], pair[1], "chain"), SEED)
	t.eq(res["diffs"][Mod645Probe.ORIGINAL]["only_a"], ["6:2|6:3", "6:3|6:4"], "原入口倒序丢两条")
	t.eq(_edges(res["diffs"][Mod645Probe.TWO_PASS]), 0, "副本不变")
	t.eq(_edges(res["cross"]["declared"]), 0, "原序两入口一致")


## 全部例 × 种子：副本除重复格外交换不变；编号与种子按落位先后走，两入口逐格相同；随机流与原配置不变
static func run_survey(t: TestCase) -> void:
	t.begin("MOD-645 · 全部例与种子")
	var pair := _base()
	var res := Mod645Survey.all(pair[0], pair[1])
	t.eq(res.size(), 10 * Mod645Survey.SEEDS.size(), "十例 × 五种子")
	t.eq(Mod645Survey.order_changes(res, Mod645Probe.ORIGINAL), 4 * Mod645Survey.SEEDS.size(), "原入口：单向、重复格、自指、三点链随顺序变")
	t.eq(Mod645Survey.order_changes(res, Mod645Probe.TWO_PASS, ["dup_cell"]), 0, "副本：除重复格外不随顺序变")
	var ids := 0
	var same_rng := true
	for r in res:
		same_rng = same_rng and r["rng_same"] and r["untouched"]
		for order in ["declared", "swapped"]:
			var d: Dictionary = r["cross"][order]
			ids += (d["id_moved"] as Array).size() + (d["seed_moved"] as Array).size() + (d["type_moved"] as Array).size()
	t.eq(ids, 0, "两入口同序：编号、内容种子、类型逐格相同")
	t.check(same_rng, "交换顺序不改随机数消耗，原配置未变")
