extends RefCounted
## MOD-340：章节事件的每图出现率与实际布点。真实章节（自由模式、沙漏）固定种子独立开局，与原 survey 同口径；隔离样例覆盖
## 同事件多处、空事件点、固定事件、别的类型带事件、随机点；同种子重复、失败开局、空批次；成功图分母、失败数、图数、总数、
## 单图最大、出现率、首张图；diff 给第一张对不上的图；随机点不算进任何事件。

const K := preload("res://core/run/mod_340/mod340_keys.gd")
const C := preload("res://core/run/mod_340/mod340_census.gd")


static func _content(ch: String) -> TestSupport.Content:
	return TestSupport.load_content(ch, ["events", "node_rules"])


static func _node(g: MapGraph, id: int, type: StringName, eid: String = "", fixed: String = "") -> void:
	var n := MapNode.new()
	n.id = id
	n.type = type
	if eid != "":
		n.content["event"] = eid
	n.layout = {"row": 0, "col": id}
	if fixed != "":
		n.layout["fixed"] = fixed
	g.add_node(n)


static func _sample() -> MapGraph:
	var g := MapGraph.new()
	_node(g, 1, &"event", "event_a")
	_node(g, 2, &"event", "event_a")
	_node(g, 3, &"event")
	_node(g, 4, &"random")
	_node(g, 5, &"battle", "event_b")
	_node(g, 6, &"event", "event_c", "event")
	_node(g, 7, &"search")
	return g


static func _seeds(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(i + 1)
	return out


## 汇总与逐图清单一致：总数 = 每图之和，最大 = 每图最大，图数 = 有它的图，出现率 = 图数 / 成功图，首张图 = 最先出现它的种子
static func _consistent(t: TestCase, r: Dictionary, tag: String) -> void:
	for eid in r["events"]:
		var row: Dictionary = r["events"][eid]
		var total := 0
		var mx := 0
		var maps := 0
		var first := -1
		for m in r["per_map"]:
			var k := int(m["counts"].get(eid, 0))
			total += k
			mx = maxi(mx, k)
			if k > 0:
				maps += 1
				if first < 0:
					first = int(m["seed"])
		t.eq([row["total"], row["max"], row["maps"], row["first_seed"]], [total, mx, maps, first], "%s：%s 总数 / 最大 / 图数 / 首张图与逐图清单同" % [tag, eid])
		t.check(is_equal_approx(float(row["rate"]), float(maps) / float(r["maps"])), "%s：%s 出现率 %.2f = %d / %d" % [tag, eid, row["rate"], maps, r["maps"]])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-340 · 明细开关与空批次：缺省开、布尔照用、非布尔只停这一项；空批次不除零")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var c := _content("free_mode")
	t.eq(C.census(c.chapter, c.items, c.enemies, [1], {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var e := C.census(c.chapter, c.items, c.enemies, [])
	t.eq([e["why"], e["maps"], e["failed"], e["events"], e["per_map"]], ["empty", 0, 0, {}, []], "空批次：零张图、没有事件")
	t.eq(C.survey_view(e), EventDistribution.survey(c.chapter, c.items, c.enemies, []), "空批次与原 survey 同")
	t.check(C.markdown("free_mode", e).contains("成功 0 张"), "空批次也能出汇总")


static func run_sample(t: TestCase) -> void:
	t.begin("MOD-340 · 隔离样例：同事件多处、空事件点、随机点、别的类型带事件、固定事件、开不出的图")
	var r := C.tally([{"seed": 9, "graph": _sample()}, {"seed": 10, "graph": null}, {"seed": 11, "graph": _sample()}])
	t.eq([r["maps"], r["failed"], r["failed_seeds"]], [2, 1, [10]], "成功图分母 2，失败 1 张（种子 10）")
	t.eq(r["events"]["event_a"], {"maps": 2, "total": 4, "max": 2, "first_seed": 9, "off_type": 0, "rate": 1.0}, "同事件一图两处：两张图、四处、单图最多 2")
	t.eq([r["events"]["event_b"]["total"], r["events"]["event_b"]["off_type"], r["off_type_events"]], [2, 2, 2], "战斗点带事件 ID 照数，另记别的类型带事件")
	t.eq([r["events"]["event_c"]["total"], r["fixed_events"]], [2, 2], "固定事件照数，另记固定")
	t.eq([r["event_nodes"], r["blank_event_nodes"], r["random_nodes"]], [8, 2, 2], "事件点 8（含空 2），随机点 2")
	var kinds := {}
	for n in r["per_map"][0]["nodes"]:
		kinds[n["id"]] = n["kind"]
	t.eq(kinds, {1: "event_id", 2: "event_id", 3: "event_blank", 4: "random", 5: "off_type", 6: "event_id"}, "逐点分类；搜索点不列")
	t.eq((r["events"] as Dictionary).keys().size(), 3, "随机点和空事件点不算进任何事件（走到才揭晓的不算已触发）")
	_consistent(t, r, "样例")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-340 · 真实章节：与原 survey 同口径；固定种子重复开局逐图相同；汇总与逐图一致")
	for ch in ["free_mode", "clockwork_hourglass"]:
		var c := _content(ch)
		var seeds := _seeds(12)
		var r := C.census(c.chapter, c.items, c.enemies, seeds)
		t.eq(C.survey_view(r), EventDistribution.survey(c.chapter, c.items, c.enemies, seeds), "%s：成功图、失败数、事件点、每种事件图数 / 总数 / 最大与原 survey 同" % ch)
		t.eq([r["maps"], r["failed"]], [12, 0], "%s：12 张都开得出" % ch)
		t.check(not (r["events"] as Dictionary).is_empty(), "%s：有事件（%d 种）" % [ch, (r["events"] as Dictionary).size()])
		_consistent(t, r, ch)
		var again := C.census(c.chapter, c.items, c.enemies, seeds)
		t.eq(C.diff(r, again), {"same": true}, "%s：同种子再开一遍逐图相同" % ch)
		var random_counted := false
		for m in r["per_map"]:
			for n in m["nodes"]:
				random_counted = random_counted or (n["kind"] == "random" and n["event"] != "")
		t.check(not random_counted, "%s：随机点开局时没有事件 ID（随机点 %d 个不计入）" % [ch, r["random_nodes"]])
		t.check(C.markdown(ch, r).contains("| 事件 | 有它的图 | 出现率"), "%s：汇总表头" % ch)
		var srch: Dictionary = r["events"].get("search_default", {})
		t.check(not srch.is_empty() and int(srch["off_type"]) == int(srch["total"]), "%s：search_default 的 %d 处全不在事件点上（原 survey 照样算进事件）" % [ch, srch.get("total", 0)])
		var typed := 0
		for eid in r["events"]:
			typed += int(r["events"][eid]["total"]) - int(r["events"][eid]["off_type"])
		t.eq(typed, int(r["event_nodes"]) - int(r["blank_event_nodes"]), "%s：落在事件点上的事件处数 = 有 ID 的事件点 %d" % [ch, typed])
	var h := _content("clockwork_hourglass")
	var hr := C.census(h.chapter, h.items, h.enemies, _seeds(6))
	var clock := String(HourglassMapConfig.CLOCK_ROOM_EVENT)
	t.eq([hr["events"].get(clock, {}).get("maps", 0), hr["events"].get(clock, {}).get("max", 0)], [6, 1], "沙漏：钟房每张图一处")
	t.eq(hr["fixed_events"], 6, "沙漏：固定事件 6 处，都是钟房")


static func run_repeat_fail(t: TestCase) -> void:
	t.begin("MOD-340 · 同种子重复与失败开局：重复的照算一张图并单列；开不出的只进失败数")
	var c := _content("free_mode")
	var r := C.census(c.chapter, c.items, c.enemies, [3, 3, 5])
	t.eq([r["maps"], r["duplicate_seeds"]], [3, [3]], "种子 3 两次：三张图，重复的单列")
	t.eq(JSON.stringify(r["per_map"][0]["counts"]), JSON.stringify(r["per_map"][1]["counts"]), "同种子两张图事件相同")
	t.eq(C.survey_view(r), EventDistribution.survey(c.chapter, c.items, c.enemies, [3, 3, 5]), "重复种子与原 survey 同口径（原 survey 也算两张）")
	var broken := c.chapter.duplicate() as ChapterDef
	broken.map_source = null
	var f := C.census(broken, c.items, c.enemies, [1, 2])
	t.eq([f["maps"], f["failed"], f["failed_seeds"], f["events"]], [0, 2, [1, 2], {}], "开不出：成功 0 张、失败 2、没有事件")
	t.eq(C.survey_view(f), EventDistribution.survey(broken, c.items, c.enemies, [1, 2]), "失败开局与原 survey 同")


static func run_diff(t: TestCase) -> void:
	t.begin("MOD-340 · diff：给第一张对不上的图，能还原差异")
	var c := _content("free_mode")
	var a := C.census(c.chapter, c.items, c.enemies, [1, 2, 3])
	var b := a.duplicate(true)
	(b["per_map"][1]["counts"] as Dictionary)["event_x"] = 1
	var d := C.diff(a, b)
	t.eq([d["same"], d["index"], d["seed"]], [false, 1, 2], "第二张（种子 2）对不上")
	t.check(not (d["a"]["counts"] as Dictionary).has("event_x") and int(d["b"]["counts"]["event_x"]) == 1, "两边的逐图计数都给出")
	var shorter := C.census(c.chapter, c.items, c.enemies, [1, 2])
	var d2 := C.diff(a, shorter)
	t.eq([d2["same"], d2["index"], d2["seed"], d2["b"]], [false, 2, 3, null], "张数不同：多出的那张")
	var other := C.census(c.chapter, c.items, c.enemies, [1, 4, 3])
	t.eq([C.diff(a, other)["index"], C.diff(a, other)["seed"]], [1, 2], "种子不同：同位置种子不一样就算对不上")
