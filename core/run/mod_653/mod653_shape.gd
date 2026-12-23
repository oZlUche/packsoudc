## MOD-653：顶栏「看得见的那一块」—— 只认真正画出来的部分，不认透明的宿主与栏框。
## 全用栏的本地坐标（设计像素）：横栏石面（整宽 × 石面高）、日晷底座（按图的不透明度，下半圆挂在栏下）、两头圆钮、
## 栏这一条里的读数与经验条（各自的包围盒）。核心层不认界面类名：数据由调用方从真实顶栏量好交进来（见 tools/mod_653_bar.gd）
class_name Mod653Shape
extends RefCounted

const BAND := "栏面"
const DIAL := "日晷底座"
const ENDS := "两端圆钮"
const PART := "栏里读数"
const XP := "经验条"
## 不透明度到多少算画出来了
const ALPHA := 0.5

## 栏宽、石面高（栏坐标）
var width := 0.0
var band_h := 0.0
## 日晷底座画在哪（栏坐标）、图（原尺寸，按 rect 缩放取样）
var dial_rect := Rect2()
var dial_mask: Image = null
## [[名字, Rect2（栏坐标）]...]：两头圆钮、栏里的读数、经验条
var boxes: Array = []


## 栏坐标 [param p] 压着哪一块（"" = 没压着看得见的部分）
func part_at(p: Vector2) -> String:
	for b in boxes:
		if (b[1] as Rect2).has_point(p):
			return String(b[0])
	if p.x >= 0.0 and p.x < width and p.y >= 0.0 and p.y < band_h:
		return BAND
	if dial_mask != null and dial_rect.has_point(p):
		var u := (p - dial_rect.position) / dial_rect.size
		var px := Vector2i(clampi(int(u.x * dial_mask.get_width()), 0, dial_mask.get_width() - 1), clampi(int(u.y * dial_mask.get_height()), 0, dial_mask.get_height() - 1))
		if dial_mask.get_pixelv(px).a >= ALPHA:
			return DIAL
	return ""


## 看得见的部分最低到哪（栏坐标）：石面下沿、日晷底座不透明处的最低行、各块的下沿取大
func bottom() -> float:
	var y := band_h
	for b in boxes:
		y = maxf(y, (b[1] as Rect2).end.y)
	if dial_mask != null:
		for row in range(dial_mask.get_height() - 1, -1, -1):
			var hit := false
			for col in dial_mask.get_width():
				if dial_mask.get_pixel(col, row).a >= ALPHA:
					hit = true
					break
			if hit:
				y = maxf(y, dial_rect.position.y + (row + 1) * dial_rect.size.y / dial_mask.get_height())
				break
	return y


func to_dict() -> Dictionary:
	return {"width": width, "band_h": band_h, "dial_rect": dial_rect, "boxes": boxes.duplicate(true)}
