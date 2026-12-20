extends RefCounted

const Model = preload("res://core/run/mod_669/group_plan.gd")
const SIZE: Vector2i = Vector2i(8, 7)

static func _it(uid: int, origin: Vector2i, cells: Array, rot: int) -> Dictionary:
	return {"uid": uid, "origin": origin, "cells": cells, "rot": rot}

# L(1) 旋转1 于 (1,1)，竖刀(2) 旋转0 于 (4,1)，可选竖条(3) 旋转1 于 (2,4)
static func _items(third: bool) -> Array:
	var a: Array = [
		_it(1, Vector2i(1, 1), [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], 1),
		_it(2, Vector2i(4, 1), [Vector2i(0, 0), Vector2i(0, 1)], 0)]
	if third:
		a.append(_it(3, Vector2i(2, 4), [Vector2i(0, 0), Vector2i(0, 1)], 1))
	return a

static func run_group(t: TestCase) -> void:
	t.begin("MOD-669 组移动规划回归")
	var items: Array = _items(false)
	var snap: Array = items.duplicate(true)
	var blk: Array = [Vector2i(5, 3)]
	var den: Array = [3]
	# 主锚 L 抓 (0,0)，光标 (2,2) => 平移 (1,1)
	var r: Dictionary = Model.plan(items, 1, Vector2i(0, 0), Vector2i(2, 2), SIZE, [], [])
	var c2: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(2, 3), Vector2i(5, 3)]
	var o2: Dictionary = {1: Vector2i(2, 2), 2: Vector2i(5, 2)}
	t.check(r["ok"] == true and r["reason"] == "", "平移 (1,1) 应成功")
	t.check(r["cells"] == c2, "全部格子按 y 再 x 排序且正确")
	t.check(r["origins"] == o2, "新原点为手算值")
	# 交换主锚为竖刀，抓 (0,1)
	var s: Dictionary = Model.plan(items, 2, Vector2i(0, 1), Vector2i(5, 3), SIZE, [], [])
	t.check(s["ok"] == true and s["cells"] == c2 and s["origins"] == o2, "换主锚与抓点结果相同")
	# 负偏移 (-1,-1)，抓 L 的 (1,0)
	var n: Dictionary = Model.plan(items, 1, Vector2i(1, 0), Vector2i(1, 0), SIZE, [], [])
	var cn: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(3, 1)]
	t.check(n["ok"] == true and n["cells"] == cn, "负偏移格子正确")
	t.check(n["origins"] == {1: Vector2i(0, 0), 2: Vector2i(3, 0)}, "负偏移原点正确")
	# 原地放回：同一棋盘恒等
	var z: Dictionary = Model.plan(items, 1, Vector2i(0, 0), Vector2i(1, 1), SIZE, [], [])
	var cz: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(4, 1), Vector2i(1, 2), Vector2i(4, 2)]
	t.check(z["ok"] == true and z["cells"] == cz, "零偏移格子不变")
	t.check(z["origins"] == {1: Vector2i(1, 1), 2: Vector2i(4, 1)}, "零偏移原点不变")
	# 三件组平移 (1,1)
	var r3: Dictionary = Model.plan(_items(true), 1, Vector2i(0, 0), Vector2i(2, 2), SIZE, [], [])
	var c3: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(2, 3), Vector2i(5, 3), Vector2i(3, 5), Vector2i(4, 5)]
	t.check(r3["ok"] == true and r3["cells"] == c3, "三件组格子正确")
	t.check(r3["origins"] == {1: Vector2i(2, 2), 2: Vector2i(5, 2), 3: Vector2i(3, 5)}, "三件组原点正确")
	# 非主锚越界：偏移 (4,0) 刀到 x=8
	var b: Dictionary = Model.plan(items, 1, Vector2i(0, 0), Vector2i(5, 1), SIZE, [], [])
	t.check(b["ok"] == false and b["reason"] == "bounds", "非主锚越界应拒绝")
	t.check(b["origins"] == {1: Vector2i(1, 1), 2: Vector2i(4, 1)}, "越界后原点复原")
	# 非主锚被占
	var o: Dictionary = Model.plan(items, 1, Vector2i(0, 0), Vector2i(2, 2), SIZE, blk, [])
	t.check(o["ok"] == false and o["reason"] == "occupied", "非主锚被占应拒绝")
	t.check(r["ok"] and not o["ok"] and o["cells"] == c2 and o["origins"] == z["origins"], "同一落点绿预览后被占，仍显示完整占格并整组复位")
	# 仅最后一件被禁，乱序输入
	var rev: Array = _items(true)
	rev.reverse()
	var d: Dictionary = Model.plan(rev, 1, Vector2i(0, 0), Vector2i(2, 2), SIZE, [], den)
	var ids: Array[int] = [1, 2, 3]
	t.check(d["ok"] == false and d["reason"] == "denied", "仅末件被禁也应拒绝")
	t.check(d["origins"] == {1: Vector2i(1, 1), 2: Vector2i(4, 1), 3: Vector2i(2, 4)}, "全部原点复原")
	t.check(d["selected"] == ids, "选中 ID 升序")
	# 无效抓点：原始 (1,1) 旋转后不在形状内
	var g: Dictionary = Model.plan(items, 1, Vector2i(1, 1), Vector2i(2, 2), SIZE, [], [])
	t.check(g["ok"] == false and g["reason"] == "grab", "无效抓点应拒绝")
	var u: Dictionary = Model.plan(items, 99, Vector2i(0, 0), Vector2i(2, 2), SIZE, [], [])
	t.check(u["ok"] == false and u["reason"] == "lead", "未知主锚应拒绝")
	# 组内重叠：刀放在 L 原点
	var ov: Array = [items[0], _it(2, Vector2i(1, 1), [Vector2i(0, 0), Vector2i(0, 1)], 0)]
	var w: Dictionary = Model.plan(ov, 1, Vector2i(0, 0), Vector2i(1, 1), SIZE, [], [])
	t.check(w["ok"] == false and w["reason"] == "overlap", "组内重叠应拒绝")
	# 输入未被修改
	t.check(items == snap, "输入物品未被修改")
	t.check(blk == [Vector2i(5, 3)] and den == [3], "阻挡与禁用列表未被修改")
