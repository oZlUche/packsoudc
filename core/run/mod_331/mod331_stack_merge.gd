## MOD-331：可堆叠物（大地结晶这类 ItemDef.stackable）合并前后的实例与总量。
## 照 ItemStack.can_merge 给能不能叠的原因（逐条），照 ItemStack.merge 预演：在两个容器的副本上真叠一次，
## 算出保留与拿走的 UID、件数、两边总价值（ItemValue.of_instance）与总重量（ItemWeight.of_in，含包的倍率与四舍五入）的前后；
## 提交时再查一遍、对凭据，真叠，记下两边容器的 changed 通知；同一请求号照回执，不叠第二次。
## 只在独立容器里用已有的可堆叠物，不接拖放、不改物品定义。
class_name Mod331StackMerge
extends RefCounted

const KEY := &"inventory.stack_merge"

const NULL_ITEM := &"null_item"
const SAME_INSTANCE := &"same_instance"
const NOT_STACKABLE := &"not_stackable"
const DIFF_ID := &"diff_id"
const DIFF_STATE := &"diff_state"     # value / weight_add / weight_mult 有一项不同
const NO_SOURCE_HOME := &"no_source_home"
const SOURCE_MISSING := &"source_missing"     # 来源不在它的容器里（已被拿走）
const TARGET_MISSING := &"target_missing"     # 本卡加的：目标不在给的目标容器里（原函数不查）
const STALE := &"stale"

## 原函数比的三项状态
const STATE_KEYS := ["value", ItemInstance.WEIGHT_ADD_KEY, ItemWeight.WEIGHT_MULT_KEY]

var receipts: Dictionary = {}


## 照 can_merge 的顺序给第一个原因；空 = 能叠
static func merge_why(a: ItemInstance, b: ItemInstance) -> StringName:
	if a == null or b == null or a.def == null or b.def == null:
		return NULL_ITEM
	if a == b:
		return SAME_INSTANCE
	if not a.def.stackable:
		return NOT_STACKABLE
	if a.def.id != b.def.id:
		return DIFF_ID
	for k in STATE_KEYS:
		if a.state.get(k, null) != b.state.get(k, null):
			return DIFF_STATE
	return &""


## 一个容器里所有东西的总价值、总重量
static func totals(c: ItemContainer) -> Dictionary:
	var v := 0
	var w := 0
	if c != null:
		for raw in c.items():
			var inst := raw as ItemInstance
			v += ItemValue.of_instance(inst)
			w += ItemWeight.of_in(inst, c)
	return {"value": v, "weight": w}


static func _copy(c: ItemContainer, db: ItemDatabase) -> ItemContainer:
	if c is GridInventory:
		return GridInventory.from_dict((c as GridInventory).to_dict(), db)
	return null


## 看一眼：能不能叠、叠完两边（同一容器算一边）总量怎么变。返回
## {ok, code, original_ok, keep_uid, gone_uid, count_a, count_b, count_after, before, after, ticket}
func look(a: ItemInstance, a_home: ItemContainer, b: ItemInstance, b_home: ItemContainer, db: ItemDatabase) -> Dictionary:
	var why := merge_why(a, b)
	var orig := why == &"" and a_home != null and a_home.has_item(a.uid)
	var out := {"ok": false, "code": why, "original_ok": orig, "keep_uid": b.uid if b != null else -1, "gone_uid": a.uid if a != null else -1,
		"count_a": a.stack_count() if a != null else 0, "count_b": b.stack_count() if b != null else 0, "count_after": 0,
		"before": {}, "after": {}, "same_home": a_home != null and a_home == b_home, "no_target_home": b_home == null, "ticket": {}}
	if why != &"":
		return out
	if a_home == null:
		out["code"] = NO_SOURCE_HOME
		return out
	if not a_home.has_item(a.uid):
		out["code"] = SOURCE_MISSING
		return out
	if b_home != null and not b_home.has_item(b.uid):
		out["code"] = TARGET_MISSING
		return out
	out["before"] = _pair_totals(a_home, b_home)
	out["count_after"] = a.stack_count() + b.stack_count()
	var ca := _copy(a_home, db)
	var cb := ca if out["same_home"] else _copy(b_home, db)
	if ca != null and (b_home == null or cb != null):
		var a2 := ca.get_item(a.uid)
		var b2: ItemInstance = cb.get_item(b.uid) if cb != null else ItemInstance.from_dict(b.to_dict(), db)
		if a2 != null and b2 != null and ItemStack.merge(a2, ca, b2, cb):
			out["after"] = _pair_totals(ca, cb)
	out["ok"] = true
	out["ticket"] = {"a": a.uid, "b": b.uid, "na": a.stack_count(), "nb": b.stack_count(), "a_home": a_home.get_instance_id(),
		"b_home": b_home.get_instance_id() if b_home != null else 0}
	return out


## 两边容器的总量（同一容器只算一次；没给目标容器只算来源）
static func _pair_totals(a_home: ItemContainer, b_home: ItemContainer) -> Dictionary:
	var ta := totals(a_home)
	if b_home == null or b_home == a_home:
		return ta
	var tb := totals(b_home)
	return {"value": int(ta["value"]) + int(tb["value"]), "weight": int(ta["weight"]) + int(tb["weight"])}


## 提交：再看一遍、对凭据，真叠；记两边 changed 通知次数。返回 {ok, code, look, after, notes_a, notes_b, replayed}
func submit(a: ItemInstance, a_home: ItemContainer, b: ItemInstance, b_home: ItemContainer, db: ItemDatabase,
		ticket: Dictionary, req: String = "") -> Dictionary:
	if req != "" and receipts.has(req):
		var r: Dictionary = (receipts[req] as Dictionary).duplicate(true)
		r["replayed"] = true
		return r
	var l := look(a, a_home, b, b_home, db)
	var res := {"ok": false, "code": l["code"], "look": l, "after": {}, "notes_a": 0, "notes_b": 0, "replayed": false}
	if not bool(l["ok"]):
		return res
	if JSON.stringify(l["ticket"]) != JSON.stringify(ticket):
		res["code"] = STALE
		return res
	var na := [0]
	var nb := [0]
	var fa := func(): na[0] += 1
	var fb := func(): nb[0] += 1
	a_home.changed.connect(fa)
	if b_home != null and b_home != a_home:
		b_home.changed.connect(fb)
	var done := ItemStack.merge(a, a_home, b, b_home)
	a_home.changed.disconnect(fa)
	if b_home != null and b_home != a_home:
		b_home.changed.disconnect(fb)
	res["ok"] = done
	res["notes_a"] = na[0]
	res["notes_b"] = nb[0] if b_home != a_home else na[0]
	res["after"] = _pair_totals(a_home, b_home)
	if req != "" and done:
		receipts[req] = res.duplicate(true)
	return res
