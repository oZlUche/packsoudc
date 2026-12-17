## 嵌入子窗的「设计尺寸排版、按可用空间整体缩小」（QA-Trial-Viewport P2）：
## 不用子窗自带的内容缩放（嵌入窗下点击按缩放算、画面却按原尺寸画再被窗框裁掉），
## 改成整块面板按设计尺寸排版、面板自己带缩放倍率，画面和点击走同一套变换。
class_name WindowFit
extends RefCounted

## 屏幕留边：窗最多占可用区的这一成
const MARGIN := 0.94


## 按 [param design] 排 [param content]（窗的唯一面板），缩到装得进宿主可见区，再居中弹出 [param w]。返回倍率（≤ 1）
static func popup(w: Window, design: Vector2i, content: Control) -> float:
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var available := Vector2(w.get_parent().get_viewport().get_visible_rect().size)
	var k := minf(1.0, minf(available.x / design.x, available.y / design.y) * MARGIN)
	var px := Vector2i((Vector2(design) * k).floor())
	k = minf(float(px.x) / design.x, float(px.y) / design.y)
	content.set_anchors_preset(Control.PRESET_TOP_LEFT)
	content.position = Vector2.ZERO
	content.size = Vector2(design)
	content.scale = Vector2.ONE * k
	w.popup_centered(px)
	return k
