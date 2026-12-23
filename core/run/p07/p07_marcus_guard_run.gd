## P07-L1-20：马库斯固有协防接进实战（LIVE-MARCUS-01 起默认生效、开关已删；出发时定，教程章除外；旧局读回没有这一键 = 照原规则打完）。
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


## 出发这一刻定这一局有没有协防：不是教程章、实际角色是马库斯
static func start(run: RunState, tutorial: bool = false) -> void:
	if run != null:
		run.marcus_guard = not tutorial and applies(run.character)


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
## MARCUS-02：[param heads] = 贴着军功牌的盾（拿了【守纪】才有，[member CombatantSpec.marcus_discipline]）
static func rule_for(shields: Dictionary, heads: Dictionary = {}) -> Callable:
	return func(rt: CombatantRuntime) -> Dictionary:
		var r := G.compute(G.input_from_layers(rt.block_layers, true, shields, {}, {}, heads))
		r["value"] = int(r["win"])
		r["uid"] = int(r["win_uid"])
		return r


## 编译完挂上（预览与真打同一条路）。不是马库斯、开关没开：什么也不做，原规则
static func attach(run: RunState, spec: CombatantSpec) -> void:
	if spec != null and active(run):
		spec.block_rule = rule_for(shields_of(spec), spec.marcus_discipline)


## 不挂规则时（其他角色、敌人、关闭对照）这一单位的同一份结果：只按原规则看作「关着协防」算，给预览对照用
static func off_pick(rt: CombatantRuntime, shields: Dictionary) -> Dictionary:
	var r := G.compute(G.input_from_layers(rt.block_layers, false, shields))
	r["value"] = int(r["win"])
	r["uid"] = int(r["win_uid"])
	return r


#region A2 玩家看得见的差额
const TEXT := {
	"title": ["协防", "Guard"],
	"note": ["格挡 %s · 原规则 %s", "Block %s · normal rule %s"],
	"main": ["主盾 %s %s（全额）", "Main shield %s %s (full)"],
	"second": ["副盾 %s %s → +%s", "Second shield %s %s → +%s"],
	"seconds": ["副盾合计 %s × %s%% = %s", "Second shields %s × %s%% = %s"],
	"floor": ["守纪保底 %s（贴牌盾 %s × 120%%）", "Discipline floor %s (shield by the Phalera %s × 120%%)"],
	"group": ["盾组 %s", "Shield group %s"],
	"other": ["其他来源 %s %s", "Other source %s %s"],
	"won_group": ["生效：盾组 %s（主盾 %s）", "In effect: shield group %s (main %s)"],
	"won_other": ["当前由其他来源提供格挡：%s %s", "Block comes from another source now: %s %s"],
	"none": ["没有格挡", "No Block"],
	"rule": ["只对马库斯本人：最高的一面盾全额，其余每面按自身格挡的 40% 计入，再与其他来源取高；加固、破绽另加一次。", "Marcus only: the highest shield counts in full, every other shield adds 40% of its own Block, then the group is compared with other sources. Fortified and Exposed apply once."],
	"innate": ["天生", "Innate"],
	"temp": ["临时", "Temporary"],
	"faith": ["信仰", "Faith"],
}


static func tx(key: String) -> String:
	var row: Array = TEXT.get(key, ["", ""])
	return String(row[1] if UiText.lang == "en" else row[0])


## 一个编译结果（预览与真打同一条）此刻的协防对照：{on, value, off_value, pick, off}（value / off_value 是整点，
## 按战斗内核的取整）。没挂规则（不是马库斯、开关没开）on = false，value = off_value = 原规则
static func view_of(spec: CombatantSpec) -> Dictionary:
	if spec == null:
		return {"on": false, "value": 0, "off_value": 0, "pick": {}, "off": {}}
	var rt := CombatantRuntime.from_spec(spec, 0)
	var shields := shields_of(spec)
	var off := off_pick(rt, shields)
	var on := rt.block_rule.is_valid()
	var pick := rt.block_pick() if on else off
	return {"on": on, "value": StatMath.to_int(int(pick.get("value", 0))), "off_value": StatMath.to_int(int(off.get("value", 0))),
		"pick": pick, "off": off}


## 来源的显示名：物品层用 [param names]（uid → 名字），天生 / 临时 / 信仰用固定词
static func name_of(uid: int, id: StringName, names: Dictionary) -> String:
	if uid > 0:
		return String(names.get(uid, id))
	if String(id) == "innate" or uid == 0:
		return tx("innate")
	return String(names.get(uid, tx("temp")))


## 明细行（悬浮窗、回放、战前都用这一份）：主盾、各副盾折算、副盾合计、其他来源、生效
static func lines(pick: Dictionary, names: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if pick.is_empty() or (int(pick.get("main", -1)) < 0 and int(pick.get("other_value", 0)) <= 0):
		out.append(tx("none"))
		return out

	if int(pick.get("main", -1)) >= 0:
		out.append(tx("main") % [name_of(int(pick["main"]), pick.get("main_id", &""), names), G.shown(int(pick["main_value"]))])
		for s in pick.get("seconds", []):
			var row := s as Dictionary
			out.append(tx("second") % [name_of(int(row["uid"]), row.get("id", &""), names), G.shown(int(row["value"])), G.shown(int(row["part"]))])
		if (pick.get("seconds", []) as Array).size() > 1:
			out.append(tx("seconds") % [G.shown(int(pick["second_sum"])), int(pick.get("pct", G.SECOND_PCT)), G.shown(int(pick["second_part"]))])
		if int(pick.get("floor", 0)) > 0:
			out.append(tx("floor") % [G.shown(int(pick["floor"])), name_of(int(pick.get("floor_uid", -1)), &"", names)])
		out.append(tx("group") % G.shown(int(pick["group"])))
	if int(pick.get("other_value", 0)) > 0:
		out.append(tx("other") % [name_of(int(pick["other_uid"]), pick.get("other_id", &""), names), G.shown(int(pick["other_value"]))])
	if String(pick.get("win_from", "")) == G.WIN_GROUP:
		out.append(tx("won_group") % [G.shown(int(pick["win"])), name_of(int(pick["main"]), pick.get("main_id", &""), names)])
	elif String(pick.get("win_from", "")) == G.WIN_OTHER:
		out.append(tx("won_other") % [name_of(int(pick["other_uid"]), pick.get("other_id", &""), names), G.shown(int(pick["other_value"]))])
	return out
#endregion
