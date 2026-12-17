## MOD-04 A1：现有 16 个局内模块开关的有效清单（只读）。每项：稳定 ID、配置值、配置结论与原因、运行值与原因、硬依赖、生效点。
## 复用 [member GameSettings.module_switches]（各存档共用的配置）与 [method RunState.module_status]（这一局实际），不另建注册：
## 本类不装、不停任何模块，只解析与报告。
##
## 配置结论按共用规则：省略或 true = 跟章节 / 难度清单；false = 关；不是布尔值 = 关（原因 bad，不暗开）。
## 硬依赖不在或关着 = 关（原因 missing:<依赖>）；依赖成环 = 环上各项都关（原因 cycle）；宿主报告缺服务 = 关（原因 service）。
## 现有 16 项彼此没有硬依赖（关掉任何一项，其余都能表达自己的规则），[constant DEPS] 为空；解析器对注入的依赖表照样诊断，
## 供后续卡登记新项时复用。不认识的键原样留在 `unknown` 里报告，不丢、不解释。
class_name RunModuleManifest
extends RefCounted

## 键表版本：供 07、10、13、14 取用时核对
const VERSION := 1

## 标准模块（[method RunModules.standard] 的顺序）与难度机制
const STANDARD: Array[StringName] = [&"safe", &"node_storage", &"crafting", &"buff", &"altar", &"countdown", &"belt", &"wear",
	&"growth", &"honor", &"commission", &"meal", &"level", &"food"]
const MECHANICS: Array[StringName] = [&"hunters", &"erosion"]

## 硬依赖（id → [依赖 id]）。现有 16 项：无
const DEPS := {}

## 生效点：开局与正式续玩按当前共用设置；开发面板在两次操作之间即时切换（暂停 / 恢复 / 首次启用）
const AT_FOLLOW := "follow"

const R_ON := ""
const R_OFF := "off"
const R_BAD := "bad"
const R_MISSING := "missing:"
const R_CYCLE := "cycle"
const R_SERVICE := "service"
## 运行侧（[method RunState.module_status] 的原因原样带出）
const R_NOT_INSTALLED := "not_installed"
const R_DISABLED := "disabled"
const R_PAUSED := "paused"
const R_NO_RUN := "no_run"


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(STANDARD)
	out.append_array(MECHANICS)
	return out


## 配置层解析。[param raw]：共用设置里的 module_switches 原值（可含坏值、未知键）；[param bad]：读设置时被判为坏值的键
## （[member GameSettings.module_switch_bad]）；[param deps]：硬依赖表；[param services]：宿主报告缺的服务 {id: false}。
## 返回 {"rows": {id: {configured, on, reason, deps}}, "unknown": {键: 原值}}
static func resolve(raw: Dictionary, bad: Dictionary = {}, deps: Dictionary = DEPS, services: Dictionary = {}, known: Array = []) -> Dictionary:
	var keys: Array[StringName] = ids()
	for k in known:
		if not keys.has(StringName(String(k))):
			keys.append(StringName(String(k)))
	var table_rows := {}
	for id in keys:
		var key := String(id)
		var has := raw.has(key)
		var v: Variant = raw.get(key, null)
		var row := {"configured": v if has else null, "on": true, "reason": R_ON, "deps": _deps_of(deps, id)}
		if bad.has(key):
			row["configured"] = bad[key]
			row["on"] = false
			row["reason"] = R_BAD
		elif has and not v is bool:
			row["on"] = false
			row["reason"] = R_BAD
		elif has and not bool(v):
			row["on"] = false
			row["reason"] = R_OFF
		elif services.has(key) and not bool(services[key]):
			row["on"] = false
			row["reason"] = R_SERVICE
		table_rows[id] = row
	# 依赖成环：环上各项都关
	for id in table_rows:
		if String(table_rows[id]["reason"]) == R_ON and _in_cycle(deps, id):
			table_rows[id]["on"] = false
			table_rows[id]["reason"] = R_CYCLE
	# 依赖关着或不存在：关（逐层传递，不暗开依赖）
	var changed := true
	while changed:
		changed = false
		for id in table_rows:
			if not bool(table_rows[id]["on"]):
				continue
			for d in table_rows[id]["deps"]:
				var dk := StringName(String(d))
				if not table_rows.has(dk) or not bool(table_rows[dk]["on"]):
					table_rows[id]["on"] = false
					table_rows[id]["reason"] = R_MISSING + String(d)
					changed = true
					break
	var unknown := {}
	for k in raw:
		if not table_rows.has(StringName(String(k))):
			unknown[k] = raw[k]
	return {"rows": table_rows, "unknown": unknown}


static func _deps_of(deps: Dictionary, id: StringName) -> Array:
	var v: Variant = deps.get(id, deps.get(String(id), []))
	return (v as Array).duplicate() if v is Array else []


static func _in_cycle(deps: Dictionary, start: StringName) -> bool:
	var stack: Array = _deps_of(deps, start)
	var seen := {}
	while not stack.is_empty():
		var d := StringName(String(stack.pop_back()))
		if d == start:
			return true
		if seen.has(d):
			continue
		seen[d] = true
		stack.append_array(_deps_of(deps, d))
	return false


## 可导出的有效清单：配置层 + 这一局的运行值（没有在进行的一局 = no_run）
static func rows(settings: GameSettings, run: RunState = null) -> Array:
	var r := resolve(settings.module_switches if settings != null else {}, settings.module_switch_bad if settings != null else {})
	var out: Array = []
	var playing := run != null and not run.is_over()
	for id in ids():
		var c: Dictionary = r["rows"][id]
		var row := {"id": String(id), "configured": c["configured"], "config_on": c["on"], "config_reason": c["reason"],
			"deps": c["deps"], "at": AT_FOLLOW, "runtime": false, "runtime_reason": R_NO_RUN}
		if playing:
			var st := run.module_status(id)
			row["runtime"] = bool(st["enabled"])
			row["runtime_reason"] = String(st["reason"])
		out.append(row)
	var bad: Dictionary = settings.module_switch_bad if settings != null else {}
	for k in r["unknown"]:
		out.append({"id": String(k), "configured": bad.get(k, r["unknown"][k]), "config_on": false, "config_reason": "unknown", "deps": [], "at": "", "runtime": false, "runtime_reason": ""})
	return out


## 07、10、13、14 共用的最小接口：规则层只读这一份本局事实，不读开发设置。
## {"version": 版本, "on": {id: bool}, "reason": {id: 原因}}；没有进行中的一局时全关、原因 no_run。
static func view(run: RunState) -> Dictionary:
	var on := {}
	var why := {}
	var playing := run != null and not run.is_over()
	for id in ids():
		var st: Dictionary = run.module_status(id) if playing else {"enabled": false, "reason": R_NO_RUN}
		on[String(id)] = bool(st["enabled"])
		why[String(id)] = String(st["reason"])
	return {"version": VERSION, "on": on, "reason": why}


## 单项查询（预览与提交各查一次，宿主提交前复核）
static func is_on(run: RunState, id: StringName) -> bool:
	return run != null and not run.is_over() and bool(run.module_status(id)["enabled"])


## 清单的 Markdown 表（开发工具与交件证据用）
static func table(list: Array) -> String:
	var lines: Array[String] = ["| ID | 配置值 | 配置结论 | 原因 | 运行 | 运行原因 | 硬依赖 | 生效点 |", "|---|---|---|---|---|---|---|---|"]
	for row in list:
		var conf: Variant = row["configured"]
		lines.append("| `%s` | %s | %s | %s | %s | %s | %s | %s |" % [row["id"], "（省略）" if conf == null else JSON.stringify(conf),
			"开" if bool(row["config_on"]) else "关", String(row["config_reason"]) if String(row["config_reason"]) != "" else "—",
			"开" if bool(row["runtime"]) else "关", String(row["runtime_reason"]) if String(row["runtime_reason"]) != "" else "—",
			", ".join(row["deps"]) if not (row["deps"] as Array).is_empty() else "无", String(row["at"])])
	return "\n".join(lines)
