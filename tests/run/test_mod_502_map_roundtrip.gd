extends RefCounted
## MOD-502：地图读回后节点内容、产物与布局的数值类型。宿主 to_dict → JSON → from_dict，对照独立账（expect）与差异分类（json / host）。

const K := preload("res://core/run/mod_502/mod502_keys.gd")
const P := preload("res://core/run/mod_502/mod502_probe.gd")


static func _node(content: Dictionary, produce: Dictionary = {}, layout: Dictionary = {}) -> MapNode:
	var n := MapNode.new()
	n.id = 7
	n.type = &"battle"
	n.danger = 2
	n.zone = 3
	n.tier = 4
	n.erosion_band = 1
	n.content_seed = 123456789
	n.state = MapNode.State.VISITED
	n.content = content
	n.produce = produce
	n.layout = layout
	return n


static func _paths(ds: Array, by: String) -> Array:
	return ds.filter(func(d: Dictionary) -> bool: return d.by == by).map(func(d: Dictionary) -> String: return d.path)


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: [1]}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 固定字段：访问状态、种子、危险档、侵蚀档两轮都保值保型
static func run_fields(t: TestCase) -> void:
	var n := _node({})
	var a := n.to_dict()
	var r1 := P.node_trip(a)
	var r2 := P.node_trip(r1)
	for k in ["id", "danger", "zone", "tier", "erosion_band", "content_seed", "state"]:
		t.eq([r1[k], typeof(r1[k]), r2[k]], [a[k], TYPE_INT, a[k]], "字段 %s 两轮保值、保整数" % k)
	t.eq([r1.type, typeof(r1.type)], ["battle", TYPE_STRING], "类型名读回仍是字符串")
	t.check(MapNode.from_dict(P.json_trip(a)).is_visited(), "访问状态读回仍是走过")
	t.check(not r1.has("produce") and not a.has("produce"), "空产物：写出与读回都不带该键")
	t.eq(P.diff(a, r1), [], "空内容：没有任何差异")
	var big := _node({})
	big.content_seed = (1 << 53) + 1
	var rb := P.node_trip(big.to_dict())
	t.eq(rb.content_seed, 1 << 53, "种子 2^53+1 读回成 2^53（JSON 精度）")
	t.eq(_paths(P.diff(big.to_dict(), rb), "json"), [".content_seed"], "差异记在 JSON 名下")


## 嵌套内容：整值浮点归整、非整浮点保留、数组、键
static func run_content(t: TestCase) -> void:
	var c := {"mult": 2.0, "rate": 0.5, "count": 3, "loot": [1, 2.0, 2.5, {"w": 4.0}], "deep": {"x": [[1.0]]}, "name": &"elite", "keyed": {3: 1}}
	var n := _node(c)
	var a := n.to_dict()
	var r := P.node_trip(a)
	t.eq(r.content, P.expect(a.content), "读回内容与独立账预期逐值一致")
	t.eq([typeof(r.content.mult), r.content.mult], [TYPE_INT, 2], "整值浮点 2.0 读回成整数 2")
	t.eq([typeof(r.content.rate), r.content.rate], [TYPE_FLOAT, 0.5], "非整浮点 0.5 保留浮点")
	t.eq([typeof(r.content.count), r.content.count], [TYPE_INT, 3], "整数经 JSON 成浮点又归回整数")
	t.eq(r.content.loot.map(func(x: Variant) -> int: return typeof(x)), [TYPE_INT, TYPE_INT, TYPE_FLOAT, TYPE_DICTIONARY], "数组里逐个归整")
	t.eq([typeof(r.content.loot[3].w), typeof(r.content.deep.x[0][0])], [TYPE_INT, TYPE_INT], "嵌套字典、嵌套数组同样归整")
	t.eq(r.content.keyed.keys(), ["3"], "整数键读回成字符串（归整只管值不管键）")
	var ds := P.diff(a.content, r.content)
	t.eq(_paths(ds, "host"), [".mult", ".loot[1]", ".loot[3].w", ".deep.x[0][0]"], "宿主转换：整值浮点归整")
	t.eq(_paths(ds, "json"), [".name", ".keyed.3<key>"], "JSON 本身：名字型成字符串、整数键变字符串")
	var r2 := P.node_trip(r)
	t.eq(P.diff(r, r2), [], "第二轮与第一轮完全一致")


## 归整边界：9e15 上下、负数、负零、大整数
static func run_bounds(t: TestCase) -> void:
	var c := {"under": 8999999999999998.0, "at": 9.0e15, "over": 1.0e16, "neg": -4.0, "negz": -0.0, "ibig": 10000000000000000, "half": 0.5e-3}
	var r := P.node_trip(_node(c).to_dict())
	t.eq(r.content, P.expect(c), "边界值与独立账一致")
	t.eq([typeof(r.content.under), typeof(r.content.at), typeof(r.content.over)], [TYPE_INT, TYPE_FLOAT, TYPE_FLOAT], "小于 9e15 归整，恰好 9e15 与以上保留浮点")
	t.eq([r.content.neg, typeof(r.content.neg), typeof(r.content.negz)], [-4, TYPE_INT, TYPE_INT], "负整值与负零都归成整数")
	t.eq([typeof(r.content.ibig), r.content.ibig], [TYPE_FLOAT, 1.0e16], "整数 1e16 读回成浮点（超上界不归）")
	var ds := P.diff(c, r.content)
	t.eq(_paths(ds, "host"), [".under", ".neg", ".negz", ".ibig"], "宿主：归整三处 + 大整数没归回")
	t.eq(_paths(ds, "json"), [], "这些值 JSON 本身不丢值")


## 产物：一律浮点，键成字符串；非数值、非字典；布局照内容归整
static func run_produce(t: TestCase) -> void:
	var n := _node({}, {"ore": 1.5, "herb": 2.0, "wood": 1}, {"ring": 2.0, "slot": 3, "arc": 0.25})
	var a := n.to_dict()
	var back := MapNode.from_dict(P.json_trip(a))
	t.eq(back.produce, {"ore": 1.5, "herb": 2.0, "wood": 1.0}, "产物值一律浮点")
	t.eq(back.produce.values().map(func(x: Variant) -> int: return typeof(x)), [TYPE_FLOAT, TYPE_FLOAT, TYPE_FLOAT], "整值倍率 2.0 不归整（与内容相反）")
	t.eq(_paths(P.diff(a.produce, back.produce), "host"), [".wood"], "宿主：写入时的整数 1 读回成浮点")
	t.eq([back.layout, typeof(back.layout.ring)], [{"ring": 2, "slot": 3, "arc": 0.25}, TYPE_INT], "布局照内容规则归整")
	var odd := MapNode.from_dict({"id": 1, "produce": {"a": "x", "b": "2.5", "c": true}})
	t.eq(odd.produce, {"a": 0.0, "b": 2.5, "c": 1.0}, "非数值倍率：文字按数字解析、解析不了成 0、布尔成 1（空值见独立进程：读档中断）")
	t.eq(MapNode.from_dict({"id": 1, "produce": [1, 2]}).produce, {}, "产物不是字典：整份丢弃")


## 旧档缺项：只给 id
static func run_legacy(t: TestCase) -> void:
	var n := MapNode.from_dict({"id": 5})
	t.eq([n.type, n.danger, n.zone, n.tier, n.erosion_band, n.content_seed, n.state, n.content, n.layout, n.produce],
		[&"", 0, 0, 0, 0, 0, MapNode.State.UNVISITED, {}, {}, {}], "缺项全取默认")
	var f := MapNode.from_dict({"id": 6.0, "danger": 1.9, "state": 1.0, "tier": "2"})
	t.eq([f.id, f.danger, f.state, f.tier], [6, 1, 1, 2], "旧档浮点或文字的整数字段：截断取整（1.9 → 1），文字按数字解析")


## 副本独立：改读回的副本不动原图；改写出的字典不动原节点
static func run_independent(t: TestCase) -> void:
	var src := {"id": 1, "content": {"loot": [1, {"w": 2}]}, "layout": {"a": [1]}, "produce": {"ore": 1.5}}
	var n := MapNode.from_dict(src)
	n.content.loot[1].w = 99
	n.layout.a.append(2)
	n.produce.ore = 9.0
	t.eq(src, {"id": 1, "content": {"loot": [1, {"w": 2}]}, "layout": {"a": [1]}, "produce": {"ore": 1.5}}, "改读回节点不动源字典")
	var d := n.to_dict()
	d.content.loot[1].w = -1
	d.produce.ore = -1.0
	t.eq([n.content.loot[1].w, n.produce.ore], [99, 9.0], "改写出字典不动节点")


## 真实环图：两轮一致，差异只来自整值浮点与产物
static func run_real(t: TestCase) -> void:
	var r := P.real_graph(3)
	t.check(r.nodes > 20 and r.edges > 20, "真实环图 %d 点 %d 路" % [r.nodes, r.edges])
	t.check(r.stable, "真实图第二轮与第一轮序列化一致")
	t.eq(r.diffs.filter(func(d: Dictionary) -> bool: return d.by == "json"), [], "真实图没有 JSON 丢值")
	t.eq((r.g1 as MapGraph).edges.size(), r.edges, "读回路数一致")
	var g: MapGraph = r.graph
	var g1: MapGraph = r.g1
	var same := true
	for id in g.node_ids():
		same = same and P.expect(g.get_node(id).content) == g1.get_node(id).content
	t.check(same, "真实图每个点的内容与独立账预期一致（%d 处宿主类型变化）" % r.diffs.size())
