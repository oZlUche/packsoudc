extends RefCounted

const Observation := preload("res://core/run/roles/scholar_observation.gd")
const FINISHED := {"encounter": {}}


static func run_observation(t: TestCase) -> void:
	t.begin("学者调查 · 同图两个普通搜索点只结算一次")
	var map := MapGraph.new()
	var a := _site(map, 1)
	var b := _site(map, 2)
	var c := _site(map, 3)
	t.eq(Observation.record(map, a, FINISHED), 0, "打开未搜索不记")
	a.searches_done = 1
	t.eq(Observation.record(map, a, {"encounter": {"id": "enemy"}}), 0, "遭遇打断不记")
	a.detached = true
	t.eq(Observation.record(map, a, FINISHED), 0, "发掘不记")
	a.detached = false
	a.only_tags = ["ore"]
	t.eq(Observation.record(map, a, FINISHED), 0, "专搜不记")
	a.only_tags = []
	a.kind = SearchSession.KIND_CHEST
	t.eq(Observation.record(map, a, FINISHED), 0, "宝箱不记")
	a.kind = SearchSession.KIND_SEARCH
	t.check(not map.layout_meta.has(Observation.KEY), "拒绝路径没有留下记录")
	t.eq(Observation.record(map, a, FINISHED), 0, "第一次不发经验")
	t.eq(map.layout_meta[Observation.KEY], [1], "记录真实节点")
	t.eq(Observation.record(map, a, FINISHED), 0, "重搜不发经验")
	t.eq(map.layout_meta[Observation.KEY], [1], "重搜不加进度")
	b.searches_done = 1
	var another_map := MapGraph.new()
	_site(another_map, 2)
	t.eq(Observation.record(another_map, b, FINISHED), 0, "节点编号相同不跨图记")
	t.eq(Observation.record(map, b, FINISHED), 10, "第二个地点发一次经验")
	c.searches_done = 1
	t.eq(Observation.record(map, b, FINISHED), 0, "重复结算不给经验")
	t.eq(Observation.record(map, c, FINISHED), 0, "第三个地点不给经验")
	t.eq(map.layout_meta[Observation.KEY], [1, 2], "保存完成标记供已有存档流程使用")
	var restored := MapGraph.from_dict(JSON.parse_string(JSON.stringify(map.to_dict())))
	var restored_site := SearchSession.new(restored.get_node(3), null, null, null)
	t.eq(restored.layout_meta[Observation.KEY], [1, 2], "地图序列化保存进度")
	restored_site.searches_done = 1
	t.eq(Observation.record(restored, restored_site, FINISHED), 0, "读回后保持已结算")


static func _site(map: MapGraph, id: int) -> SearchSession:
	var node := MapNode.new()
	node.id = id
	node.type = &"search"
	map.add_node(node)
	return SearchSession.new(node, null, null, null)
