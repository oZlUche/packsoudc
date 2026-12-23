## 一局里技能的账（作者定，报告 082）：每个技能还能用几次、还要走几步才能再用、哪些立了旗等下一场战斗、躲避还剩几步。
##
## 定义在角色上（[CharacterDef.skills]），这里只记状态，跟着存档走（`skills` 一节）。[RunState] 每走一步调一次 [method on_step]，
## 开打前调 [method prepare_battle] 让立了旗的技能改双方的战斗单位。本类不认识具体的技能。
class_name RunSkills
extends RefCounted

## 166 补充一（作者定）：角色的主动技能对玩家藏起来 —— 地图屏默认布局不放技能按钮、战前屏不建「溜走」、角色卡与说明只列被动。
## 记账、存档、[method GameFlow.use_skill] 都照旧；日后要放出来翻这一处
const ACTIVE_HIDDEN := true

signal changed()

## 战前屏只在同步开战时传入本场策略，不计入角色技能次数或存档。
var remedy_percent := 0
var run: RunState = null
var defs: Array[RunSkill] = []
## id → 还能用几次（-1 = 不限）
var uses_left: Dictionary = {}
## id → 还要走几步
var cooldowns: Dictionary = {}
## 立了旗等下一场战斗的技能 id，按用的顺序
var armed: Array[String] = []
## 躲避还剩几步（[EvadeSkill]）
var evade_left: int = 0
## P07-L1-16：id → 本趟加过的次数上限（「留一手」，休息补次数封顶 = 定义的次数 + 这里）
var caps: Dictionary = {}
## P07-L1-16：id → 本趟实际扣过几次（用、只记账、讨个价都算；旧存档没有 = 0）
var spent: Dictionary = {}


func setup(p_run: RunState, p_defs: Array[RunSkill]) -> void:
	run = p_run
	defs = p_defs
	for d in defs:
		if d == null or d.id == &"":
			continue
		if not uses_left.has(String(d.id)):
			uses_left[String(d.id)] = d.uses
		if not cooldowns.has(String(d.id)):
			cooldowns[String(d.id)] = 0


## 236：这一局不要了（[method RunState.dispose]）—— 放掉对局的引用（局 ↔ 系统互相抓着，一局放不掉）
func dispose() -> void:
	run = null


func skill(id: StringName) -> RunSkill:
	for d in defs:
		if d != null and d.id == id:
			return d
	return null


## 有主动一击的技能，按角色文件的顺序
func active_skills() -> Array[RunSkill]:
	var out: Array[RunSkill] = []
	for d in defs:
		if d != null and d.is_active():
			out.append(d)
	return out


func uses_of(id: StringName) -> int:
	return int(uses_left.get(String(id), 0))


## P07-L1-16：次数上限（定义的次数 + 本趟加过的）；不限次数的 = -1
func cap_of(id: StringName) -> int:
	var d := skill(id)
	if d == null or d.uses < 0:
		return -1
	return d.uses + int(caps.get(String(id), 0))


## P07-L1-16：本趟实际扣过几次
func spent_of(id: StringName) -> int:
	return int(spent.get(String(id), 0))


## P07-L1-16「留一手」：上限和剩余各加 [param n]。没有这个技能、不限次数返回 false、不动
func raise_cap(id: StringName, n: int = 1) -> bool:
	if n <= 0 or cap_of(id) < 0:
		return false
	caps[String(id)] = int(caps.get(String(id), 0)) + n
	uses_left[String(id)] = uses_of(id) + n
	changed.emit()
	return true


func cooldown_of(id: StringName) -> int:
	return int(cooldowns.get(String(id), 0))


func is_armed(id: StringName) -> bool:
	return armed.has(String(id))


func evading() -> bool:
	return evade_left > 0


## 现在能不能用：空串 = 能；否则是原因
func can_use(id: StringName) -> String:
	var d := skill(id)
	if d == null:
		return UiText.t("log.skill_unknown")
	if not d.is_active():
		return UiText.t("log.skill_passive") % Names.of(d)
	if run != null and run.mod07 != null and not run.mod07.on(Mod07Keys.SKILLS):
		return UiText.t("log.skill_off")     # MOD-07：主动技能关；固有被动与已立旗的不受影响
	if run != null and run.phase != RunState.Phase.ON_MAP:
		return UiText.t("log.not_on_map")
	if is_armed(id):
		return UiText.t("log.skill_armed") % Names.of(d)
	if uses_of(id) == 0:
		return UiText.t("log.skill_no_uses") % Names.of(d)
	if cooldown_of(id) > 0:
		return UiText.t("log.skill_cooldown") % [Names.of(d), cooldown_of(id)]
	return ""


## 用一次。返回空串 = 用了；否则是原因。次数与冷却在这里记账，技能自己只做自己的事
func use(id: StringName) -> String:
	var why := can_use(id)
	if why != "":
		return why
	var d := skill(id)
	why = d.activate(run)
	if why != "":
		return why
	_spend(d)
	return ""


## 136：只记账（次数减一、冷却开始），不调 activate —— 别处已经替技能做了那件事（猎手事件屏上的「脱身」）。返回空串 = 记了
func consume(id: StringName) -> String:
	var why := can_use(id)
	if why != "":
		return why
	_spend(skill(id))
	return ""


## P07-L1-04（讨个价成交）：只扣一次剩余次数 —— 不调 activate、不开冷却、不挂到下一场。没剩返回 false、不动
func spend_use(id: StringName) -> bool:
	if skill(id) == null or uses_of(id) <= 0:
		return false
	uses_left[String(id)] = uses_of(id) - 1
	spent[String(id)] = spent_of(id) + 1     # P07-L1-16
	changed.emit()
	return true


func _spend(d: RunSkill) -> void:
	if uses_of(d.id) > 0:
		uses_left[String(d.id)] = uses_of(d.id) - 1
		spent[String(d.id)] = spent_of(d.id) + 1     # P07-L1-16
	cooldowns[String(d.id)] = maxi(0, d.cooldown_steps)
	if d.arms_battle():
		armed.append(String(d.id))
	changed.emit()


## 走了一步：冷却少一步、躲避少一步
func on_step() -> void:
	var dirty := false
	for key in cooldowns.keys():
		var left := int(cooldowns[key])
		if left > 0:
			cooldowns[key] = left - 1
			dirty = true
	if evade_left > 0:
		evade_left -= 1
		dirty = true
	if dirty:
		changed.emit()


## 256：到了休息点 —— 带 [member RunSkill.rest_recharge] 的技能补次数，封顶定义的 [member RunSkill.uses]
## （P07-L1-16：再加本趟「留一手」加过的上限；满了不补、不攒）
func on_rest() -> void:
	var dirty := false
	for d in defs:
		if d == null or d.rest_recharge <= 0 or d.uses < 0:
			continue
		var now := uses_of(d.id)
		var to := maxi(now, mini(cap_of(d.id), now + d.rest_recharge))
		if to != now:
			uses_left[String(d.id)] = to
			dirty = true
	if dirty:
		changed.emit()


## 开打前：立了旗的技能依次改双方的战斗单位，旗子撤掉
func prepare_battle(me: CombatantSpec, enemy: CombatantSpec) -> void:
	var threshold := remedy_percent
	remedy_percent = 0
	if threshold != 0:
		preload("res://core/run/skills/remedy_policy.gd").apply_to(me, threshold)
	if armed.is_empty():
		return
	for id in armed:
		var d := skill(StringName(id))
		if d != null:
			d.prepare_battle(me, enemy)
	armed.clear()
	changed.emit()


func to_dict() -> Dictionary:
	var out := {"uses": uses_left.duplicate(), "cooldowns": cooldowns.duplicate(), "armed": armed.duplicate(), "evade_left": evade_left}
	if not caps.is_empty():
		out["caps"] = caps.duplicate()     # P07-L1-16
	if not spent.is_empty():
		out["spent"] = spent.duplicate()
	return out


func restore(d: Dictionary) -> void:
	for key in d.get("uses", {}):
		uses_left[String(key)] = int((d["uses"] as Dictionary)[key])
	for key in d.get("cooldowns", {}):
		cooldowns[String(key)] = int((d["cooldowns"] as Dictionary)[key])
	armed.clear()
	for id in d.get("armed", []):
		armed.append(String(id))
	evade_left = int(d.get("evade_left", 0))
	caps.clear()
	for key in d.get("caps", {}):
		caps[String(key)] = int((d["caps"] as Dictionary)[key])     # P07-L1-16：旧存档没有 = 没加过
	spent.clear()
	for key in d.get("spent", {}):
		spent[String(key)] = int((d["spent"] as Dictionary)[key])
