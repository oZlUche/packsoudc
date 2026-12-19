## MOD-465：缺格变更前后的可用格与空格统计。
## 独立重建：从尺寸、禁用位置、包的绝对格与普通物品的绝对格逐格算
##   禁用 = 在禁用表里；可用 = 在盘内、不禁用，且（不要求包 / 散格模式 / 有包覆盖）；空闲 = 可用且没有普通物品。
## 下一次放入（1 格的件）= 行优先第一个空闲格。实际：逐格问宿主 is_blocked / is_covered / cell_uid 与两个计数。
class_name Mod465Cells
extends RefCounted

const K := preload("res://core/run/mod_465/mod465_keys.gd")


## [param p]：{size, requires_bag, loose, blocked: [Vector2i], bags: [[Vector2i…]], items: [[Vector2i…]]}
static func rebuild(p: Dictionary) -> Dictionary:
	var sz: Vector2i = p["size"]
	var bag_cells := {}
	for b in p.get("bags", []):
		for c in b:
			bag_cells[c] = true
	var item_cells := {}
	for it in p.get("items", []):
		for c in it:
			item_cells[c] = true
	var rows: Array = []
	var usable := 0
	var free := 0
	var first := Vector2i(-1, -1)
	for y in sz.y:
		for x in sz.x:
			var c := Vector2i(x, y)
			var blocked: bool = (p.get("blocked", []) as Array).has(c)
			var covered: bool = not blocked and (not bool(p["requires_bag"]) or bool(p.get("loose", false)) or bag_cells.has(c))
			var empty: bool = covered and not item_cells.has(c)
			rows.append([blocked, covered, empty])
			usable += 1 if covered else 0
			free += 1 if empty else 0
			if empty and first.x < 0:
				first = c
	return {"rows": rows, "usable": usable, "free": free, "first": first}


static func host(g: GridInventory) -> Dictionary:
	var rows: Array = []
	for y in g.size.y:
		for x in g.size.x:
			var c := Vector2i(x, y)
			rows.append([g.is_blocked(c), g.is_covered(c), g.is_covered(c) and g.cell_uid(c) == GridInventory.EMPTY_UID])
	return {"rows": rows, "usable": g.usable_cell_count(), "free": g.free_cell_count()}


## 逐格差异：[[x, y, 项名]]
static func diff(g: GridInventory, m: Dictionary) -> Array:
	var h := host(g)
	var out: Array = []
	var names := ["blocked", "usable", "free"]
	for i in (m["rows"] as Array).size():
		for k in 3:
			if m["rows"][i][k] != h["rows"][i][k]:
				@warning_ignore("integer_division")
				out.append([i % g.size.x, i / g.size.x, names[k]])
	if int(m["usable"]) != int(h["usable"]):
		out.append([-1, -1, "usable_count"])
	if int(m["free"]) != int(h["free"]):
		out.append([-1, -1, "free_count"])
	return out


static func detail(g: GridInventory, m: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := {"diff": diff(g, m), "usable": m["usable"], "free": m["free"]}
	out.merge(k)
	return out
