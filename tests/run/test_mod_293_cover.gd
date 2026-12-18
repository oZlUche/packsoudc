extends RefCounted
## MOD-293：格阵各层配额和补给点覆盖。塔、沙漏实图各一：原样无失败；同层超配、禁止相邻、刚好覆盖与超一步、无补给、断开、
## 高危层放喘气处、旧图无规则；规则从图上读（生成后改配置不影响）；明细序列与原 LatticeTypeRules.validate 逐条相同；原图不动。

const K := preload("res://core/run/mod_293/mod293_keys.gd")
const M := preload("res://core/run/mod_293/mod293_cover.gd")


static func _ok_map(make: Callable) -> MapGraph:
	for s in range(1, 40):
		var g: MapGraph = make.call(s)
		if g == null:
			continue
		var v := MapValidation.new()
		LatticeTypeRules.validate(g, v)
		if v.ok():
			return g
	return null


static func _tower() -> MapGraph:
	return _ok_map(func(s: int) -> MapGraph: return TowerMapGenerator.new().generate(TowerMapConfig.sample(), s))


static func _hourglass(cfg: HourglassMapConfig = null) -> MapGraph:
	var c := cfg if cfg != null else HourglassMapConfig.sample()
	return _ok_map(func(s: int) -> MapGraph: return HourglassMapGenerator.new().generate(c, s))


static func _copy(g: MapGraph) -> MapGraph:
	return MapGraph.from_dict(g.to_dict())


## 可以随便改类型的点（不是出生、终点、撤离、配额或覆盖里的类型）
static func _plain(g: MapGraph, row: int = -1) -> Array[int]:
	var out: Array[int] = []
	for id in g.node_ids():
		var n := g.get_node(id)
		if row >= 0 and int(n.layout.get("row", -1)) != row:
			continue
		if n.type in [&"spawn", &"core", &"extract", &"shop", &"rest", &"elite"] or g.goal_ids.has(id) or g.entry_ids.has(id):
			continue
		out.append(id)
	return out


static func _items(r: Dictionary, rule: String) -> Array:
	var out: Array = []
	for it in r.get("items", []):
		if String(it["rule"]) == rule:
			out.append(it)
	return out


static func _cov(r: Dictionary, type: String) -> Dictionary:
	for row in r.get("coverage", []):
		if String(row["type"]) == type:
			return row
	return {}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-293 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var g := _tower()
	t.eq(M.report(g, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.report(null)["why"], "no_graph", "没有图")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-293 · 塔、沙漏实图：无失败、明细与原校验相同、覆盖表有来源与恰在上限的点、原图不动")
	for pair in [["塔", _tower()], ["沙漏", _hourglass()]]:
		var g: MapGraph = pair[1]
		if g == null:
			t.check(false, "%s生成不出" % pair[0])
			continue
		var before: Dictionary = g.to_dict()
		var r := M.report(g)
		t.eq(r["why"], "ok", "%s：无失败" % pair[0])
		t.eq(r["order"], [], "%s：明细空" % pair[0])
		t.check(r["same"], "%s：与原校验相同" % pair[0])
		var rules: Dictionary = g.layout_meta["type_rules"]
		for type in rules["coverage"]:
			var row := _cov(r, String(type))
			t.check(not (row["sources"] as Array).is_empty(), "%s：%s 有来源点" % [pair[0], type])
			t.eq((row["over"] as Array).size() + (row["unreachable"] as Array).size(), 0, "%s：%s 全覆盖" % [pair[0], type])
		t.eq(g.to_dict(), before, "%s：原图不动" % pair[0])


static func run_quota_adjacent(t: TestCase) -> void:
	t.begin("MOD-293 · 同层超配一处列出层号与节点、禁止相邻列出那条边；序列与原校验相同；不补点不改边")
	var g := _hourglass()
	if g == null:
		t.check(false, "沙漏生成不出")
		return
	# 同层超配：找一层，把两个不相邻的普通点改成商店（配额至多 1）
	var over := _copy(g)
	var row := -1
	var picks: Array[int] = []
	for r in range(1, int(over.layout_meta.get("rows", 0))):
		var plain := _plain(over, r)
		var have := 0
		for id in over.node_ids():
			if int(over.get_node(id).layout.get("row", -1)) == r and over.get_node(id).type == &"shop":
				have += 1
		for a in plain:
			for b in plain:
				if a < b and not over.neighbors(a).has(b) and picks.is_empty() and have == 0:
					picks = [a, b] as Array[int]
		if not picks.is_empty():
			row = r
			break
	t.check(row >= 0, "找到一层有两个不相邻的普通点")
	for id in picks:
		over.get_node(id).type = &"shop"
	var before := over.to_dict()
	var r1 := M.report(over)
	var q := _items(r1, "quota")
	t.eq(q.size(), 1, "超配只报一处")
	if q.size() == 1:
		t.eq([q[0]["row"], q[0]["type"], q[0]["n"], q[0]["why"]], [row, "shop", 2, "over"], "第 %d 层商店 2 个，超配" % row)
		t.eq(q[0]["ids"], [picks[0], picks[1]], "列出实际节点")
	t.check(r1["same"], "序列与原校验相同（%s / %s）" % [r1["order"], r1["real"]])
	t.eq(over.to_dict(), before, "不补点不改边")

	# 禁止相邻：任挑一条两端都普通的边，两端改精英
	var adj := _copy(g)
	var edge: MapEdge = null
	var plain_all := _plain(adj)
	for e in adj.edges:
		if plain_all.has(e.from_id) and plain_all.has(e.to_id) and not e.is_portal():
			edge = e
			break
	t.not_null(edge, "找到两端普通的边")
	if edge != null:
		adj.get_node(edge.from_id).type = &"elite"
		adj.get_node(edge.to_id).type = &"elite"
		var r2 := M.report(adj)
		var a := _items(r2, "adjacent")
		var hit := false
		for it in a:
			if [it["from"], it["to"]] == [edge.from_id, edge.to_id]:
				hit = true
				t.eq(it["types"], ["elite", "elite"], "两端都是精英")
		t.check(hit, "禁止相邻列出那条边 %d—%d" % [edge.from_id, edge.to_id])
		t.check(r2["same"], "序列与原校验相同（%s / %s）" % [r2["order"], r2["real"]])


static func run_coverage(t: TestCase) -> void:
	t.begin("MOD-293 · 覆盖：刚好覆盖不报、上限少一步报恰在上限的那些点（多一步）；无补给全报；断开的点到不了；高危层禁放与免查")
	var g := _tower()
	if g == null:
		t.check(false, "塔生成不出")
		return
	var base := M.report(g)
	var rest := _cov(base, "rest")
	var dist := MapNavigator.distances_to_type(g, &"rest")
	var far := 0
	for id in dist:
		if g.get_node(id).danger <= int(g.layout_meta["type_rules"]["no_haven_in_danger_above"]):
			far = maxi(far, int(dist[id]))
	# 刚好覆盖：图内上限改成最远步数
	var exact := _copy(g)
	exact.layout_meta["type_rules"]["coverage"]["rest"] = far
	var re := M.report(exact)
	t.eq(_items(re, "coverage").size(), 0, "上限 = 最远 %d 步：不报" % far)
	var edge_ids: Array = _cov(re, "rest")["edge"]
	t.check(not edge_ids.is_empty(), "恰在上限的点列出（%d 个）" % edge_ids.size())
	# 超一步：上限少一步
	var short := _copy(g)
	short.layout_meta["type_rules"]["coverage"]["rest"] = far - 1
	var rs := M.report(short)
	var c := _items(rs, "coverage")
	t.eq(c.size(), 1, "上限少一步：报一条")
	var over_ids: Array = []
	for o in _cov(rs, "rest")["over"]:
		over_ids.append(o["id"])
		t.eq(o["excess"], 1, "节点 %d 多一步" % o["id"])
	over_ids.sort()
	edge_ids.sort()
	t.eq(over_ids, edge_ids, "多一步的点 = 刚才恰在上限的点")
	if c.size() == 1:
		t.eq(c[0]["count"], edge_ids.size(), "条数里的数目一致")
	t.check(rs["same"], "序列与原校验相同")
	t.check(rest.has("sources"), "原图覆盖表有来源")

	# 无补给：所有休息点改成战斗
	var none := _copy(g)
	for id in none.node_ids():
		if none.get_node(id).type == &"rest":
			none.get_node(id).type = &"battle"
	var rn := M.report(none)
	var cn := _items(rn, "coverage")
	var rest_items: Array = cn.filter(func(it: Dictionary) -> bool: return it["type"] == "rest")
	t.eq(rest_items.size(), 1, "无休息点：报 rest 覆盖")
	if rest_items.size() == 1:
		t.check(rest_items[0]["no_source"], "标出没有来源点")
	var rown := _cov(rn, "rest")
	t.eq((rown["unreachable"] as Array).size() + (rown["exempt"] as Array).size(), none.node_count(), "每个点要么到不了、要么在高危层免查")
	t.check(rn["same"], "序列与原校验相同")

	# 断开：摘掉一个普通点的所有边
	var cut := _copy(g)
	var lone := -1
	for id in _plain(cut):
		if cut.get_node(id).danger <= 1:
			lone = id
			break
	for e in cut.edges_of(lone).duplicate():
		cut.remove_edge(e)
	var rc := M.report(cut)
	var unreach := false
	for type in cut.layout_meta["type_rules"]["coverage"]:
		if (_cov(rc, String(type))["unreachable"] as Array).has(lone):
			unreach = true
	t.check(unreach, "断开的点 %d 列为到不了" % lone)
	t.check(not _items(rc, "coverage").is_empty(), "断开报覆盖")
	t.check(rc["same"], "序列与原校验相同")

	# 高危层：沙漏中段高危，放一个休息点
	var dcfg := HourglassMapConfig.sample()
	dcfg.danger_by_row = [0, 0, 2, 2, 2, 2, 0, 0] as Array[int]
	var hd := _hourglass(dcfg)
	t.not_null(hd, "带高危层的沙漏生成得出")
	if hd != null:
		var rh0 := M.report(hd)
		t.check(not (_cov(rh0, "rest")["exempt"] as Array).is_empty(), "高危层的点列入免查")
		var hv := _copy(hd)
		var spot := -1
		for id in _plain(hv):
			if hv.get_node(id).danger > 1:
				spot = id
				break
		hv.get_node(spot).type = &"rest"
		var rh := M.report(hv)
		var h := _items(rh, "haven")
		t.eq(h.size(), 1, "高危层放休息点：报一处")
		if h.size() == 1:
			t.eq([h[0]["id"], h[0]["type"]], [spot, "rest"], "列出那个节点")
		t.check(rh["same"], "序列与原校验相同（%s / %s）" % [rh["order"], rh["real"]])


static func run_rules_from_map(t: TestCase) -> void:
	t.begin("MOD-293 · 规则从图上读：旧图无规则不判；生成后改配置不影响；读档后同样结果")
	var cfg := TowerMapConfig.sample()
	var g := _ok_map(func(s: int) -> MapGraph: return TowerMapGenerator.new().generate(cfg, s))
	if g == null:
		t.check(false, "塔生成不出")
		return
	var old := _copy(g)
	old.layout_meta.erase("type_rules")
	for id in old.node_ids():
		if old.get_node(id).type == &"rest":
			old.get_node(id).type = &"battle"
	var ro := M.report(old)
	t.eq([ro["why"], ro["real"], ro["same"]], ["no_rules", [], true], "旧图无规则：不判，原校验也不判")
	# 生成后把配置的覆盖收得很紧、配额压到 0：图里那份不变，照样无失败
	cfg.rules.coverage = {"rest": 0, "shop": 0}
	cfg.rules.quota = {"shop": [0, 0], "rest": [0, 0], "elite": [0, 0]}
	var r := M.report(g)
	t.eq(r["why"], "ok", "改了当前配置：按图内规则仍无失败")
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	var rb := M.report(back)
	t.eq([rb["why"], rb["order"]], [r["why"], r["order"]], "读档后同样结果")
	var rt := M.row_types(g, 0)
	t.check(rt.has("spawn"), "第 0 层有出生点")
