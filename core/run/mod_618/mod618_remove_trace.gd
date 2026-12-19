## MOD-618：【禁用】次数从局外买到这一局选牌时扣掉，沿路每一站的读数 —— 只读。
##
## 一条链（[method chain]）按先后：
## 1. 科技级数：[member MetaState.tech_levels]["level_remove"]（存档里存的就是它）
## 2. 派生的局外 buff：[member MetaState.tech_buffs] 里属于这项科技的那一条（不入档，由级数推算：
##    购买时 [method TechService.upgrade] 当场推、读档时 [method TechService.derive] 推）
## 3. 开局带的局外 buff：[method GameFlow.meta_buffs]（开发开关 + 科技给的）
## 4. 这一局记下的：[member RunState.meta_buffs]
## 5. 这一局的次数来源：[method RunState.buff_context] 的 level_removals（各条 buff 的 times 加起来）
## 6. 选牌时：[method LevelModule.removals_total] / removals_used / removals_left
## 不改科技、存档、次数规则。界面那一头（禁用键可见、可按）在测试 / 工具里读。
class_name Mod618RemoveTrace
extends RefCounted

const TECH := &"level_remove"
const STAGES: Array[String] = ["科技级数", "派生局外 buff", "开局 buff", "本局记下", "本局次数来源", "选牌 总 / 用 / 剩"]


static func _ours(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		if String(id).begins_with("tech_level_remove_"):
			out.append(String(id))
	return out


## 局外那半（还没开局也能读）
static func meta_part(flow: GameFlow) -> Dictionary:
	var m := flow.meta
	return {"科技级数": int(m.tech_levels.get(String(TECH), 0)), "派生局外 buff": _ours(m.tech_buffs), "开局 buff": _ours(flow.meta_buffs()),
		"见识": m.insight}


## 整条链；没开局的那几站记 null
static func chain(flow: GameFlow) -> Dictionary:
	var out := meta_part(flow)
	var run := flow.run
	if run == null:
		for k in ["本局记下", "本局次数来源", "选牌 总 / 用 / 剩"]:
			out[k] = null
		return out
	out["本局记下"] = _ours(run.meta_buffs)
	out["本局次数来源"] = sources(run)
	var lv := LevelModule.of(run)
	out["选牌 总 / 用 / 剩"] = null
	if lv != null:
		out["选牌 总 / 用 / 剩"] = [lv.removals_total(), lv.removals_used, lv.removals_left()]
	return out


## 这一局 level_removals 是哪几条 buff 给的、各给几次
static func sources(run: RunState) -> Array:
	var out: Array = []
	for id in run.meta_buffs:
		var def: RunBuffDef = run.buff_defs.get(id, null) if run.buff_defs is Dictionary else null
		if def == null:
			continue
		for e in def.effects:
			if e is LevelRemovals:
				out.append([String(id), (e as LevelRemovals).times])
	return out


## 两条链按先后第一处不同：{stage, a, b}；全同 stage = ""
static func first_split(a: Dictionary, b: Dictionary) -> Dictionary:
	for k in STAGES:
		if str(a.get(k)) != str(b.get(k)):
			return {"stage": k, "a": a.get(k), "b": b.get(k)}
	return {"stage": "", "a": null, "b": null}


## 买不了的依据（空 = 能买）
static func refuse_why(meta: MetaState, def: TechDef, defs: Array = []) -> Array[String]:
	var out: Array[String] = []
	if def == null:
		out.append("没有这项科技")
		return out
	var tier := TechService.next_tier(meta, def)
	if tier == null:
		out.append("已满级（%d 级）" % TechService.level(meta, def.id))
		return out
	for req in TechService.missing_prereqs(meta, def, defs):
		out.append("前置没点亮：%s" % String(req.id))
	if not TechService.items_complete(meta, def):
		out.append("材料没交齐")
	if meta.funds < tier.funds:
		out.append("资金 %d < %d" % [meta.funds, tier.funds])
	if meta.insight < tier.insight:
		out.append("见识 %d < %d" % [meta.insight, tier.insight])
	return out
