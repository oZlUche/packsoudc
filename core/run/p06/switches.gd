## MOD-01 战败保护分开运行（docs/collaboration/推进/发布/功能开关与背包决策.md#m01）：P06 的七项保护玩法各自一个稳定开关。
##
## - 组合入口（[method GameFlow.begin]）出发时读一次配置、验依赖，给这一局拍快照（[member RunState.p06_switches]）；
##   同局续玩、结算、回放都用快照。改设置下一趟才生效。
## - 设置文件里的独立键（[member GameSettings.p06_switches]）优先；没有独立键时，旧总开关 `p06_entrust` 按旧含义迁移一次
##   （只管它原来管的三项：远程托付、遗失包裹、试发）；都没有取默认值。默认值 = 现行行为，不改正式默认。
## - 值不是布尔：候选项不启用，正式项取默认（兼容）。缺服务只停相关那一项并写原因，不暗开别的项。
## - 各项之间没有硬依赖：远程托付和免费点托付只依赖同一个保管服务（[SafeModule]），扩容只改保管服务的容量。
class_name P06Switches
extends RefCounted

const FREE := "p06.free_entrust"
const REMOTE := "p06.remote_entrust"
const CAPACITY := "p06.entrust_capacity"
const BOX := "p06.sacrifice_box"
const HOMING := "p06.homing_pack"
const PARCEL := "p06.lost_parcel"
const TRIAL := "p06.trial_grant"
const IDS: Array[String] = [FREE, REMOTE, CAPACITY, BOX, HOMING, PARCEL, TRIAL]

## 旧总开关的键（设置文件、旧远征存档 `p06_parcel`）
const LEGACY_KEY := "p06_entrust"
## 硬依赖的服务名（缺了只停用到它的项）
const SAFE := "safe"
const META := "meta"
const DEFS := "item_defs"

## 每项：默认、是否候选（旧总开关管的）、硬依赖、负责模块、持久化字段、关掉时怎样
const SPECS := {
	FREE: {"default": true, "candidate": false, "needs": [SAFE], "owner": "SafeModule.entrust_at",
		"persist": "run.modules.safe", "off": "免费撤离点不再开托付；已交出的照旧结算"},
	REMOTE: {"default": false, "candidate": true, "needs": [SAFE], "owner": "SafeModule.remote_*",
		"persist": "run.modules.safe.remote_used", "off": "信使背囊右键不给远程托付；已送出的照旧"},
	CAPACITY: {"default": true, "candidate": false, "needs": [META], "owner": "GameFlow.safe_size",
		"persist": "meta.safe_bonus", "off": "保管用基础容量；科技等级照留，续玩的旧格子不裁"},
	BOX: {"default": true, "candidate": false, "needs": [], "owner": "RunResult.settle",
		"persist": "-", "off": "牺牲匣当普通包：匣里的东西和匣子都按普通损失"},
	HOMING: {"default": true, "candidate": false, "needs": [], "owner": "RunResult.settle",
		"persist": "-", "off": "旧背包当普通包：丢下或战败按普通损失"},
	PARCEL: {"default": false, "candidate": true, "needs": [META], "owner": "P06MapParcels / P06ParcelTrip",
		"persist": "meta.map_parcels", "off": "不生成新包和线索；旧未开包冻结（照占独有，不显示、不取、不被覆盖）"},
	TRIAL: {"default": false, "candidate": true, "needs": [DEFS], "owner": "GameFlow._grant_trial_bags",
		"persist": "-", "off": "开局不发试验包"},
}

## 原因（迁移来的旧值在 [member GameSettings.p06_switches] 里，原因写 set，另见 [method GameSettings.from_dict]）
const WHY_DEFAULT := "default"
const WHY_SET := "set"
const WHY_LEGACY := "legacy"
const WHY_BAD := "bad_value"
const WHY_MISSING := "missing:"


static func default_of(id: String) -> bool:
	return bool(SPECS[id]["default"]) if SPECS.has(id) else false


## 设置文件里这一项配的值：{value: bool, why}（还没看服务）
static func configured(settings: GameSettings, id: String) -> Dictionary:
	if settings == null or not SPECS.has(id):
		return {"value": default_of(id), "why": WHY_DEFAULT}
	var own: Dictionary = settings.p06_switches
	if own.has(id):
		var v: Variant = own[id]
		if v is bool:
			return {"value": v, "why": WHY_SET}
		return {"value": false if bool(SPECS[id]["candidate"]) else default_of(id), "why": WHY_BAD}
	if bool(SPECS[id]["candidate"]) and settings.p06_entrust:
		return {"value": true, "why": WHY_LEGACY}     # 只有旧总开关（旧调用方、旧测试直接设它）：按旧含义
	return {"value": default_of(id), "why": WHY_DEFAULT}


## 组合入口：读一次配置、验服务，返回每项的 {value（配的）, on（实际）, why}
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


## 快照（存进远征存档）：{id: bool}
static func snapshot(resolved: Dictionary) -> Dictionary:
	var out := {}
	for id in IDS:
		out[id] = bool((resolved.get(id, {}) as Dictionary).get("on", default_of(id)))
	return out


## 读存档里的快照；旧远征存档没有快照时，按旧 `p06_parcel`（出发时的总开关）补：候选三项跟它，正式四项照默认
static func read_snapshot(raw: Variant, legacy_on: bool) -> Dictionary:
	var out := {}
	var d: Dictionary = raw if raw is Dictionary else {}
	for id in IDS:
		var v: Variant = d.get(id, null)
		if v is bool:
			out[id] = v
		elif bool(SPECS[id]["candidate"]):
			out[id] = legacy_on if d.is_empty() else false
		else:
			out[id] = default_of(id)
	return out


## 快照里这一项开没开（快照空 = 全按默认）
static func on_in(snap: Dictionary, id: String) -> bool:
	var v: Variant = snap.get(id, null)
	return v if v is bool else default_of(id)


## 开发设置 / 测试注入：直接写独立键（不写盘，调用方存）
static func inject(settings: GameSettings, id: String, value: Variant) -> void:
	if settings == null or not SPECS.has(id):
		return
	if value == null:
		settings.p06_switches.erase(id)
	else:
		settings.p06_switches[id] = value


## 开发设置的表：每项 [id, 配的, 实际, 原因]（[param snap] 给了就用这一局的实际值）
static func report(settings: GameSettings, snap: Dictionary = {}, services: Dictionary = {}) -> Array:
	var r := resolve(settings, services)
	var rows := []
	for id in IDS:
		var e: Dictionary = r[id]
		rows.append([id, bool(e["value"]), on_in(snap, id) if not snap.is_empty() else bool(e["on"]), String(e["why"])])
	return rows


## 旧设置文件只有总开关 `p06_entrust`（没有独立键）：按旧含义迁移一次，只给它原来管的候选三项
static func migrate(old_on: bool) -> Dictionary:
	var out := {}
	for id in IDS:
		if bool(SPECS[id]["candidate"]):
			out[id] = old_on
	return out
