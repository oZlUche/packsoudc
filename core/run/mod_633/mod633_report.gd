## MOD-633：表格（总表、逐步表）。只排版，不判。
class_name Mod633Report
extends RefCounted


static func _list(a: Array) -> String:
	return "—" if a.is_empty() else "、".join(a)


static func _yn(b: bool) -> String:
	return "对" if b else "错"


static func summary(jo: Array, jc: Array) -> Array:
	var out: Array = ["| 情形 | 要的后续 | 原：取消期改动 | 原：后续删 / 连 | 原 | 副本：取消期改动 | 副本：吞掉几下 | 副本：后续删 / 连 | 副本 |", "|---|---|---|---|---|---|---|---|---|"]
	for i in jc.size():
		var o: Dictionary = jo[i]
		var c: Dictionary = jc[i]
		var watch: bool = c.case in Mod633Survey.WATCH
		out.append("| %s%s | %s 一次 | %s | %s / %s | %s | %s | %d | %s / %s | %s |" % [c.case, "（观察）" if watch else "", c.want,
			_list(o.cancel), _list(o.removed), _list(o.added), _yn(o.ok),
			_list(c.cancel), c.swallowed, _list(c.removed), _list(c.added), _yn(c.ok)])
	return out


static func _sig(r: Dictionary) -> String:
	var s: Array = r.signals.duplicate()
	for x in r.removed:
		s.append("删 " + x)
	for x in r.added:
		s.append("连 " + x)
	return _list(s)


static func _state(r: Dictionary) -> String:
	var s := "候选" if r.left_down else ""
	if r.dragging:
		s += "拖" if s == "" else "·拖"
	return "—" if s == "" else s


## 只留能对照的列（帧跑与同步跑比这一张）
static func steps(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append([r.case, r.op, r.phase, r.delivered, r.left_down, r.dragging, r.held, r.swallow, r.pan_moved, r.signals, r.removed, r.added, r.selected, r.mask, r.focused])
	return out


static func pair_steps(orig: Array, copy_: Array) -> Array:
	var out: Array = ["| 情形 | 步 | 段 | 动作 | 指针（视图） | 掩码 | 焦点 | 原：到视图 | 原：候选 / 拖 | 原：视野挪 | 原：信号与道路 | 副本：挡 | 副本：吞掉 | 副本：候选 / 拖 | 副本：信号与道路 | 选中（原 / 副本） |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var last := ""
	var k := 0
	for i in copy_.size():
		var o: Dictionary = orig[i]
		var c: Dictionary = copy_[i]
		k = k + 1 if c.case == last else 1
		last = c.case
		var at: Vector2 = c.at
		var pm: Vector2 = o.pan_moved
		out.append("| %s | %d | %s | %s | (%d, %d) | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %d / %d |" % [c.case, k, c.phase, c.op, at.x, at.y, c.mask,
			"在" if c.focused else "离", "到" if o.delivered else "—", _state(o), "—" if pm == Vector2.ZERO else "(%d, %d)" % [pm.x, pm.y], _sig(o),
			"挡着" if c.held else "—", "—" if c.swallow == "" else c.swallow, _state(c), _sig(c), o.selected, c.selected])
	return out
