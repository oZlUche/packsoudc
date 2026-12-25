## GARDENER-04 菌袋的形状：长出来的格子和被寄生的包，都记在这只包自己的实例状态 [constant KEY] 里，定义表和原包的格子不动。
##
## [code]{"cells": [[x, y], …], "progress": 攒了几点, "host": 被寄生时加了多少负重（母袋没有这一项）}[/code]
## `cells` 是没转时的本地坐标，可以是负数。长法、寄生谁由一局那边定（core/run/roles/gardener_fungus.gd）；这里只管加格、还原
class_name FungusBag
extends RefCounted

const KEY := "fungus"
const CELLS := "cells"
const PROGRESS := "progress"
const HOST := "host"
## 菌袋不转时往哪边长
const AHEAD := Vector2i.RIGHT


## 是不是菌袋（母袋和被寄生的包都算）
static func is_fungus(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.is_bag and inst.state.get(KEY) is Dictionary


## 是不是被寄生的别的包
static func is_host(inst: ItemInstance) -> bool:
	return is_fungus(inst) and (inst.state[KEY] as Dictionary).has(HOST)


## 被寄生多出来的负重（不是 = 0）
static func host_weight(inst: ItemInstance) -> int:
	return int((inst.state[KEY] as Dictionary)[HOST]) if is_host(inst) else 0


static func progress(inst: ItemInstance) -> int:
	return int((inst.state[KEY] as Dictionary).get(PROGRESS, 0)) if is_fungus(inst) else 0


static func set_progress(inst: ItemInstance, n: int) -> void:
	(inst.state[KEY] as Dictionary)[PROGRESS] = n


## 让一只包成为母袋
static func seed_state(inst: ItemInstance) -> void:
	inst.state[KEY] = {CELLS: [], PROGRESS: 0}


## 前面下一格的本地坐标：先补最靠后的一列，同列从上往下
static func next_local(bag: ItemInstance) -> Vector2i:
	var own := bag.def.shape.cells
	var best := Vector2i.MAX
	for c in own:
		var n := c + AHEAD
		if not own.has(n) and (n.x < best.x or (n.x == best.x and n.y < best.y)):
			best = n
	return best


## 前面下一格落在棋盘哪里
static func next_cell(bag: ItemInstance) -> Vector2i:
	return bag.origin + bag.def.shape.transform_point(next_local(bag), bag.rotation)


## 往前长一格；那一格得在棋盘里、没有别的包。里面的东西一件不动
static func grow(board: GridInventory, bag: ItemInstance) -> bool:
	var at := next_cell(bag)
	if board.get_item(bag.uid) != bag or not board.can_place_bag([Vector2i.ZERO] as Array[Vector2i], at):
		return false
	var local := next_local(bag)
	var corner := ItemShape.min_of([Vector2i.ZERO, at - bag.origin] as Array[Vector2i])
	((bag.state[KEY] as Dictionary)[CELLS] as Array).append([local.x, local.y])
	_reshape(bag, bag.def.shape.cells + ([local] as Array[Vector2i]))
	bag.origin += corner     # 往左、往上长时左上角跟着挪，格子在棋盘上的位置不变
	if board.vow != null:
		board.vow.note_placed(bag)     # 定下的位置跟着左上角换
	board.cover_cell(at, bag.uid)
	return true


## 寄生一只包：格子、朝向、里面的东西都不动，每格多 1 点负重（[method ItemWeight.of_in] 读 [method host_weight]）
static func infect(board: GridInventory, bag: ItemInstance) -> void:
	bag.state[KEY] = {CELLS: [], PROGRESS: 0, HOST: bag.def.cell_count()}
	board.touch()


## 读档：长出来的格子贴回形状
static func restore(bag: ItemInstance) -> void:
	if not is_fungus(bag):
		bag.state.erase(KEY)
		return
	var row: Dictionary = bag.state[KEY]
	var cells := bag.def.shape.cells.duplicate()
	var kept: Array = []
	for raw in row.get(CELLS, []):
		var c := Vector2i(int(raw[0]), int(raw[1]))
		if not cells.has(c):
			cells.append(c)
			kept.append([c.x, c.y])
	row[CELLS] = kept
	row[PROGRESS] = int(row.get(PROGRESS, 0))     # JSON 读回来是小数，存回去得还是整数
	if row.has(HOST):
		row[HOST] = int(row[HOST])
	if not kept.is_empty():
		_reshape(bag, cells)


## 本趟结束，被寄生的包变回原样：[param base] 是它的原定义。长出来的格子、多出来的负重、进度都没了，原来的格子还在老地方
static func revert(bag: ItemInstance, base: ItemDef) -> void:
	if not is_host(bag) or base == null:
		return
	var grown: Array = (bag.state[KEY] as Dictionary)[CELLS]
	var left: Array[Vector2i] = []
	for c in bag.def.shape.cells:
		if not grown.has([c.x, c.y]):
			left.append(bag.def.shape.transform_point(c, bag.rotation))
	bag.origin += ItemShape.min_of(left)
	bag.state.erase(KEY)
	bag.def = base
	if bag.state.has(BagFold.KEY):
		BagFold.restore(bag)
	preload("res://core/inventory/patched_bag.gd").restore(bag)


static func _reshape(bag: ItemInstance, cells: Array[Vector2i]) -> void:
	var shape := ItemShape.new()
	shape.cells = cells
	var def := bag.def.duplicate() as ItemDef
	for m in bag.def.get_meta_list():
		def.set_meta(m, bag.def.get_meta(m))
	def.shape = shape
	bag.def = def
