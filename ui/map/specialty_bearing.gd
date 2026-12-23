## FACTION-01：指过的路写成方位（八方）。数据层只给起点和终点的点号，点画在哪儿问地图（[method MapView.positions]）
class_name SpecialtyBearing
extends RefCounted


## [param screen] = 带 `map_view()` 的地图屏；问不到位置返回空串
static func text(screen: Object, hint: Dictionary) -> String:
	var view: MapView = screen.call(&"map_view") if screen != null and screen.has_method(&"map_view") else null
	return of(view.positions(), hint) if view != null else ""


static func of(positions: Dictionary, hint: Dictionary) -> String:
	var a := int(hint.get("from", -1))
	var b := int(hint.get("to", -1))
	if not positions.has(a) or not positions.has(b):
		return ""
	var d: Vector2 = positions[b] - positions[a]
	return "" if d.is_zero_approx() else UiText.t("spec.dir_%d" % posmod(roundi(d.angle() / (PI / 4.0)), 8))
