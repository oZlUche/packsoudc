## MOD-377：物品操作分行后的按钮与目标对应（只读核查）。
## 用原 ItemActions.rows 排行，宽度按一个可替换的字宽模型量；逐颗列默认动作、成对、危险、灰的原因、币值与回调身份。
## 回调只在调用方给的替身上叫，从不碰真实交易或销毁。
class_name Mod377Rows
extends RefCounted

## 两种布局：窄 = 原悬浮窗的整行宽 360，宽 = 480；行内间隔 6（与原按钮同数）
const GAP := 6.0
const NARROW := 360.0
const WIDE := 480.0
## 字宽模型：汉字一格 14，其余半格；按钮左右留白 16；金币图加数字每位 8 再加 18
const CJK_W := 14.0
const ASCII_W := 7.0
const PAD := 16.0
const COIN_ICON := 18.0
const COIN_DIGIT := 8.0


static func half_of(full: float) -> float:
	return (full - GAP) / 2.0


static func label_width(label: String) -> float:
	var w := 0.0
	for ch in label:
		w += CJK_W if ch.unicode_at(0) > 0x2e7f else ASCII_W
	return w


static func coin_width(coin: int) -> float:
	if coin < 0:
		return 0.0
	return COIN_ICON + COIN_DIGIT * str(coin).length()


## 原规则只量字（金币不算）
static func fits_label(full: float) -> Callable:
	var half := half_of(full)
	return func(label: String) -> bool: return label_width(label) + PAD <= half


## 一颗按钮在半宽里真正要的宽（字 + 留白 + 金币）
static func need_of(a: ItemActions.Action) -> float:
	return label_width(a.label) + PAD + coin_width(a.coin)


## 按原规则排（[method ItemActions.rows]）
static func layout(actions: Array, full: float) -> Array:
	return ItemActions.rows(actions, fits_label(full))


## 一颗的明细
static func row_of(a: ItemActions.Action, width: float) -> Dictionary:
	return {
		"id": String(a.id), "label": a.label, "pair": String(a.pair), "danger": a.danger,
		"enabled": a.enabled, "reason": a.reason, "coin": a.coin,
		"width": width, "need": need_of(a), "overflow": need_of(a) > width,
	}


## 排好后的逐行明细：每行的按钮、每颗给的宽（两颗 = 半宽，一颗 = 整宽）与是否放得下（含金币）
static func expand(actions: Array, full: float) -> Array:
	var out: Array = []
	var half := half_of(full)
	for r in layout(actions, full):
		var line: Array = []
		var w := half if (r as Array).size() == 2 else full
		for a in r:
			line.append(row_of(a as ItemActions.Action, w))
		out.append(line)
	return out


## 展开后的顺序（按对象认，不按名字）
static func flat(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		for a in r:
			out.append(a)
	return out


## 核一次排行：顺序与输入同、不漏不重、成对不拆、默认动作在最前
static func check(actions: Array, full: float, default_id: StringName = &"") -> Dictionary:
	var rows := layout(actions, full)
	var f := flat(rows)
	var same_order := f.size() == actions.size()
	if same_order:
		for k in f.size():
			if not is_same(f[k], actions[k]):
				same_order = false
				break
	var seen := {}
	var dup: Array = []
	for a in f:
		var key := (a as Object).get_instance_id()
		if seen.has(key):
			dup.append(String((a as ItemActions.Action).id))
		seen[key] = true
	var missing: Array = []
	for a in actions:
		if not seen.has((a as Object).get_instance_id()):
			missing.append(String((a as ItemActions.Action).id))
	var split: Array = []
	var pos := {}
	for ri in rows.size():
		for a in rows[ri]:
			pos[(a as Object).get_instance_id()] = ri
	for k in actions.size() - 1:
		var x: ItemActions.Action = actions[k]
		var y: ItemActions.Action = actions[k + 1]
		if x.pair != &"" and x.pair == y.pair and pos.get(x.get_instance_id(), -1) != pos.get(y.get_instance_id(), -2):
			split.append(String(x.pair))
	var overflow: Array = []
	for line in expand(actions, full):
		for d in line:
			if bool((d as Dictionary)["overflow"]):
				overflow.append(String((d as Dictionary)["id"]))
	var first := ""
	if not f.is_empty():
		first = String((f[0] as ItemActions.Action).id)
	return {
		"rows": rows.map(func(r: Array) -> Array: return r.map(func(a: ItemActions.Action) -> String: return String(a.id))),
		"same_order": same_order, "dup": dup, "missing": missing, "split_pairs": split,
		"default_first": default_id == &"" or first == String(default_id),
		"overflow": overflow,
	}


## 换宽再排：两次都核，再比两次展开后的对象序列是否相同
static func rewrap(actions: Array, default_id: StringName = &"") -> Dictionary:
	var n := check(actions, NARROW, default_id)
	var w := check(actions, WIDE, default_id)
	var fn := flat(layout(actions, NARROW))
	var fw := flat(layout(actions, WIDE))
	var same := fn.size() == fw.size()
	if same:
		for k in fn.size():
			if not is_same(fn[k], fw[k]):
				same = false
	return {"narrow": n, "wide": w, "same_sequence": same, "changed": n["rows"] != w["rows"]}


## 在替身上逐颗点：只点亮着的；[param probe] 在每颗点之前清空、点之后读回，返回它记下的目标（如 uid 列表）。
## 回调身份 = 排行后拿到的 Callable 与排行前同一个
static func fire(actions: Array, full: float, probe: Dictionary) -> Array:
	var before := {}
	for a in actions:
		before[(a as Object).get_instance_id()] = (a as ItemActions.Action).run
	var out: Array = []
	for a in flat(layout(actions, full)):
		var act: ItemActions.Action = a
		var row := {"id": String(act.id), "fired": false, "targets": [], "same_callable": act.run == before.get(act.get_instance_id(), Callable())}
		if act.enabled and act.run.is_valid():
			(probe["hits"] as Array).clear()
			act.run.call()
			row["fired"] = true
			row["targets"] = (probe["hits"] as Array).duplicate()
		out.append(row)
	return out


## 开关入口：关了（或值不对）只给开关结果；开着给两种宽的核查
static func detail(actions: Array, raw: Variant = {}, default_id: StringName = &"") -> Dictionary:
	var k := Mod377Keys.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := rewrap(actions, default_id)
	out["on"] = true
	return out
