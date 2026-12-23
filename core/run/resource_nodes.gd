## 456（作者 12-05）：矿脉 / 林地 / 遗骸 / 符文堆合成一种「资源点」—— 进去以后玩家选这一次搜哪一种，搜完可以换一种再搜。
##
## 生成照旧：生成器按章节配置放材料点（`content.search_kind` = 原来那一种），414 掷完稀有名额后，开局由 [method unify] 给每个材料点写
## `content.resource_kinds`：这张图上有的常见种类全给（作者 12-05 卡片 A），掷中名额的符文堆另多一项符文。
## 选了哪一种记在 `content.search_pick`，搜索会话按它的标签抽（[method kind_of]）。老局内存档没有 `resource_kinds`：只给原来那一种
class_name ResourceNodes
extends RefCounted

const KEY := "resource_kinds"
## 种类的先后（选项、浮窗都按这个排）
const ORDER: Array[String] = ["mine", "grove", "remains", "runes"]
const PICK := "search_pick"
## MAP05-A：这个资源点不许搜的种类（生成器按段写，例如冰岸没有林地）；它自己那一种不受影响
const EXCLUDE := "no_kinds"


## 开局：给图上每个材料点写能搜的种类（按 [constant ORDER] 排）
static func unify(graph: MapGraph, rules: NodeRules) -> void:
	if graph == null or rules == null or rules.search_kinds.is_empty():
		return
	var rare := RareNodes.rare_kinds(rules)
	var common := {}
	for id in graph.node_ids():
		var k := String(graph.get_node(id).content.get("search_kind", ""))
		if k != "" and rules.search_kinds.has(k) and not rare.has(k):
			common[k] = true
	for id in graph.node_ids():
		var n := graph.get_node(id)
		var own := String(n.content.get("search_kind", ""))
		if own == "" or not rules.search_kinds.has(own):
			continue
		var want := common.duplicate()
		for k in n.content.get(EXCLUDE, []):
			want.erase(String(k))
		want[own] = true
		n.content[KEY] = ordered(want.keys())


## 按 [constant ORDER] 排好的种类 id
static func ordered(kinds: Array) -> Array:
	var out: Array = []
	for k in ORDER:
		if kinds.has(k):
			out.append(k)
	for k in kinds:
		if not out.has(String(k)):
			out.append(String(k))
	return out


## 是不是资源点（材料点）
static func is_resource(node: MapNode) -> bool:
	return node != null and node.type == &"search" and String(node.content.get("search_kind", "")) != ""


## 这个资源点能搜哪几种；老存档 = 只有原来那一种；不是资源点 = 空
static func kinds_of(node: MapNode) -> Array:
	if not is_resource(node):
		return []
	var list = node.content.get(KEY, null)
	if list is Array and not (list as Array).is_empty():
		return (list as Array).map(func(k) -> String: return String(k))
	return [String(node.content["search_kind"])]


## 这一次按哪一种搜：选过的（还在能搜的里面）优先，没选过 = 第一种
static func kind_of(node: MapNode) -> String:
	var kinds := kinds_of(node)
	if kinds.is_empty():
		return ""
	var pick := String(node.content.get(PICK, ""))
	return pick if kinds.has(pick) else String(kinds[0])


## 能不能搜 [param kind]
static func offers(node: MapNode, kind: String) -> bool:
	return kinds_of(node).has(kind)
