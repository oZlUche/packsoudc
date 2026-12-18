extends RefCounted
## MOD-270：难度规则下休息点和撤离点的留取。魔法废墟中图副本上与原版 DifficultyMap 同种子逐点比较：
## 保留比例向下取整、至少一处、无休息点；撤离点定时关闭优先、无定时选免费、全收费免费用、无出口；
## 逐边核连通、未选节点内容不动；关一项不影响另一项；读回的旧图不再删点；两轮存读。

const K := preload("res://core/run/mod_270/mod270_keys.gd")
const M := preload("res://core/run/mod_270/mod270_thin.gd")


static func _map(s: int) -> MapGraph:
	var c: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	return c.map_source.resolve(s, &"medium")


static func _copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())


static func _ids(g: MapGraph, type: StringName) -> Array:
	var out: Array = []
	for id in g.node_ids():
		if g.get_node(id).type == type:
			out.append(id)
	out.sort()
	return out


## 原版在副本上跑一步之后，没被动的点内容与原图一样吗
static func _others_same(raw: MapGraph, done: MapGraph, touched: Array) -> bool:
	for id in raw.node_ids():
		if touched.has(id):
			continue
		if raw.get_node(id).content != done.get_node(id).content or raw.get_node(id).type != done.get_node(id).type:
			return false
	return true


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-270 · 两项开关各管各的")
	t.check(K.resolve({}, K.RESTS) == {"on": true, "why": "default"} and K.resolve({}, K.EXTRACT) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.RESTS: false}, K.RESTS)["on"] == false and K.resolve({K.RESTS: false}, K.EXTRACT)["on"] == true, "关休息点不关撤离点")
	t.check(K.resolve({K.EXTRACT: 1}, K.EXTRACT) == {"on": false, "why": "bad_value"} and K.resolve({K.EXTRACT: 1}, K.RESTS)["on"] == true, "撤离点坏值只停这一项")


static func run_rests(t: TestCase) -> void:
	t.begin("MOD-270 · 休息点：比例向下取整、至少一处、与原版同种子逐点一致")
	var bad := 0
	var n := 0
	var seen_floor := false
	for s in range(1, 7):
		var g := _map(s)
		var rests := _ids(g, &"rest")
		for pct in [0, 34, 50, 99]:
			var dump := JSON.stringify(g.to_dict())
			var v := M.rests(g, pct, s)
			var done := _copy(g)
			var removed := DifficultyMap.trim_rests(done, pct, s)
			n += 1
			var want := maxi(1, floori(rests.size() * pct / 100.0)) if rests.size() > 1 else rests.size()
			if v["kept"] != _ids(done, &"rest") or int(v["keep"]) != want or removed != rests.size() - want:
				bad += 1
			if rests.size() > 1 and rests.size() * pct % 100 != 0 and pct > 0:
				seen_floor = true
			if JSON.stringify(g.to_dict()) != dump or M.edges_of(done) != M.edges_of(g) or not _others_same(g, done, (v["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["fate"] == "junction").map(func(r: Dictionary) -> int: return r["id"])):
				bad += 1
	t.check(n == 24 and bad == 0, "6 个种子 × 4 档：保留点、个数、边、别的点都与原版一致（不一致 %d）" % bad)
	t.check(seen_floor, "有不能整除的例子（向下取整）")
	var g2 := _map(2)
	t.check((M.rests(g2, 0, 2)["kept"] as Array).size() == 1, "0%%：至少留一处")
	t.check((M.rests(g2, 100, 2)["rows"] as Array).all(func(r: Dictionary) -> bool: return r["why"] == "untouched"), "100%%：不动")
	var none := _copy(g2)
	for id in _ids(none, &"rest"):
		none.get_node(id).type = &"junction"
	var vn := M.rests(none, 50, 2)
	t.check(vn["rests"] == 0 and (vn["kept"] as Array).is_empty() and DifficultyMap.trim_rests(_copy(none), 50, 2) == 0, "没有休息点：什么都不动")
	var one := _copy(g2)
	var rs := _ids(one, &"rest")
	for i in range(1, rs.size()):
		one.get_node(rs[i]).type = &"junction"
	t.check(M.rests(one, 0, 2)["kept"] == [rs[0]], "只有一个：留着")


static func run_extract(t: TestCase) -> void:
	t.begin("MOD-270 · 撤离点：定时关闭优先、无定时选免费、全收费免费用、无出口")
	var g := _map(3)
	var ex := _ids(g, &"extract")
	t.check(ex.size() >= 2, "原图有 %d 个撤离点" % ex.size())
	var a := _copy(g)
	for id in ex:
		a.get_node(id).content["fee"] = 30
	a.get_node(ex[1]).content["closes_at"] = 12
	var va := M.extract(a)
	var da := _copy(a)
	t.check(va["reason"] == "closing" and va["keep"] == ex[1] and DifficultyMap.keep_one_extract(da) == ex[1], "带定时关闭的那个先留，哪怕收费")
	t.check(va["rows"].filter(func(r: Dictionary) -> bool: return r["fate"] == "kept")[0]["fee_before"] == 30 and not da.get_node(ex[1]).content.has("fee"), "留下的那个免掉费用（30 → 0）")
	var b := _copy(g)
	for id in ex:
		b.get_node(id).content.erase("closes_at")
		b.get_node(id).content["fee"] = 20
	b.get_node(ex[ex.size() - 1]).content.erase("fee")
	var vb := M.extract(b)
	t.check(vb["reason"] == "free_lowest" and vb["keep"] == ex[ex.size() - 1] and DifficultyMap.keep_one_extract(_copy(b)) == vb["keep"], "没有定时：留免费里 id 最小的")
	var c := _copy(g)
	for id in ex:
		c.get_node(id).content.erase("closes_at")
		c.get_node(id).content["fee"] = 10
	var vc := M.extract(c)
	var dc := _copy(c)
	t.check(vc["reason"] == "all_paid_lowest" and vc["keep"] == ex[0] and DifficultyMap.keep_one_extract(dc) == ex[0] and PaidExtracts.fee_of(dc.get_node(ex[0])) == 0, "全收费：留 id 最小的、免费用")
	t.check(_ids(dc, &"extract") == [ex[0]] and M.edges_of(dc) == M.edges_of(c) and _others_same(c, dc, ex), "其余变路口；边与别的点都不动")
	var d := _copy(g)
	for id in ex:
		d.get_node(id).type = &"junction"
	var vd := M.extract(d)
	t.check(vd["keep"] == -1 and vd["reason"] == "none" and DifficultyMap.keep_one_extract(_copy(d)) == -1, "没有出口：-1")


static func run_settled(t: TestCase) -> void:
	t.begin("MOD-270 · 关一项不影响另一项；读回旧图不再删点；两轮存读")
	var g := _map(4)
	var off := M.rests(g, 50, 4, true, {K.RESTS: false})
	var ex := M.extract(g, true, {K.RESTS: false})
	t.check(off == {"on": false, "why": "set"} and ex["on"] and ex == M.extract(g), "关休息点：撤离点明细照旧")
	var off2 := M.extract(g, true, {K.EXTRACT: false})
	t.check(off2 == {"on": false, "why": "set"} and M.rests(g, 50, 4, true, {K.EXTRACT: false}) == M.rests(g, 50, 4), "关撤离点：休息点明细照旧")
	var done := _copy(g)
	DifficultyMap.trim_rests(done, 50, 4)
	DifficultyMap.keep_one_extract(done)
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(MapGraph.from_dict(JSON.parse_string(JSON.stringify(done.to_dict()))).to_dict())))
	var sr := M.rests(back, 50, 4, false)
	var se := M.extract(back, false)
	t.check(sr["mode"] == "settled" and sr["kept"] == _ids(done, &"rest") and (sr["rows"] as Array).is_empty(), "读回旧图：休息点只报现状，不再删")
	t.check(se["mode"] == "settled" and se["keep"] == _ids(done, &"extract")[0] and se["extracts"] == 1, "读回旧图：撤离点只剩一个，照报")
	var fresh := M.rests(MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict()))), 50, 4)
	t.check(fresh["kept"] == M.rests(g, 50, 4)["kept"], "原图存读后预演一样（同种子复现）")
