## P05-2 起各步共用的经济账：同一个局外状态的「可复用资源」快照、前后差额和判定。
## 快照只看玩家能拿去再用的东西：资金、万物之尘、仓库 / 包架 / 食材仓里每种定义的件数。
## 判定（P05.md §4）：库存复原后所有资源不减且任一增加 = 只增不减（不得开放）；全不增 = 亏或持平；一增一减 = 要走实际反向兑换再判。
## 期望值由调用方独立手算，这里不调用任何被测的报价函数。
extends RefCounted

const GROW := "只增不减"
const LOSS := "亏或持平"
const MIXED := "一增一减"


## {"funds": int, "dust": int, "items": {def_id: 件数（一摞按个数）}}
static func snapshot(meta: MetaState) -> Dictionary:
	var items := {}
	var boxes: Array = [meta.warehouse.items()]
	if meta.rack != null:
		boxes.append(meta.rack.items() if meta.rack.has_method("items") else [])
	if meta.canteen != null and meta.canteen.store != null:
		boxes.append(meta.canteen.store.items())
	for list in boxes:
		for inst in list:
			var it := inst as ItemInstance
			var k := String(it.def.id)
			items[k] = int(items.get(k, 0)) + it.stack_count()
	return {"funds": meta.funds, "dust": meta.dust, "items": items}


## 后 − 前：{"funds": 差, "dust": 差, "items": {def_id: 差（不为 0 的）}}
static func diff(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {"funds": int(after["funds"]) - int(before["funds"]), "dust": int(after["dust"]) - int(before["dust"]), "items": {}}
	var keys := {}
	for k in (before["items"] as Dictionary):
		keys[k] = true
	for k in (after["items"] as Dictionary):
		keys[k] = true
	for k in keys:
		var d := int((after["items"] as Dictionary).get(k, 0)) - int((before["items"] as Dictionary).get(k, 0))
		if d != 0:
			(out["items"] as Dictionary)[k] = d
	return out


static func verdict(d: Dictionary) -> String:
	var ups := 0
	var downs := 0
	for v in [int(d["funds"]), int(d["dust"])] + (d["items"] as Dictionary).values():
		if int(v) > 0:
			ups += 1
		elif int(v) < 0:
			downs += 1
	if ups > 0 and downs == 0:
		return GROW
	if ups == 0:
		return LOSS
	return MIXED


## 一行说明：「资金 -270，尘 +30，flame_gland -2」
static func describe(d: Dictionary) -> String:
	var parts: Array[String] = ["资金 %+d" % int(d["funds"]), "尘 %+d" % int(d["dust"])]
	var keys: Array = (d["items"] as Dictionary).keys()
	keys.sort()
	for k in keys:
		parts.append("%s %+d" % [k, int((d["items"] as Dictionary)[k])])
	return "，".join(parts)
