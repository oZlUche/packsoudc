## MOD-621：环图补位时复用超距点的可达范围 —— 复用与原补位照抄逐轮等价、与原入口成图一致；签名、方向、作废、跨次隔离
extends RefCounted

const S := preload("res://core/run/mod_621/mod621_survey.gd")
const Typer := preload("res://core/run/mod_621/mod621_typer.gd")


## 自由模式中型几根：照抄与复用逐轮等价，复用与原入口成图、次数、累计一致
static func run_medium_equiv(t) -> void:
	var cfg := S.config("medium")
	for s in [5301, 5302, 5303]:
		var a := S.run(cfg, s, false, true)
		var b := S.run(cfg, s, true, true)
		t.eq(S.first_diff(a, b), "", "medium %d 照抄与复用逐轮等价" % s)
		t.eq(S.diff_original(S.original(cfg, s), b), "", "medium %d 复用与原入口一致" % s)
		t.check(String(b.dict) != "", "medium %d 成图" % s)


## 大型：有重试、有「无候选」，复用真的命中；每次补位从空表开始（首轮必有未命中），表内条目不超过未命中
static func run_large_retry_and_none(t) -> void:
	var cfg := S.config("large")
	var a := S.run(cfg, 9110, false, true)
	var b := S.run(cfg, 9110, true, true)
	t.eq(S.first_diff(a, b), "", "large 9110 逐轮等价")
	t.eq(S.diff_original(S.original(cfg, 9110), b), "", "large 9110 与原入口一致")
	t.check(int(b.attempts_used) > 1, "large 9110 用了重试（%d 次）" % int(b.attempts_used))
	var none := 0
	for key in S.finals_of(b):
		if String(key).ends_with("无候选"):
			none += 1
	t.check(none > 0, "large 9110 有补位以无候选结束")
	var c := S.run(cfg, 9101, true, true)
	t.check(int(c.stats.hits) > 0, "large 9101 复用命中 %d 次" % int(c.stats.hits))
	for ty in b.typers:
		var m: Mod621Typer = ty
		if m.rounds.is_empty():
			continue
		t.check(m.misses > 0, "每次补位都从空表开始")
		t.check(m.peak <= m.misses, "表内最多条目不超过未命中")
		t.eq(m.invalidations, 0, "生成器正常流程里补位期间拓扑不变，不作废")


## 单向、补位中删边、补位中就地翻转方向：照抄与复用等价；后两种真的触发作废
static func run_topology_samples(t) -> void:
	var cfg := S.config("large")
	var kinds := {"单向": S.one_way_hooks(5), "删边": S.topology_hooks(1, false), "翻转": S.topology_hooks(1, true)}
	for name in kinds:
		var a := S.run(cfg, 9101, false, true, kinds[name])
		var b := S.run(cfg, 9101, true, true, kinds[name])
		t.eq(S.first_diff(a, b), "", "%s：照抄与复用逐轮等价" % name)
		if name != "单向":
			t.check(int(b.stats.invalidations) > 0, "%s：签名发现变动并作废（%d 次）" % [name, int(b.stats.invalidations)])


## 签名：改类型不变；就地改单向、删边会变；方向：顺着单向边走不回来
static func run_signature_and_direction(t) -> void:
	var g := MapGraph.new()
	for id in [1, 2, 3]:
		var n := MapNode.new()
		n.id = id
		g.add_node(n)
	var e := g.connect_nodes(1, 2)
	g.connect_nodes(2, 3)
	var s0 := Typer.signature(g)
	g.get_node(2).type = &"rest"
	t.eq(Typer.signature(g), s0, "改类型不进签名")
	e.directed = true
	t.check(Typer.signature(g) != s0, "就地改单向（版本号不变）签名会变")
	t.eq(g.version, int(s0[1]), "就地改单向版本号确实没变")
	var s1 := Typer.signature(g)
	g.remove_edge(e)
	t.check(Typer.signature(g) != s1, "删边签名会变")
	g.add_edge(e)
	t.check(MapNavigator.within_steps(g, 1, 2).has(3), "顺着单向边从 1 能到 3")
	t.check(not MapNavigator.within_steps(g, 2, 2).has(1), "逆着单向边从 2 到不了 1")
