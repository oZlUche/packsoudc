## MOD-647 独立计算：不调宿主的 stats_of / bag_fx_of，从定义、棋盘格子和自己记的翻倍状态推每份饱食该给多少。
## 倍率 = 吃下那一刻整件落在哪个包里、那个包对不对口（包的对口标签空 = 全对口）；数值 = 基础属性 × 倍率 × 翻倍（急速不翻）；
## 轴层数 = 定义上的 eat_axes，不乘任何倍率。
class_name Mod647Calc
extends RefCounted


## [param uid] 整件所在的包（逐格找包的格子；跨包、不在包里 = 0）
static func bag_under(board: GridInventory, uid: int) -> int:
	var inst := board.get_item(uid) if board != null else null
	if inst == null or inst.def == null or inst.def.is_bag:
		return 0
	var owner := 0
	for c in inst.def.cells_rotated(inst.rotation):
		var at: Vector2i = inst.origin + c
		var hit := 0
		for b in board.items():
			var bag := b as ItemInstance
			if bag == null or bag.def == null or not bag.def.is_bag:
				continue
			for bc in bag.def.cells_rotated(bag.rotation):
				if bag.origin + bc == at:
					hit = bag.uid
		if hit == 0:
			return 0
		if owner == 0:
			owner = hit
		elif owner != hit:
			return 0
	return owner


## 包对这件对不对口（对口标签空 = 什么都对口）
static func targets(bag_def: ItemDef, def: ItemDef) -> bool:
	if bag_def == null or def == null:
		return false
	if bag_def.bag_target_tags.is_empty():
		return true
	for t in bag_def.bag_target_tags:
		if def.tags.has(t):
			return true
	return false


## 现在吃下 [param uid] 该记的倍率（自己找包、自己判对口）
static func mult_now(board: GridInventory, uid: int) -> float:
	var b := bag_under(board, uid)
	if b == 0:
		return 1.0
	var bag := board.get_item(b)
	var inst := board.get_item(uid)
	return bag.def.bag_amount_mult if targets(bag.def, inst.def) else 1.0


## 一份饱食该给的数值 {属性名: 量}
static func stats(def: ItemDef, mult: float, factor: float) -> Dictionary:
	var out := {}
	if def == null or def.combat == null:
		return out
	for k in def.combat.base_stats:
		var key := String(k)
		var v := float(def.combat.base_stats[k]) * mult
		if key != String(BattleStats.HASTE):
			v *= factor
		out[key] = v
	return out


## 一份带的轴层数（不乘倍率、不乘翻倍）
static func axes(def: ItemDef) -> Dictionary:
	var out := {}
	if def == null:
		return out
	for a in def.eat_axes:
		out[String(a)] = int(def.eat_axes[a])
	return out


## 几份合计：[[定义, 倍率], …] → {"stats": {…}, "axes": {…}}
static func total(parts: Array, factor: float) -> Dictionary:
	var st := {}
	var ax := {}
	for p in parts:
		var s := stats(p[0] as ItemDef, float(p[1]), factor)
		for k in s:
			st[k] = float(st.get(k, 0.0)) + float(s[k])
		var a := axes(p[0] as ItemDef)
		for k in a:
			ax[k] = int(ax.get(k, 0)) + int(a[k])
	return {"stats": st, "axes": ax}


## 两份 {键: 数} 按容差比
static func same(a: Dictionary, b: Dictionary, tol: float = 0.01) -> bool:
	var keys := {}
	for k in a:
		keys[String(k)] = true
	for k in b:
		keys[String(k)] = true
	for k in keys:
		if absf(float(a.get(k, 0.0)) - float(b.get(k, 0.0))) > tol:
			return false
	return true


static func fmt(d: Dictionary) -> String:
	var keys := d.keys()
	keys.sort()
	var parts: Array[String] = []
	for k in keys:
		var v = d[k]
		parts.append("%s %s" % [String(k), ("%d" % int(v)) if v is int else ("%.2f" % float(v)).trim_suffix("0").trim_suffix("0").trim_suffix(".")])
	return "、".join(parts) if not parts.is_empty() else "无"
