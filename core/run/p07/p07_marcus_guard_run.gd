## P07-L1-20：马库斯固有协防接进实战（本卡候选开关 [member GameSettings.marcus_guard] 开着才有，出发时定，旧局没有）。
##
## 规则只在 L2-19 的 [P07MarcusGuard]：有效、参战、正格挡的盾按实例成一组，主盾全额、副盾各 40%（先加后乘），
## 整组与独立来源（天生、临时、信仰层、不是盾的物品层）取高；平手照旧记独立来源。这里只做两件事：
## 判定这一局是不是马库斯本人（实际参战角色，与信仰、选牌、军功无关），以及把规则挂到他编译出来的单位上
## （[member CombatantSpec.block_rule]）。战斗内核读到的格挡与生效编号都从这一份结果来：加固 / 破绽仍只加一次，
## 庇护照旧择一，一次受击只发一次事件、只记主盾编号（副盾不另触发反伤、返耐、磨损）。敌人与其他角色不挂。
class_name P07MarcusGuardRun
extends RefCounted

const G := preload("res://core/run/faith/p07_marcus_guard.gd")

## 盾：定义带这个标签的物品层才进盾组（L2-19 A1 裁定 2：别的物品层、缺失或不明的编号都当独立来源）
const SHIELD_TAG := &"shield"


## 这名角色有没有协防（只有马库斯本人）
static func applies(ch: CharacterDef) -> bool:
	return ch != null and G.on_for(ch.id)


## 出发这一刻定这一局有没有协防：开关开着、不是教程章、实际角色是马库斯
static func start(run: RunState, trial: bool, tutorial: bool = false) -> void:
	if run != null:
		run.marcus_guard = trial and not tutorial and applies(run.character)


## 这一局的玩家单位要不要挂协防
static func active(run: RunState) -> bool:
	return run != null and run.marcus_guard and applies(run.character)


## 编译结果里哪些物品是盾：uid → true
static func shields_of(spec: CombatantSpec) -> Dictionary:
	var out := {}
	if spec == null:
		return out
	for it in spec.items:
		var ci := it as CompiledItem
		if ci.tags.has(SHIELD_TAG):
			out[ci.source_uid] = true
	return out


## 给内核的取格挡规则：每次读格挡时按单位此刻的各层重算（失效、恢复、换层都跟着变）。
## 返回 [method P07MarcusGuard.compute] 的结果，另加 `value`（= win，定点）与 `uid`（= win_uid）
static func rule_for(shields: Dictionary) -> Callable:
	return func(rt: CombatantRuntime) -> Dictionary:
		var r := G.compute(G.input_from_layers(rt.block_layers, true, shields))
		r["value"] = int(r["win"])
		r["uid"] = int(r["win_uid"])
		return r


## 编译完挂上（预览与真打同一条路）。不是马库斯、开关没开：什么也不做，原规则
static func attach(run: RunState, spec: CombatantSpec) -> void:
	if spec != null and active(run):
		spec.block_rule = rule_for(shields_of(spec))


## 不挂规则时（其他角色、敌人、关闭对照）这一单位的同一份结果：只按原规则看作「关着协防」算，给预览对照用
static func off_pick(rt: CombatantRuntime, shields: Dictionary) -> Dictionary:
	var r := G.compute(G.input_from_layers(rt.block_layers, false, shields))
	r["value"] = int(r["win"])
	r["uid"] = int(r["win_uid"])
	return r
