## 结算屏见识段的分数尺（作者 2026-12-03 选 C）：一根横尺量这一局的总分，见识的几档刻成菱形 ——
## 到了的填红，没到的空心；档位的分数刻在菱形下面。尺的右端是最高一档，超过也只画满
class_name ResultScoreRule
extends Control

const BAR_Y := 10.0
const BAR_W := 6.0
const PIP := 7.0
const NUM_PX := 14
const TRACK := Color(0.41, 0.40, 0.37, 0.45)
const PIP_OFF := Color("efe6d0")

var score: int = 0
var gates: Array[int] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 36)


func setup(s: int, ladder: Array) -> void:
	score = s
	gates.clear()
	for g in ladder:
		gates.append(int(g))
	queue_redraw()


## 到了几档（测试读）
func reached() -> int:
	return gates.filter(func(g: int) -> bool: return score >= g).size()


func _draw() -> void:
	if gates.is_empty():
		return
	var w := size.x
	var top := float(gates.max())
	draw_line(Vector2(0, BAR_Y), Vector2(w, BAR_Y), TRACK, BAR_W)
	draw_line(Vector2(0, BAR_Y), Vector2(w * clampf(score / top, 0.0, 1.0), BAR_Y), LedgerView.INK_TOTAL, BAR_W)
	var font := UiPalette.cjk_font()     # 和账单同款
	for g in gates:
		var x := clampf(w * g / top, PIP, w - PIP)
		var on := score >= g
		var pts := PackedVector2Array([Vector2(x, BAR_Y - PIP - 1), Vector2(x + PIP, BAR_Y), Vector2(x, BAR_Y + PIP + 1), Vector2(x - PIP, BAR_Y)])
		draw_colored_polygon(pts, LedgerView.INK_TOTAL if on else PIP_OFF)
		draw_polyline(pts + PackedVector2Array([pts[0]]), LedgerView.INK_LABEL, 1.5, true)
		if font != null:
			var s := str(g)
			var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, NUM_PX).x
			draw_string(font, Vector2(clampf(x - sw * 0.5, 0.0, w - sw), BAR_Y + 26), s, HORIZONTAL_ALIGNMENT_LEFT, -1, NUM_PX,
				LedgerView.INK_LABEL if on else LedgerView.INK_DIM)
