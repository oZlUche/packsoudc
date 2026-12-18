extends RefCounted
## MOD-332：格阵分段产物和材料点缺额。真实沙漏章节（旁听生成器记下分段材料前的图与主随机流）逐段复演与最终图同；
## 在同一张图上换分段测段首尾、只有产物无配额、搜索不足需两轮改型、整段无余位、多种材料同抢；固定点与受保护类型不动；
## 产物小数、读回、主随机流前后与派生流。

const K := preload("res://core/run/mod_332/mod332_keys.gd")
const M := preload("res://core/run/mod_332/mod332_segments.gd")
const G := preload("res://core/run/mod_332/mod332_gen.gd")
const CH := "res://data/chapters/clockwork_hourglass.tres"


static func _cfg() -> HourglassMapConfig:
	return (load(CH) as ChapterDef).map_source.generator_config as HourglassMapConfig


static func _gen(sd: int) -> Array:
	var cfg := _cfg()
	var gen := G.new()
	var g := gen.generate(cfg, sd)
	return [gen, g, cfg]


static func _state_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		out[id] = [String(n.type), String(n.content.get("search_kind", "")), JSON.stringify(n.produce)]
	return out


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-332 · 明细开关：缺省开、布尔照用、非布尔只停这一项；没有形状、没有分段")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: {}}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.replay({}, 0, null, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.replay({}, 0, null)["why"], "no_shape", "没有形状")
	var s := LatticeShape.new()
	t.eq(M.replay(MapGraph.new().to_dict(), 0, s)["why"], "no_segments", "没有分段：什么都不写")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-332 · 真实沙漏：逐段复演与最终图同；固定点与受保护类型不动；主随机流不动")
	for sd in [3, 7]:
		var x := _gen(sd)
		var gen: LatticeMapGenerator = x[0]
		var g: MapGraph = x[1]
		var cfg: HourglassMapConfig = x[2]
		t.not_null(g, "种子 %d 生成" % sd)
		if g == null:
			continue
		var r := M.replay(gen.pre, gen.rng_before, gen.shape(cfg))
		t.eq(_state_of(r["graph"]), _state_of(g), "种子 %d：复演后每点类型、材料种类、产物与最终图同" % sd)
		t.eq(gen.rng_before, gen.rng_after, "种子 %d：分段材料不动主随机流（派生流种子 %d）" % [sd, r["derived_seed"]])
		var want := 0
		var got := 0
		var fixed_ok := true
		var guard_ok := true
		var info: Array = []
		for seg in r["segments"]:
			want += (seg["wanted"] as Array).size()
			got += (seg["kinds"] as Array).size()
			for id in seg["fixed"]:
				fixed_ok = fixed_ok and String(g.get_node(int(id)).content.get("search_kind", "")) == ""
			for gd in seg["guarded"]:
				guard_ok = guard_ok and String(g.get_node(int(gd["id"])).type) == String(gd["type"])
			info.append("%d-%d 要 %d 落 %d（搜 %d / 战 %d / 他 %d，改战 %d 改他 %d，固定 %d，受保护 %d）" % [seg["from"], seg["to"], (seg["wanted"] as Array).size(), (seg["kinds"] as Array).size(),
				(seg["search"] as Array).size(), (seg["battle"] as Array).size(), (seg["other"] as Array).size(), (seg["from_battle"] as Array).size(), (seg["from_other"] as Array).size(), (seg["fixed"] as Array).size(), (seg["guarded"] as Array).size()])
		t.eq(M.read(g)["count"], got, "种子 %d：最终图材料点 %d 个 = 复演落下的（要 %d）：%s" % [sd, got, want, info])
		t.check(fixed_ok and guard_ok, "种子 %d：固定点不落材料，受保护类型不改" % sd)
		var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
		t.eq(M.read(back), M.read(g), "种子 %d：读回一致（产物是小数）" % sd)


static func _shape_with(gen: LatticeMapGenerator, cfg: HourglassMapConfig, segs: Array) -> LatticeShape:
	var s := gen.shape(cfg)
	var out: Array[Dictionary] = []
	for d in segs:
		out.append(d)
	s.segments = out
	return s


static func run_limited(t: TestCase) -> void:
	t.begin("MOD-332 · 受限分段：段首尾、只有产物、两轮改型、整段无余位、多种材料同抢、产物小数")
	var x := _gen(3)
	var gen: LatticeMapGenerator = x[0]
	var cfg: HourglassMapConfig = x[2]
	var pre: Dictionary = gen.pre
	var base := MapGraph.from_dict(pre)
	var rows := int(base.layout_meta.get("rows", 0))
	var mid := rows >> 1
	var one := M.replay(pre, gen.rng_before, _shape_with(gen, cfg, [{"from": mid, "to": mid, "produce": {"plant": 2}, "material_nodes": {}}]))
	var g1: MapGraph = one["graph"]
	var edge_ok := true
	for id in g1.node_ids():
		var r := int(g1.get_node(id).layout["row"])
		var has := g1.get_node(id).produce.has("plant")
		edge_ok = edge_ok and (has == (r == mid))
	t.check(edge_ok, "段首尾都是第 %d 层：只有这一层的点写了产物" % mid)
	t.eq([one["segments"][0]["why"], one["segments"][0]["kinds"]], ["produce_only", []], "只有产物无配额：不挑材料点")
	var pid: int = one["segments"][0]["nodes"][0]
	t.check(typeof(g1.get_node(pid).produce["plant"]) == TYPE_FLOAT and float(g1.get_node(pid).produce["plant"]) == 2.0, "整数倍率 2 存成小数 2.0")
	var probe := M.replay(pre, gen.rng_before, _shape_with(gen, cfg, [{"from": 1, "to": rows - 2, "produce": {}, "material_nodes": {"mine": 1}}]))
	var p0: Dictionary = probe["segments"][0]
	var need := (p0["search"] as Array).size() + (p0["battle"] as Array).size() + 1
	var two := M.replay(pre, gen.rng_before, _shape_with(gen, cfg, [{"from": 1, "to": rows - 2, "produce": {}, "material_nodes": {"mine": need}}]))
	var s2: Dictionary = two["segments"][0]
	t.eq([(s2["from_battle"] as Array).size(), (s2["battle"] as Array).size()], [(s2["battle"] as Array).size(), (s2["battle"] as Array).size()], "两轮改型：战斗点 %d 个全改" % (s2["battle"] as Array).size())
	t.check((s2["from_other"] as Array).size() >= 1, "两轮改型：再改其他可改型点 %d 个（%s）" % [(s2["from_other"] as Array).size(), s2["from_other"]])
	var huge := M.replay(pre, gen.rng_before, _shape_with(gen, cfg, [{"from": 1, "to": rows - 2, "produce": {}, "material_nodes": {"mine": 999}}]))
	var s3: Dictionary = huge["segments"][0]
	t.eq(int(s3["unplaced"]), 999 - (s3["kinds"] as Array).size(), "配额远超余位：没落 %d 个" % s3["unplaced"])
	var g3: MapGraph = huge["graph"]
	var guard_ok := true
	for gd in s3["guarded"]:
		guard_ok = guard_ok and String(g3.get_node(int(gd["id"])).type) == String(gd["type"])
	for id in s3["fixed"]:
		guard_ok = guard_ok and String(g3.get_node(int(id)).content.get("search_kind", "")) == ""
	t.check(guard_ok, "就算缺额，受保护类型（%d 个）与固定点（%d 个）也不动" % [(s3["guarded"] as Array).size(), (s3["fixed"] as Array).size()])
	var row0 := M.replay(pre, gen.rng_before, _shape_with(gen, cfg, [{"from": 0, "to": 0, "produce": {}, "material_nodes": {"mine": 2}}]))
	var s0: Dictionary = row0["segments"][0]
	t.check((s0["search"] as Array).is_empty() and (s0["battle"] as Array).is_empty() and (s0["other"] as Array).is_empty(), "第 0 层（出生点）整段无余位")
	t.eq([s0["unplaced"], s0["why"]], [2, "short"], "整段无余位：两个都没落，不补造节点")
	var mix := M.replay(pre, gen.rng_before, _shape_with(gen, cfg, [{"from": 1, "to": rows - 2, "produce": {}, "material_nodes": {"mine": 999, "grove": 999}}]))
	var sm: Dictionary = mix["segments"][0]
	var per := {}
	for k in sm["kinds"]:
		per[k["kind"]] = int(per.get(k["kind"], 0)) + 1
	t.check(per.has("mine") and per.has("grove"), "多种材料同抢：洗牌后两种都有落（%s），没落 %d" % [per, sm["unplaced"]])
	t.eq(JSON.stringify(pre), JSON.stringify(gen.pre), "复演不改传入的图")
