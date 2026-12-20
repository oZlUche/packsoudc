extends RefCounted

const Model = preload("res://core/run/mod_670/box_plan.gd")
const S := Vector2i(8, 6)
const PX := 60.0

# 测试物品：L 形 uid9（(2,1) 为空洞）、竖条 uid3、单格 uid5，另有重叠的背包与保留物品
static func _items() -> Array:
	return [
		{"uid": 9, "cells": [Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]},
		{"uid": 3, "cells": [Vector2i(4, 1), Vector2i(4, 2)]},
		{"uid": 5, "cells": [Vector2i(5, 4)]},
		{"uid": 7, "bag": true, "cells": [Vector2i(1, 1), Vector2i(2, 1)]},
		{"uid": 8, "kept": true, "cells": [Vector2i(4, 1), Vector2i(5, 4)]},
	]

static func _p(items: Array, start: Vector2, moves: Array, finish: Vector2, sale: bool = false, prior: Array = []) -> Dictionary:
	return Model.plan(S, PX, items, start, moves, finish, sale, prior)

static func run_box(t: TestCase) -> void:
	t.begin("MOD-670 框选规划回归")
	var items := _items()
	var items_copy := items.duplicate(true)
	var st := Vector2(56, 90)
	# 阈值：+5 未激活，+6 激活；+7 后折回 61，终点格 (1,1)
	var r := _p(items, st, [Vector2(61, 90)], Vector2(61, 90))
	t.check(not r["active"], "移动 5 像素不应激活")
	t.check(r["hits"] == [9] and r["final"] == [], "未激活时仅几何命中 [9]，结果为空")
	t.check(_p(items, st, [Vector2(62, 90)], Vector2(62, 90))["active"], "恰好 6 像素应激活")
	t.check(_p(items, st, [Vector2(63, 90)], Vector2(63, 90))["active"], "7 像素应激活")
	r = _p(items, st, [Vector2(63, 90), Vector2(61, 90)], Vector2(61, 90))
	t.check(r["active"], "折回到 5 像素仍激活")
	t.check(r["rect"] == Rect2i(0, 1, 2, 1), "跨越 x60 后折回 61，矩形应为 (0,1) 宽 2 高 1")
	t.check(r["final"] == [9], "激活后结果为 [9]，背包被排除")
	# 仅松手点远离不计
	r = _p(items, st, [], Vector2(300, 300))
	t.check(not r["active"] and r["final"] == [], "只有松手点远离不应激活")
	# 对角：5.66 未激活，6.40 激活
	t.check(not _p(items, st, [Vector2(60, 94)], Vector2(60, 94))["active"], "对角 5.66 不应激活")
	t.check(_p(items, st, [Vector2(61, 94)], Vector2(61, 94))["active"], "对角 6.40 应激活")
	# 普通模式替换已有选择，保留物品被排除
	r = _p(items, Vector2(250, 70), [Vector2(250, 130)], Vector2(250, 130), false, [5])
	t.check(r["final"] == [3], "普通模式应替换为 [3]，不含先前 [5]")
	# 出售模式未激活保留原选择
	r = _p(items, st, [Vector2(58, 90)], Vector2(400, 300), true, [5])
	t.check(r["final"] == [5] and r["picked"] == [], "出售未激活应保持 [5] 且无新增")
	# 两角互换与精确边界
	var mv := [Vector2(0, 0)]
	var r1 := _p(items, Vector2(300, 240), mv, Vector2(240, 60))
	var r2 := _p(items, Vector2(240, 60), mv, Vector2(300, 240))
	t.check(r1["rect"] == Rect2i(4, 1, 2, 4) and r2["rect"] == r1["rect"], "互换两角矩形应相同为 (4,1,2,4)")
	t.check(r1["final"] == [3, 5] and r2["final"] == [3, 5], "精确边界 240/300 应包含 uid3 与 uid5")
	r = _p(items, Vector2(240, 60), mv, Vector2(299.99, 239.99))
	t.check(r["rect"] == Rect2i(4, 1, 1, 3) and r["final"] == [3], "边界前一点应只到格 (4,3)")
	# 部分越界与完全负区
	r = _p(items, Vector2(-30, -30), mv, Vector2(70, 70))
	t.check(r["rect"] == Rect2i(0, 0, 2, 2) and r["final"] == [9], "部分越界应裁剪为 (0,0,2,2) 命中 [9]")
	r = _p(items, Vector2(-130, -130), mv, Vector2(-10, -10))
	t.check(r["rect"] == Rect2i() and r["hits"] == [], "完全负区矩形为空且无命中")
	# 空洞不命中，L 任一格命中
	r = _p(items, Vector2(130, 70), [Vector2(130, 80)], Vector2(130, 70))
	t.check(r["hits"] == [] and r["final"] == [], "L 空洞 (2,1) 不应命中，背包亦排除")
	t.check(_p(items, Vector2(70, 130), mv, Vector2(70, 130))["final"] == [9], "L 格 (1,2) 应命中")
	t.check(_p(items, Vector2(130, 130), mv, Vector2(130, 130))["final"] == [9], "L 格 (2,2) 应命中")
	# 重复抑制：覆盖 L 全部三格只出现一次
	r = _p(items, Vector2(70, 70), mv, Vector2(170, 170), true, [5, 5])
	t.check(r["hits"] == [9] and r["final"] == [5, 9], "多格命中与重复先选均应去重")
	# 出售全选：先选 [5]，新增 [3,9]
	var prior := [5]
	var prior_copy := prior.duplicate()
	r = _p(items, Vector2(0, 0), [Vector2(479, 359)], Vector2(479, 359), true, prior)
	t.check(r["picked"] == [3, 9] and r["final"] == [3, 5, 9], "全选应新增 [3,9]，结果 [3,5,9]")
	# 以新结果为先选重复，不再产生新增
	r = _p(items, Vector2(0, 0), [Vector2(479, 359)], Vector2(479, 359), true, r["final"])
	t.check(r["picked"] == [] and r["final"] == [3, 5, 9], "重复全选不应有新增信号")
	# 输入未被修改
	t.check(items == items_copy and prior == prior_copy, "物品与先选数组不应被修改")
