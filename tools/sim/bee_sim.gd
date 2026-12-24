extends SceneTree
## AREA-04 蜂坡的几个数。用法：godot --headless --path . -s res://tools/sim/bee_sim.gd
##
## 一、**求解**：抽一百只箱（七种箱号轮着来），从火气 0 开始，最少涨到几能拿到最值钱那件。
## 搜的是「拿起哪一块、摆到箱盖哪里」的全部走法，不用摆箱时那条判断。
## 二、**走一趟**：慢慢来的（拿一件就把蜂脾全放回去）和乱翻的（抓到哪块拿哪块，从不放回去），各开几箱、带走多少。

const HIVES := 100
const TRIPS := 60
const CAP := 20000


func _init() -> void:
	var f := NodeTrial.new_flow("user://probe_bees")
	f.meta.core_clears.append(&"thunder_ridge")
	f.meta.grant_unlock(&"main:thunder_ridge")
	f.skip_prologue()
	_solve(f)
	for skilled: bool in [true, false]:
		_trips(f, skilled)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	quit()


func _begin(f: GameFlow, s: int) -> BeeModule:
	f.meta.side_waits.clear()
	var m := BeeModule.of(f.begin(f.chapter_of(&"bee_slope"), null, s))
	f.resume()
	if f.screen == GameFlow.Screen.EVENT:
		f.choose_event(0)
		f.resume()
	return m


#region 求解
func _solve(f: GameFlow) -> void:
	var peaks := {}
	var bad: Array = []
	var done := 0
	var s := 0
	while done < HIVES:
		s += 1
		var m := _begin(f, s)
		for i in m.hives.size():
			if done >= HIVES:
				break
			done += 1
			var best := peak(m.hives[i], m.rule.last_lift if i == m.hives.size() - 1 else m.rule.lift)
			peaks[best] = int(peaks.get(best, 0)) + 1
			if best > 5:
				bad.append([s, i + 1, best])
	var keys := peaks.keys()
	keys.sort()
	print("一百箱，拿到最值钱那件火气最少涨到：%s；超过 5 的 %s" % [", ".join(keys.map(func(k: int) -> String: return "%d 有 %d 箱" % [k, peaks[k]])), bad])


## 迭代加深：先问 1 块够不够，再问 2 块。每步拿起任何一块，试遍箱盖上的每个位置和朝向
static func peak(h: BeeHive, each: int) -> int:
	var goal: Array = _spots(h.items.get_item(h.best))
	var pieces: Array = []
	for i: ItemInstance in h.combs.items():
		var masks := {}
		for rot in 4:
			for y in h.lid.size.y:
				for x in h.lid.size.x:
					if h.lid.can_place_def(i.def, Vector2i(x, y), rot):
						masks[_mask(i.def.cells_rotated(rot), Vector2i(x, y), h.lid.size.x)] = true
		pieces.append({"cells": _spots(i), "at": masks.keys()})
	for k in pieces.size() + 1:
		if _reach(pieces, goal, 0, 0, k):
			return k * each
	return 99


static func _spots(i: ItemInstance) -> Array:
	return i.cells().map(func(c: Vector2i) -> Vector2i: return i.origin + c)


static func _mask(cells: Array, at: Vector2i, w: int) -> int:
	var out := 0
	for c: Vector2i in cells:
		out |= 1 << ((c.y + at.y) * w + c.x + at.x)
	return out


static func _reach(pieces: Array, goal: Array, off: int, lid: int, left: int) -> bool:
	var bare := goal.all(func(c: Vector2i) -> bool: return range(pieces.size()).all(func(i: int) -> bool: return off & (1 << i) or not (pieces[i]["cells"] as Array).has(c)))
	if bare or left == 0:
		return bare
	for i in pieces.size():
		if off & (1 << i):
			continue
		for m: int in pieces[i]["at"]:
			if m & lid == 0 and _reach(pieces, goal, off | (1 << i), lid | m, left - 1):
				return true
	return false
#endregion


#region 走一趟
func _trips(f: GameFlow, skilled: bool) -> void:
	var worth: Array[int] = []
	var opened := 0
	var fled := 0
	var hurt := 0
	var thanked := 0
	var best := 0
	for s in TRIPS:
		var m := _begin(f, s + 1)
		for i in 3:
			m._run.board.try_add(ItemInstance.create(f.items.get_def(&"bag_leather")))
		var full := m._run.vitality.current
		for n in range(1, m.hives.size() + 1):
			_walk(f, m, n)
			if skilled:
				_slow(m)
			else:
				_rush(m, s)
			opened += 1
			best += int(not m.hives[n - 1].items.has_item(m.hives[n - 1].best))
			if m.stage != BeeModule.Stage.SLOPE:
				break
			f.bee_shut()
			while not skilled and m.fire >= m.rule.stir and m.puff():
				pass
			if m.fire >= m.rule.angry:
				break
		hurt += full - m._run.vitality.current
		if m.stage == BeeModule.Stage.SLOPE:
			_walk(f, m, 0)
			thanked += int(m.thanked)
		fled += int(m.stage == BeeModule.Stage.FLED)
		worth.append(m.taken.reduce(func(sum: int, i: StringName) -> int: return sum + mini(ItemValue.of(f.items.get_def(i)), CAP), 0))
	worth.sort()
	print("%s：开 %.1f 箱，%.1f 箱拿到了最值钱的那件，带走平均 %d、中位 %d，挨蜇 %.1f，跑了 %d%%，道谢 %d%%" % ["慢慢来的" if skilled else "乱翻的", opened / float(TRIPS), best / float(TRIPS),
		worth.reduce(func(a: int, b: int) -> int: return a + b, 0) / float(TRIPS), worth[TRIPS >> 1], hurt / float(TRIPS), roundi(100.0 * fled / TRIPS), roundi(100.0 * thanked / TRIPS)])


func _walk(f: GameFlow, m: BeeModule, to: int) -> void:
	var run := m._run
	var metric := MapMetric.new(run.map)
	while run.travel.current_id != to:
		if f.screen == GameFlow.Screen.BEES:
			f.bee_close()
		var next := -1
		for id: int in run.map.neighbors(run.travel.current_id):
			if next < 0 or metric.steps(id, to) < metric.steps(next, to):
				next = id
		if not f.step_to(next):
			push_error("走不过去 %d → %d" % [run.travel.current_id, next])
			return


## 一件一件来：揭开、拿走、全放回去，再揭下一件
func _slow(m: BeeModule) -> void:
	var h := m.hive()
	for inst: ItemInstance in h.items.items():
		for comb in h.over_of(inst):
			if m.hive() != null and InventoryService.transfer_auto(h.combs, comb.uid, h.lid):
				m.settle()
		_grab(m, h)
		for comb: ItemInstance in h.lid.items():
			if m.hive() != null and InventoryService.transfer_auto(h.lid, comb.uid, h.combs):
				m.settle()


## 不看底下是什么，抓到哪块拿哪块，拿到盖上放不下或者蜂真急了为止；一块也不放回去
func _rush(m: BeeModule, s: int) -> void:
	var h := m.hive()
	var list := h.combs.items().duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s, m.here()])
	LanternRow.shuffle(list, rng)
	for comb: ItemInstance in list:
		if m.hive() == null or m.fire >= m.rule.angry:
			return
		if InventoryService.transfer_auto(h.combs, comb.uid, h.lid):
			m.settle()
			_grab(m, h)


func _grab(m: BeeModule, h: BeeHive) -> void:
	for inst: ItemInstance in h.items.items():
		if m.hive() != null and h.bare(inst.uid) and InventoryService.transfer_auto(h.items, inst.uid, m._run.board):
			m.settle()
#endregion
