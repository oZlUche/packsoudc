## MOD-03 信仰独立开关和实局接入（docs/collaboration/推进/发布/功能开关与背包决策.md#m03）：
## 大地、狩猎、日神的实局试用与万神院演练入口各自一个稳定开关；普通赐福、既有选牌不归这里管（照常）。
##
## - 实局试用（出发时定）：组合入口（[method GameFlow.begin]）读一次配置、验依赖，给这一局拍快照（[member RunState.faith_switches]）；
##   同局续玩、结算、回放用快照，改设置下一趟才生效。
## - 演练入口（营地里随开随看）：按此刻配置。
## - 设置文件里的独立键（[member GameSettings.faith_switches]）优先；没有独立键时旧 `earth_trial` 只作兼容输入（原来它一个开关全管）；
##   都没有取默认（全关 = 现行默认）。值不是布尔：不启用。缺依赖只停那一项并写原因，不暗开别的项。
## - 各项之间没有硬依赖：关掉大地不影响狩猎、日神；关掉试用不影响同一位神的演练。
class_name P07FaithSwitches
extends RefCounted

const EARTH_TRIAL := "faith.earth.trial"
const EARTH_AVOID := "faith.earth.avoid"
const HUNT_TRIAL := "faith.hunt.trial"
const SUN_TRIAL := "faith.sun.trial"
const EARTH_PRACTICE := "faith.earth.practice"
const HUNT_PRACTICE := "faith.hunt.practice"
const SUN_PRACTICE := "faith.sun.practice"
const CATALOG := "faith.catalog"
const IDS: Array[String] = [EARTH_TRIAL, EARTH_AVOID, HUNT_TRIAL, SUN_TRIAL, EARTH_PRACTICE, HUNT_PRACTICE, SUN_PRACTICE, CATALOG]
## 出发快照里的那几项（实局）
const RUN_IDS: Array[String] = [EARTH_TRIAL, EARTH_AVOID, HUNT_TRIAL, SUN_TRIAL]

## 旧总开关（设置文件里的键）
const LEGACY_KEY := "earth_trial"
## 硬依赖（缺了只停用到它的项）
const DEF_EARTH := "def:earth"
const DEF_HUNT := "def:hunt"
const DEF_SUN := "def:sun"
const SHIELDS := "earth_shields"

## 每项：硬依赖、负责模块、持久化、关掉时怎样（默认都关 = 现行默认）
const SPECS := {
	EARTH_TRIAL: {"needs": [DEF_EARTH], "owner": "P07EarthTrial / P07EarthEvents / P07EarthMemory / P07AltarPreview",
		"persist": "run.earth_trial, meta.earth_share", "off": "不附「分担防护」试用；万神院不给大地偏好行；神坛不给大地改信行；账号发现与偏好原样留着"},
	EARTH_AVOID: {"needs": [DEF_EARTH], "owner": "P07EarthAvoid", "persist": "meta.earth_avoid, run.earth_avoid",
		"off": "万神院不给「下次暂避」；已选的原样留着，下一趟不复制进来"},
	HUNT_TRIAL: {"needs": [DEF_HUNT], "owner": "P07HuntRun / GameFlow.faith_ready", "persist": "run.hunt_run, meta.hunt_share, meta.visiting",
		"off": "不给新的狩猎拜访与分标试用；已确认的拜访照原承诺带完这一趟"},
	SUN_TRIAL: {"needs": [DEF_SUN], "owner": "P07SunRun", "persist": "run.sun_run, meta.sun_share", "off": "不给借明线索与试用；偏好原样留着"},
	EARTH_PRACTICE: {"needs": [SHIELDS], "owner": "P07PantheonPlay(earth) / PantheonPanel 免费试摆", "persist": "-", "off": "目录不列大地行，万神院页不给「免费试摆」"},
	HUNT_PRACTICE: {"needs": [DEF_HUNT], "owner": "P07PantheonPlay(hunt)", "persist": "-", "off": "目录不列狩猎行"},
	SUN_PRACTICE: {"needs": [DEF_SUN], "owner": "P07PantheonPlay(sun)", "persist": "-", "off": "目录不列日神行"},
	CATALOG: {"needs": [], "owner": "P07PantheonPlay / P07PantheonGroups（无信者、先手与分组里的其余角色行）", "persist": "-",
		"off": "目录不列其余角色行；三神各行仍按自己的开关"},
}

const WHY_DEFAULT := "default"
const WHY_SET := "set"
const WHY_LEGACY := "legacy"
const WHY_BAD := "bad_value"
const WHY_MISSING := "missing:"


## 设置文件里这一项配的值：{value, why}
static func configured(settings: GameSettings, id: String) -> Dictionary:
	if settings == null or not SPECS.has(id):
		return {"value": false, "why": WHY_DEFAULT}
	var own: Dictionary = settings.faith_switches
	if own.has(id):
		var v: Variant = own[id]
		return {"value": v, "why": WHY_SET} if v is bool else {"value": false, "why": WHY_BAD}
	if settings.earth_trial:
		return {"value": true, "why": WHY_LEGACY}     # 旧总开关（只作兼容输入）
	return {"value": false, "why": WHY_DEFAULT}


## 读一次配置并验依赖：{id: {value, on, why}}；[param services] 缺的键当作在
static func resolve(settings: GameSettings, services: Dictionary = {}) -> Dictionary:
	var out := {}
	for id in IDS:
		var c := configured(settings, id)
		var on := bool(c["value"])
		var why := String(c["why"])
		if on:
			for need in SPECS[id]["needs"]:
				if services.has(need) and not bool(services[need]):
					on = false
					why = WHY_MISSING + String(need)
					break
		out[id] = {"value": bool(c["value"]), "on": on, "why": why}
	return out


static func on_now(settings: GameSettings, id: String, services: Dictionary = {}) -> bool:
	return bool((resolve(settings, services).get(id, {}) as Dictionary).get("on", false))


## 出发快照（只取实局几项）
static func snapshot(resolved: Dictionary) -> Dictionary:
	var out := {}
	for id in RUN_IDS:
		out[id] = bool((resolved.get(id, {}) as Dictionary).get("on", false))
	return out


## 读存档里的快照；旧远征存档没有快照：按出发时那一个总开关补（大地试用状态非空 = 当时开着）
static func read_snapshot(raw: Variant, legacy_on: bool) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := {}
	for id in RUN_IDS:
		var v: Variant = d.get(id, null)
		out[id] = v if v is bool else (legacy_on if d.is_empty() else false)
	return out


static func on_in(snap: Dictionary, id: String) -> bool:
	var v: Variant = snap.get(id, null)
	return v if v is bool else false


## 开发设置 / 测试注入：写独立键（null = 去掉）
static func inject(settings: GameSettings, id: String, value: Variant) -> void:
	if settings == null or not SPECS.has(id):
		return
	if value == null:
		settings.faith_switches.erase(id)
	else:
		settings.faith_switches[id] = value


## 开发设置的表：每项 [id, 配的, 实际, 原因]（[param snap] 给了，实局几项用这一局的值）
static func report(settings: GameSettings, snap: Dictionary = {}, services: Dictionary = {}) -> Array:
	var r := resolve(settings, services)
	var rows := []
	for id in IDS:
		var e: Dictionary = r[id]
		var actual := on_in(snap, id) if not snap.is_empty() and RUN_IDS.has(id) else bool(e["on"])
		rows.append([id, bool(e["value"]), actual, String(e["why"])])
	return rows


## 旧设置文件只有 `earth_trial`（没有独立键）：按旧含义迁移一次（它原来一个开关全管）
static func migrate(old_on: bool) -> Dictionary:
	var out := {}
	for id in IDS:
		out[id] = old_on
	return out
