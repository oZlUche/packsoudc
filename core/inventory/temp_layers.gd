## P04（docs/collaboration/P04.md §2）：局内临时赐福层。本轮只有一条「大地守护」，P07 沿用同一套。
##
## 和旧赐福（[Blessings]，换成派生定义、永久）分开：临时层不改定义、稀有度、售价或食材身份，只在这一局里起作用。
## - 标记存在实例 [member ItemInstance.state] 的 [constant MARK_KEY]（局内键，同【基石】）：编译与试摆直接看得到；
##   回营（[method ItemInstance.close_run]）、出售、托付、改信时摘掉，快照（[method RunState.layout_of]）不带。
## - 「每次远征一次」记在 [member RunState.temp_issued]：发过就不再发，摘掉也不退次数，回购不重发。
## - 互斥：已经是旧赐福派生版、固有信仰物的不发；发了之后旧赐福也不再派生它（[method Blessings.bless_instance] 看 [method held]）
class_name TempLayers
extends RefCounted

const MARK_KEY := "temp_layer"
const EARTH_GUARD := &"earth_guard"
const EARTH := &"earth"
## 哪些来源取得的实物能拿到：普通搜索、正常战利品。出发带的、演示的、商店的都不算
const SOURCES: Array[String] = ["search", "loot"]


## 这件现在挂着的临时层；没有返回空表
static func of(inst: ItemInstance) -> Dictionary:
	if inst == null or not (inst.state.get(MARK_KEY) is Dictionary):
		return {}
	return inst.state[MARK_KEY]


static func held(inst: ItemInstance) -> bool:
	return not of(inst).is_empty()


## 为什么不能给这件发 [param kind]；能发返回空串（诊断用，不进玩家界面）
static func refusal(inst: ItemInstance, kind: StringName, source: String, active_faith: StringName, issued: Dictionary) -> String:
	if inst == null or inst.def == null:
		return "没有实物"
	if kind != EARTH_GUARD:
		return "临时层 %s 本轮没有" % kind
	if active_faith != EARTH:
		return "没有有效奉大地"
	if issued.has(String(kind)):
		return "这次远征已经发过"
	if not SOURCES.has(source):
		return "来源 %s 不发（只认普通搜索和正常战利品）" % source
	if inst.def.is_blessed():
		return "已有旧赐福派生，只走旧路径"
	if inst.def.has_faith():
		return "固有信仰物按原规则"
	if held(inst):
		return "已经挂着临时层"
	if not inst.def.tags.has(&"shield") or ItemAffixes.stat_of(inst.def) != &"block":
		return "不是清单里的盾"
	return ""


## 发放：挂上标记、记一次。返回发了没有
static func grant(inst: ItemInstance, kind: StringName, source: String, active_faith: StringName, issued: Dictionary) -> bool:
	if not refusal(inst, kind, source, active_faith, issued).is_empty():
		return false
	inst.state[MARK_KEY] = {"kind": String(kind), "faith": String(active_faith)}
	issued[String(kind)] = {"uid": inst.uid, "def": String(inst.def.id)}
	return true


## 摘掉（出售成交、确认托付、改信脱离、回营）。次数不退。返回摘没摘
static func clear(inst: ItemInstance) -> bool:
	if inst == null or not inst.state.has(MARK_KEY):
		return false
	inst.state.erase(MARK_KEY)
	return true


## 读档时的兜底：读不懂的、和旧赐福双标的摘掉（旧路径优先）。返回摘掉的理由；没动返回空
static func sanitize(inst: ItemInstance) -> String:
	if inst == null or not inst.state.has(MARK_KEY):
		return ""
	var why := ""
	var mark: Variant = inst.state[MARK_KEY]
	if not (mark is Dictionary) or StringName(String((mark as Dictionary).get("kind", ""))) != EARTH_GUARD:
		why = "临时层读不懂"
	elif inst.def != null and (inst.def.is_blessed() or inst.def.has_faith()):
		why = "与旧赐福双标，保留旧路径"
	if not why.is_empty():
		inst.state.erase(MARK_KEY)
	return why
