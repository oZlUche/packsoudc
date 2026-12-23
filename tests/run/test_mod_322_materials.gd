extends RefCounted
## MOD-322：材料点分环落位与名额外溢。实图（自由模式章节的环形配置，旁听生成器记下类型分配之前的图与随机流位置）
## 复演每环需求、承接与落位，与最终图逐点相同；受限图：内环配额远超可落点 → 连续外溢、最外环还放不下就不落；
## 不同产物倍率；不碰战斗路线旁、混合 / 战斗路线与固定点；主随机流不动；读回一致；不补造节点。

const K := preload("res://core/run/mod_322/mod322_keys.gd")
const M := preload("res://core/run/mod_322/mod322_materials.gd")
const G := preload("res://core/run/mod_322/mod322_gen.gd")


static func _base() -> RingMapConfig:
	var c := TestSupport.load_content("free_mode")
	return c.chapter.map_source.generator_config as RingMapConfig


## 配置副本：每环规格各自复制（别改章节资产）
static func _copy(cfg: RingMapConfig) -> RingMapConfig:
	var o := cfg.duplicate(true) as RingMapConfig
	var rings: Array[RingSpec] = []
	for s in cfg.rings:
		var d := (s as RingSpec).duplicate(true) as RingSpec
		d.produce = s.produce.duplicate()
		d.material_nodes = s.material_nodes.duplicate()
		rings.append(d)
	o.rings = rings
	return o


static func _types(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		out[id] = "%s|%s" % [n.type, n.content.get("search_kind", "")]
	return out


static func _asked(cfg: RingMapConfig) -> int:
	var n := 0
	for s in cfg.rings:
		for k in s.material_nodes:
			n += int(s.material_nodes[k])
	return n


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-322 · 明细开关：缺省开、布尔照用、非布尔只停这一项；没有配置")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.trace({}, 0, _base(), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.trace({}, 0, null)["why"], "no_config", "没有配置")


static func _check(t: TestCase, tag: String, cfg: RingMapConfig, sd: int) -> Dictionary:
	var gen := G.new()
	var g := gen.generate(cfg, sd)
	t.not_null(g, "%s：种子 %d 生成" % [tag, sd])
	if g == null:
		return {}
	var tr_ := M.trace(gen.snap, gen.rng_state, cfg)
	t.check(tr_["ok"], "%s：复演分配成功" % tag)
	var mine := _types(tr_["graph"])
	var real := _types(g)
	t.eq(mine, real, "%s：复演后每个点的类型与种类与最终图相同" % tag)
	var rd := M.read(g, cfg)
	t.eq([rd["count"], tr_["placed"]], [tr_["placed"], tr_["placed"]], "%s：最终图材料点 %d 个 = 复演落下的" % [tag, rd["count"]])
	t.eq(tr_["asked"], _asked(cfg), "%s：需求合计 = 各环配额之和（%d）" % [tag, tr_["asked"]])
	t.eq(int(tr_["placed"]) + (tr_["dropped"] as Array).size(), tr_["asked"], "%s：落下 + 没落 = 需求" % tag)
	var groups_ok := true
	var chain_ok := true
	var prev_left: Array = []
	for r in tr_["rings"]:
		for row in r["rows"]:
			groups_ok = groups_ok and (row["group"] == "off" or row["group"] == "search_route") and not (r["blocked"] as Array).has(row["id"]) and not (r["fixed"] as Array).has(row["id"])
		for k in prev_left:
			chain_ok = chain_ok and (r["wanted"] as Array).has(k)
		prev_left = r["left"]
	t.check(groups_ok, "%s：只落在路线外或只在搜索路线上的点，不碰不能动的与固定点" % tag)
	t.check(chain_ok, "%s：每环剩下的种类都进了外一环的需求" % tag)
	t.check(rd["produce_all_ok"], "%s：每个点的产物表 = 它所在环的" % tag)
	t.check(tr_["main_kept"], "%s：材料这一步不动主随机流（派生流种子 %d）" % [tag, tr_["derived_seed"]])
	t.eq(g.node_count(), MapGraph.from_dict(gen.snap).node_count(), "%s：不补造节点" % tag)
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.eq(M.read(back, cfg), rd, "%s：读回数值一致" % tag)
	return {"trace": tr_, "read": rd, "graph": g}


static func run_real(t: TestCase) -> void:
	t.begin("MOD-322 · 实图：自由模式环形配置，每环需求、承接、落位与最终图相同")
	var cfg := _base()
	for sd in [7, 11]:
		var r := _check(t, "实图 %d" % sd, cfg, sd)
		if r.is_empty():
			continue
		var tr_: Dictionary = r["trace"]
		var froms := {}
		var blocked := 0
		var fixed := 0
		for ring in tr_["rings"]:
			blocked += (ring["blocked"] as Array).size()
			fixed += (ring["fixed"] as Array).size()
			for row in ring["rows"]:
				froms[row["from"]] = int(froms.get(row["from"], 0)) + 1
		t.check(blocked > 0 and fixed > 0, "实图 %d：有不能动的点 %d 个（战斗 / 混合路线与战斗路线旁）、已钉死的 %d 个" % [sd, blocked, fixed])
		print("  · " + "实图 %d：落位原类型 %s，没落 %s" % [sd, froms, tr_["dropped"]])


static func run_limited(t: TestCase) -> void:
	t.begin("MOD-322 · 受限图：内环配额远超可落点 → 连续外溢、最外环放不下就不落；不同产物倍率")
	var cfg := _copy(_base())
	var inner := cfg.spec_for_ring(1)
	inner.material_nodes = {"mine": 40}
	var r := _check(t, "受限", cfg, 7)
	if r.is_empty():
		return
	var tr_: Dictionary = r["trace"]
	var spilled := 0
	for ring in tr_["rings"]:
		if not (ring["left"] as Array).is_empty():
			spilled += 1
	t.check(spilled >= 2, "连续外溢：%d 环有剩" % spilled)
	t.check(not (tr_["dropped"] as Array).is_empty(), "最外环还放不下：没落 %d 个" % (tr_["dropped"] as Array).size())
	var outer := cfg.spec_for_ring(cfg.ring_count())
	outer.produce = {"plant": 3.0, "mineral": 0.5}
	var p := _check(t, "倍率", cfg, 7)
	if p.is_empty():
		return
	var g: MapGraph = p["graph"]
	var seen := false
	for id in g.node_ids():
		var n := g.get_node(id)
		if int(n.layout.get("ring", 0)) == cfg.ring_count():
			seen = seen or n.produce == {"plant": 3.0, "mineral": 0.5}
	t.check(seen, "最外环的点带上 plant 3、mineral 0.5")
