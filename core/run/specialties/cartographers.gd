## 地图协会 · 勘探员：最近的休息点、资源点、商店各在哪边，开局就都知道；走到一处就接着指下一处。
## 本局第一个普通搜索点多搜 [constant MORE] 次
extends SpecialtyEffect

const MORE := 1
const KINDS: Array[StringName] = [&"rest", &"resource", &"shop"]
## 多搜的是哪个点
const FIRST := "first_search"


func text_values() -> Dictionary:
	return {"more": MORE}


## 普通搜索点：不是资源点、没写死次数
static func is_plain_search(node: MapNode) -> bool:
	return node != null and NodeEvents.effective_type(node) == &"search" and not ResourceNodes.is_resource(node) and not node.content.has("search_max") and not PuzzleSpot.on(node)


func start(m: SpecialtySlot) -> String:
	_point(m)
	return ""


func on_moved(m: SpecialtySlot, _node: MapNode) -> void:
	_point(m)


## 指着的还没走到就更新步数；走到了、走不到了的，换成下一处
func _point(m: SpecialtySlot) -> void:
	var told := {}
	for h in SpecialtyRoute.still_ahead(m.run(), m.hints):
		told[StringName(String(h["kind"]))] = h
	m.hints.clear()
	for kind in KINDS:
		if told.has(kind):
			m.hints.append(told[kind])     # 只是步数变了，不算新指的
		else:
			SpecialtyRoute.point(m, SpecialtyRoute.find(m.run(), kind))
	m.updated.emit()


## 第一个普通搜索点记下来：再进同一个点还是多这一次，别的点照旧
func on_search(m: SpecialtySlot, node: MapNode, session: SearchSession) -> void:
	if not is_plain_search(node):
		return
	if not m.data.has(FIRST):
		m.data[FIRST] = node.id
	if int(m.data[FIRST]) == node.id:
		session.extra_searches += MORE
