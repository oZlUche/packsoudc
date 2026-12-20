## MOD-635 独立绘制副本：地图视图子类，只换危险区的形状来源（[Mod635Zones]），缓存键、绘制入口、别的一概照原样。
## 只给工具与测试用，不接正式入口。
class_name Mod635View
extends MapView


func _zones(pos: Dictionary, rect: Rect2) -> Array[Dictionary]:
	var key := [graph, graph.version, zoom, pan, rect, size]
	if key != _zone_key:
		_zone_cache = Mod635Zones.build_canvas(DangerZones, graph, pos, zoom, pan, NODE_RADIUS)
		_zone_key = key
	return _zone_cache
