## MOD-178：科技目标追踪与结算提示分离。对照 [method GameFlow.track_tech] / [method GameFlow.tech_target_line]：
## 原写入是「同一项再点 = 取消」的切换，不看 save_meta 成没成，每次都发 changed；结算那一行直接由 [method TechTarget.line] 现算。
## 这里拆成两半：
##   [method choose] 只管写追踪目标（切换 / 设为 / 清除三种），值没变不写不发，写盘失败退回原值不发，成了才发一次 changed；
##   [method view] 只读投影：追踪值、还差什么、那一行。提示关了只是不给那一行，追踪偏好照留，还差什么照算。
## 查询不扣料、不升级、不动见识与结算；科技购买与研究效果不看提示。
class_name Mod178TechTarget
extends RefCounted

const TOGGLE := "toggle"     # 原按钮：同一项再点 = 取消
const SET := "set"           # 设为这一项（同一项再设不变）
const CLEAR := "clear"       # 清除

const NO_META := "mod178:no_meta"
const UNKNOWN := "mod178:unknown"
const READ_ONLY := "mod178:read_only"
const SAVE_FAILED := "mod178:save_failed"
const BAD_MODE := "mod178:bad_mode"


## 写追踪目标。返回 [code]{ok, why, before, after, wrote}[/code]；[code]wrote[/code] = 这次真的改了并写进盘
static func choose(f: GameFlow, id: StringName, mode: String = TOGGLE) -> Dictionary:
	var out := {"ok": false, "why": "", "before": &"", "after": &"", "wrote": false}
	if f == null or f.meta == null:
		out["why"] = NO_META
		return out
	var before := f.meta.tracked_tech
	out["before"] = before
	out["after"] = before
	if not [TOGGLE, SET, CLEAR].has(mode):
		out["why"] = BAD_MODE
		return out
	if mode != CLEAR and id != &"" and f.tech_of(id) == null:
		out["why"] = UNKNOWN
		return out
	var after: StringName = &""
	if mode == SET:
		after = id
	elif mode == TOGGLE:
		after = &"" if id == before else id
	if after == before:
		out["ok"] = true
		return out
	if not f.writable():
		out["why"] = READ_ONLY
		return out
	f.meta.tracked_tech = after
	if MetaSave.write(f.meta, f.meta_path) != OK:
		f.meta.tracked_tech = before
		out["why"] = SAVE_FAILED
		return out
	out["ok"] = true
	out["after"] = after
	out["wrote"] = true
	f.meta.changed.emit()
	return out


## 只读投影。返回 [code]{tracked, valid, maxed, short, line, hint}[/code]：
## [code]valid[/code] = 追踪的这项查得到；[code]maxed[/code] = 已满级；[code]short[/code] = [method TechTarget.shortfall]；
## [code]line[/code] = 结算那一行（[param hint_on] 关了给空，其余照算）
static func view(f: GameFlow, hint_on: bool = true) -> Dictionary:
	var out := {"tracked": &"", "valid": false, "maxed": false, "short": {}, "line": "", "hint": hint_on}
	if f == null or f.meta == null:
		return out
	var id := f.meta.tracked_tech
	out["tracked"] = id
	if id == &"":
		return out
	var def := f.tech_of(id)
	out["valid"] = def != null
	if def == null:
		return out
	out["maxed"] = TechService.next_tier(f.meta, def) == null
	out["short"] = TechTarget.shortfall(f.meta, def)
	if hint_on:
		out["line"] = TechTarget.line(f.meta, f.tech_defs, f.items, TechTarget.search_kinds(f.chapters))
	return out
