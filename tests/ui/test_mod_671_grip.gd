extends RefCounted

const Model = preload("res://core/run/mod_671/grip_plan.gd")

const SIZE := Vector2i(8, 7)
const GRID_POS := Vector2(600, 80)
const GRID_PX := 40.0
const SOURCE_PX := 60.0
const LAYER_POS := Vector2(10, 20)
const SWORD: Array = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]
const JADE_L: Array = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]

# 统一调用入口
static func _p(raw: Array, initial: int, grab: Vector2i, steps: Array, mouse: Vector2, on_grid: bool = true) -> Dictionary:
	return Model.plan(raw, initial, grab, steps, mouse, LAYER_POS, SOURCE_PX, GRID_POS, GRID_PX, SIZE, on_grid)

# 逐元素比较，避免类型化数组比较差异
static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i] != b[i]:
			return false
	return true

static func run_grip(t: TestCase) -> void:
	t.begin("MOD-671 抓点规划回归")
	var raw_copy: Array = SWORD.duplicate()
	var steps_in: Array = [1, -1]
	var steps_copy: Array = steps_in.duplicate()
	# 首格抓取：x759 落在第 3 列，y220 落在第 3 行
	var a := _p(SWORD, 0, Vector2i(0, 0), [], Vector2(759, 220))
	t.check(a["origin"] == Vector2i(3, 3) and a["valid"], "首格抓取原点应为 (3,3) 且合法")
	t.check(_same(a["cells"], [Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5)]), "首格抓取绝对格错误")
	t.check(a["anchor"] == Vector2(710, 180) and a["px"] == GRID_PX, "首格锚点应为 (710,180)，像素 40")
	# x761 越过 760 边界进入第 4 列
	var b := _p(SWORD, 0, Vector2i(0, 0), [], Vector2(761, 220))
	t.check(b["origin"] == Vector2i(4, 3) and b["anchor"] == Vector2(750, 180), "x761 应进入第 4 列")
	var m := _p(SWORD, 0, Vector2i(0, 0), [], Vector2(762, 220))
	t.check(m["origin"] == b["origin"], "x762 微移应与 x761 同列")
	# 远端占用格抓取
	var f := _p(SWORD, 0, Vector2i(0, 2), [], Vector2(761, 220))
	t.check(f["origin"] == Vector2i(4, 1), "远端抓点原点应为 (4,1)")
	t.check(_same(f["cells"], [Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3)]), "远端抓点绝对格错误")
	# 非零初始旋转：横向剑，抓 (2,0)
	var r := _p(SWORD, 1, Vector2i(2, 0), [], Vector2(761, 220))
	t.check(r["rot"] == 1 and r["origin"] == Vector2i(2, 3), "初始旋转 1 原点应为 (2,3)")
	t.check(_same(r["cells"], [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)]), "横向剑绝对格应排序")
	t.check(_p(SWORD, 5, Vector2i.ZERO, [], Vector2(761, 220))["rot"] == 1, "初始旋转 5 应取模为 1")
	t.check(_p(SWORD, -1, Vector2i.ZERO, [], Vector2(761, 220))["rot"] == 3, "初始旋转 -1 应取模为 3")
	# 顺/逆时针四步与往返：被夹取的抓点不可恢复
	var cw := _p(SWORD, 0, Vector2i(0, 2), [1, 1, 1, 1], Vector2(761, 220))
	t.check(cw["rot"] == 0 and cw["grip"] == Vector2i(0, 0), "顺时针四步应丢失抓点 (0,2)")
	var ccw := _p(SWORD, 0, Vector2i(0, 2), [-1, -1, -1, -1], Vector2(761, 220))
	t.check(ccw["rot"] == 0 and ccw["grip"] == Vector2i(0, 0), "逆时针四步应丢失抓点 (0,2)")
	var back := _p(SWORD, 0, Vector2i(0, 2), steps_in, Vector2(761, 220))
	t.check(back["rot"] == 0 and back["grip"] == Vector2i(0, 0), "往返旋转后抓点应保持夹取值")
	t.check(_same(back["cells"], [Vector2i(4, 3), Vector2i(4, 4), Vector2i(4, 5)]), "往返后绝对格错误")
	# L 形抓 (1,1) 顺时针后成为空洞
	var l := _p(JADE_L, 0, Vector2i(1, 1), [1], Vector2(761, 220))
	t.check(l["grip"] == Vector2i(1, 1) and l["origin"] == Vector2i(3, 2), "L 形抓点保持 (1,1)，原点 (3,2)")
	t.check(_same(l["cells"], [Vector2i(3, 2), Vector2i(3, 3), Vector2i(4, 2)]), "L 形旋转后绝对格错误")
	t.check(not (l["cells"] as Array).has(Vector2i(4, 3)), "鼠标所在格应为空洞")
	# 鼠标在棋盘内但原点为负，不夹取
	var n := _p(SWORD, 0, Vector2i(0, 2), [], Vector2(610, 90))
	t.check(n["origin"] == Vector2i(0, -2) and not n["valid"], "负原点应保留且不合法")
	t.check(n["anchor"] == Vector2(590, -20), "负原点锚点应为 (590,-20)")
	# 下方溢出
	var h := _p(SWORD, 0, Vector2i(0, 0), [], Vector2(910, 350))
	t.check(h["origin"] == Vector2i(7, 6) and not h["valid"], "下方溢出应不合法")
	t.check(_same(h["cells"], [Vector2i(7, 6), Vector2i(7, 7), Vector2i(7, 8)]), "溢出绝对格错误")
	# 离开网格：自由锚点
	var o := _p(SWORD, 0, Vector2i(0, 2), [], Vector2(1200, 650), false)
	t.check(o["anchor"] == Vector2(1160, 480) and o["px"] == SOURCE_PX, "离网锚点应为 (1160,480)，像素 60")
	t.check(not o["valid"] and (o["cells"] as Array).is_empty(), "离网应无格且不合法")
	# 输入不被修改
	t.check(_same(SWORD, raw_copy) and _same(steps_in, steps_copy), "原始形状与步骤不应被修改")
