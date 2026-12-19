## MOD-611：地图视图的独立副本（只在本卡的测试与工具里用，不接进游戏）。[member record] 选在哪里记「上次的有效尺寸」：
##   宿主  = 照原样（只在 resized 里记）
##   开图记 = 开图的每个完成路径（摆出生点 / 对准当前点；尺寸到位当场开图，或等第一次 resized 再开）末尾记下此刻的有效尺寸
##   就绪记 = 只在 _ready 里记一次
class_name Mod611View
extends MapView

var record := "宿主"
## 每次开图完成时记的尺寸（看路径用）：[[路径, 尺寸]]
var opened: Array = []


func _ready() -> void:
	super._ready()
	if record == "就绪记" and size.x > 0.0 and size.y > 0.0:
		_last_size = size


func _apply_open() -> void:
	var path := "出生点取景" if not _open_spawns.is_empty() else "对准当前点"
	super._apply_open()
	opened.append([path, size])
	if record == "开图记" and size.x > 0.0 and size.y > 0.0:
		_last_size = size
