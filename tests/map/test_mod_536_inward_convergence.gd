## MOD-536：多条路线向内推进时的绕行与合流（独立枚举落槽 / 次序 / 间距 vs 真实 _advance_ring 的 _link 尝试序列）
extends RefCounted

const C := preload("res://core/run/mod_536/mod536_inward_convergence.gd")


## 样例配置（工具也用）：[名, 配置]
static func configs() -> Array:
	var small := RingMapConfig.sample(3)
	var mid := RingMapConfig.sample(5)
	var big := RingMapConfig.sample(6)
	var tight := RingMapConfig.sample(5)
	tight.entry_min_gap = 6
	var late := RingMapConfig.sample(5)
	late.converge_after_ring = 4
	var early := RingMapConfig.sample(5)
	early.converge_after_ring = 0
	return [["3 环小图", small], ["5 环", mid], ["6 环", big], ["5 环 · 间距 6", tight], ["5 环 · 合流阈值 4", late], ["5 环 · 合流阈值 0", early]]


static func tally(results: Array) -> Dictionary:
	var t := {"maps": 0, "built": 0, "rings": 0, "diffs": 0, "直达": 0, "绕行": 0, "两侧等长绕行": 0, "无落槽": 0, "截断": 0,
		"单候选相撞": 0, "退让": 0, "挤不开": 0, "重试": 0, "合流前合流": 0, "合流后合流": 0, "到核心": 0, "入口不通": 0}
	for res in results:
		t["maps"] += 1
		t["built"] += 1 if res["built"] else 0
		t["diffs"] += (res["diffs"] as Array).size()
		for rg in res["rings"]:
			var rec: Dictionary = rg["rec"]
			if int(rec["r"]) == 0:
				t["到核心"] += (rec["active"] as Array).size()
				continue
			t["rings"] += 1
			var singles := {}
			for i in rec["routes"]:
				var a: Dictionary = rec["routes"][i]
				t[a["kind"]] = int(t.get(a["kind"], 0)) + 1
				for s in a["sides"]:
					if String(s["stop"]) == "高危区" or String(s["stop"]) == "别的路线":
						t["截断"] += 1
				if (a["cands"] as Array).size() == 1:
					singles[a["cands"][0]] = int(singles.get(a["cands"][0], 0)) + 1
			for k in singles:
				if int(singles[k]) > 1:
					t["单候选相撞"] += 1
			for row in rg["judge"]["rows"]:
				t["退让"] += 1 if row["fallback"] else 0
				t["挤不开"] += 1 if row.get("squeezed", false) else 0
				t["重试"] += 1 if int(row["attempts"]) > 1 else 0
			for m in rg["judge"]["merged"]:
				t["合流前合流" if rec["exclusive"] else "合流后合流"] += 1
		for e in res["reach"]:
			if not res["reach"][e]:
				t["入口不通"] += 1
	return t


static func run_maps(t: TestCase) -> void:
	t.begin("MOD-536 · 六种配置各 15 个种子：每环落槽 / 次序 / 间距 / 尝试序列 / 落点 / 说明 / 随机消耗与独立推算一致；合流阈值前不合流；造出的图入口都通核心")
	var all: Array = []
	for c in configs():
		var res: Array = []
		for p_seed in range(1, 16):
			res.append(C.run(c[1], p_seed))
		var one := tally(res)
		t.eq(one["diffs"], 0, "%s：对不上 0（%s）" % [c[0], _first_diff(res)])
		t.eq(one["合流前合流"], 0, "%s：合流阈值之前没有合流" % c[0])
		t.eq(one["入口不通"], 0, "%s：入口都通核心" % c[0])
		all.append_array(res)
	var tl := tally(all)
	t.check(tl["rings"] > 100, "落子环数 %d" % tl["rings"])
	t.check(tl["直达"] > 0 and tl["绕行"] + tl["两侧等长绕行"] >= 0, "直达 %d、绕行 %d、两侧等长 %d" % [tl["直达"], tl["绕行"], tl["两侧等长绕行"]])
	t.check(tl["合流后合流"] > 0, "阈值之后出现合流（%d）" % tl["合流后合流"])
	t.check(tl["到核心"] > 0, "路线抵达核心 %d 次" % tl["到核心"])


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-536 · 同种子两轮隔离重放：每环落点、尝试序列与随机状态相同；探针不改生成结果")
	var cfg := RingMapConfig.sample(5)
	for p_seed in [3, 7]:
		var a := C.run(cfg, p_seed)
		var b := C.run(cfg, p_seed)
		var la: Array = []
		var lb: Array = []
		for rg in a["rings"]:
			la.append([rg["rec"]["links"], rg["rec"]["state_land"]])
		for rg in b["rings"]:
			lb.append([rg["rec"]["links"], rg["rec"]["state_land"]])
		t.eq(str(la), str(lb), "种子 %d：两轮相同" % p_seed)
		var plain := RingMapGenerator.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = p_seed
		var g := plain.build(cfg, rng)
		var probe := C.Probe.new()
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = p_seed
		var g2 := probe.build(cfg, rng2)
		t.eq([g != null, g2 != null, rng.state == rng2.state], [true, true, true], "种子 %d：探针与原生成器同成败、同随机状态" % p_seed)
		if g != null and g2 != null:
			t.eq(str(g.routes), str(g2.routes), "种子 %d：路线相同" % p_seed)


static func _first_diff(res: Array) -> String:
	for r in res:
		if not (r["diffs"] as Array).is_empty():
			return "种子 %d %s" % [r["seed"], r["diffs"][0]]
	return ""


static func run_detours(t: TestCase) -> void:
	t.begin("MOD-536 · 小图绕行：造好的图上再加一段高危区，逐点比较直达 / 两边绕行 / 截断与宿主 _approach；两侧等长取 +1 侧")
	var kinds := {}
	var stops := {}
	var n := 0
	var bad := 0
	for p_seed in range(1, 9):
		for extra in [0, 2, 4]:
			var g := C.Probe.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = p_seed
			if g.build(RingMapConfig.sample(5), rng) == null:
				continue
			var res := C.detour_scan(g, extra, p_seed * 10 + extra)
			n += int(res["n"])
			bad += (res["diffs"] as Array).size()
			if bad > 0 and (res["diffs"] as Array).size() > 0:
				t.check(false, str(res["diffs"][0]))
			for k in res["kinds"]:
				kinds[k] = int(kinds.get(k, 0)) + int(res["kinds"][k])
			for k in res["stops"]:
				stops[k] = int(stops.get(k, 0)) + int(res["stops"][k])
	t.eq(bad, 0, "%d 点全部一致（方式 %s，截断 %s）" % [n, str(kinds), str(stops)])
	t.check(int(kinds.get("绕行", 0)) + int(kinds.get("两侧等长绕行", 0)) > 0, "出现绕行")
	t.check(int(stops.get("高危区", 0)) > 0, "出现被高危区截断的一侧")
