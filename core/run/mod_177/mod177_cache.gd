## MOD-177：视图缓存。每次取都按当下输入算戳，戳变了（语言、档位、内容源、信仰页资格、事实、展示许可）就重建，
## 不沿用旧档的可见结果。
class_name Mod177Cache
extends RefCounted

var view := {}
var builds := 0


func get_view(inp: Dictionary) -> Dictionary:
	var s := Mod177View.stamp(inp)
	if view.is_empty() or String(view.get("stamp", "")) != s:
		view = Mod177View.build(inp)
		builds += 1
	return view


func book_of(flow: GameFlow) -> Encyclopedia:
	return get_view(Mod177View.inputs_of(flow)).get("book", null)
