## MOD-591：照绘制规则自己算一点上应该看见的颜色（底色上逐块叠：底色填充、内圈再叠一层），
## 再拿真实渲染出来的像素比：一致 / 边缘抗锯齿 / 被图标遮挡 / 整片错色。常量全从注入的绘制脚本读。
class_name Mod591Colors
extends RefCounted

## 通道差（0～255）不超过这么多算一致
const SAME := 6
## 离区块外缘这么近（屏幕像素）算边缘：虚线宽 2.6、抗锯齿各一像素，再留点抖动
const EDGE_BAND := 4.0
## 图标外沿再让这么多（选中圈、外圈）
const ICON_PAD := 12.0


## 一块区块画出来的底色与内圈色（含深浅底图的提亮）：→ [填充色（带透明度）, 内圈色（带透明度）]
static func layer(zs, level: int, light: bool, fade: float = 1.0) -> Array:
	var k: Dictionary = zs.get_script_constant_map()
	var mid := level < 2
	var f := (float(k["MID_FACTOR"]) if mid else 1.0) * fade
	var tint: Color = k["TINT_MID"] if mid else k["TINT_HIGH"]
	if not light:
		tint = tint.lightened(float(k["DARK_TINT_LIFT"]))
	return [Color(tint, float(k["FILL_ALPHA"]) * f), Color(tint, float(k["INNER_ALPHA"]) * f)]


## [param cover] = Mod591Shapes.cover 的结果（按画的先后）；[param reverse] 为真时反过来叠
static func expect(zs, bg: Color, cover: Array, light: bool, reverse := false) -> Color:
	var c := Color(bg, 1.0)
	var list := cover.duplicate()
	if reverse:
		list.reverse()
	for x in list:
		var l := layer(zs, int(x[1]), light)
		if bool(x[3]):
			c = blend(c, l[0])
		if bool(x[2]):
			c = blend(c, l[1])
	return c


static func blend(under: Color, over: Color) -> Color:
	return Color(under.r + (over.r - under.r) * over.a, under.g + (over.g - under.g) * over.a,
		under.b + (over.b - under.b) * over.a, 1.0)


static func diff(a: Color, b: Color) -> int:
	return roundi(maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) * 255.0)


## 一个取样点的判定。[param icon] = 这点在某个节点图标范围里；[param edge] = 离区块外缘的距离；[param road] = 压在路上
static func judge(want: Color, got: Color, icon: bool, edge: float, road := false) -> String:
	if diff(want, got) <= SAME:
		return "一致"
	if icon:
		return "被图标遮挡"
	if road:
		return "被路线遮挡"
	if edge <= EDGE_BAND:
		return "边缘抗锯齿"
	return "整片错色"


## 颜色写成 #rrggbb
static func hex(c: Color) -> String:
	return "#" + c.to_html(false)
