class_name P07EarthMemory
extends RefCounted
## P07-1F 战败后仍记得发现，由玩家选择下次是否加入（docs/collaboration/推进/发布/P07-1F.md）。
##
## 只做账号这一层与开局快照，规则仍交二线 1B [P07EarthDiscovery]：
## - 账号：[member MetaState.earth_share] `{discovered, prefer}`。旧档缺 = 未发现、未加入；只看不写。
## - 开局（[method P07EarthTrial.start]）：用账号的发现与偏好、最近已结算的局（[member MetaState.settled_runs]，
##   沿用 [constant MetaState.SETTLED_MAX]，不另存历史）建本局 1B 状态；偏好此刻拍进本局快照，之后在万神院改偏好不追改在途远征。
## - 结算（[method commit]）：和 [method MetaState.absorb] 同一次落盘。本局 1B 状态说已发现、账号还没有，才记上；
##   重复结算由 absorb 先挡掉，不再走到这里；过期的局内档由继续游戏时的「已结算 / 出发局号」对照丢掉。
## - 偏好（[method set_prefer]）：交 1B `set_prefer`（局外，run_key 空），没发现不能开。
## - 下一趟：发现过且开了偏好，有效奉大地的普通选牌时在附加区再给一次「选用」（[member RunState.earth_pref]），不用再从头试一次。

## 本局偏好快照的空值（没开偏好的局不建）
const PREF := {"prefer": false, "offer": "", "skipped": "", "joined": false}


#region 账号
static func discovered(meta: MetaState) -> bool:
	return meta != null and bool(meta.earth_share.get("discovered", false))


static func prefer(meta: MetaState) -> bool:
	return discovered(meta) and bool(meta.earth_share.get("prefer", false))


## 给 1B 的 past_runs：账号最近已结算的局（去空、去重；[param current] 是正在开的这一局，先排除）
static func past_runs(meta: MetaState, current: String = "") -> Array:
	var out: Array = []
	if meta == null:
		return out
	for id in meta.settled_runs:
		var k := String(id)
		if k.strip_edges() == "" or k == current or out.has(k):
			continue
		out.append(k)
	return out


## 账号层的 1B 状态（局外：run_key 空、没有局内字段）
static func account_state(meta: MetaState, slot: int) -> Dictionary:
	return {"save_key": P07EarthTrial.save_key(slot), "faith": "", "discovered": discovered(meta), "prefer": prefer(meta),
		"offerable": false, "run_key": "", "past_runs": past_runs(meta), "trial_run": "", "offer_window": "", "skipped_window": "", "seen": []}


## 万神院大地页的开关：交 1B `set_prefer`；成了改账号（调用方落盘）。返回 1B 的原因
static func set_prefer(meta: MetaState, slot: int, value: bool) -> String:
	if meta == null:
		return P07EarthDiscovery.REASON_INVALID
	var r := P07EarthDiscovery.advance(account_state(meta, slot), {"save_key": P07EarthTrial.save_key(slot), "run_key": "",
		"event_key": "prefer|%s" % ("on" if value else "off"), "source": "player", "kind": "set_prefer", "value": value})
	if String(r["reason"]) == P07EarthDiscovery.REASON_PREFER_SET:
		meta.earth_share = {"discovered": true, "prefer": bool((r["next"] as Dictionary)["prefer"])}
	return String(r["reason"])


## 结算：本局 1B 状态说已发现、账号还没有，就记上（不动已有的偏好，不发任何东西）。返回这一次是不是新记下
static func commit(meta: MetaState, run: RunState) -> bool:
	if meta == null or run == null or run.earth_trial.is_empty():
		return false
	if not bool(run.earth_trial.get("discovered", false)) or discovered(meta):
		return false
	meta.earth_share = {"discovered": true, "prefer": false}
	return true
#endregion


#region 本局偏好快照
## 开局时拍：发现过且开了偏好才建（其余局没有这个键 = 走 1B 的自然入口）
static func snapshot(meta: MetaState) -> Dictionary:
	if not prefer(meta):
		return {}
	var p := PREF.duplicate()
	p["prefer"] = true
	return p


## 本局开局时开着偏好
static func preferred(run: RunState) -> bool:
	return run != null and bool(run.earth_pref.get("prefer", false))


## 本局选用了
static func joined(run: RunState) -> bool:
	return preferred(run) and bool(run.earth_pref.get("joined", false))


## 普通选牌时机：开着偏好、有效奉大地、还没选用、这一时机没跳过 → 给。返回窗口键（不给 = 空串）
static func offer(run: RunState, w: String) -> String:
	if not preferred(run) or w == "" or joined(run) or run.active_faith_id() != TempLayers.EARTH:
		return ""
	if w == String(run.earth_pref.get("skipped", "")):
		return ""
	run.earth_pref["offer"] = w
	return w


## 选用 / 跳过（窗口键要和给的那一刻对上）。返回原因（沿用 1B 的原因串）
static func answer(run: RunState, w: String, accept: bool) -> String:
	if not preferred(run):
		return P07EarthDiscovery.REASON_NO_OFFER
	if w == "" or w != String(run.earth_pref.get("offer", "")):
		return P07EarthDiscovery.REASON_STALE_WINDOW
	run.earth_pref["offer"] = ""
	if not accept:
		run.earth_pref["skipped"] = w
		return P07EarthDiscovery.REASON_SKIPPED
	if run.active_faith_id() != TempLayers.EARTH:
		return P07EarthDiscovery.REASON_NOT_EARTH
	run.earth_pref["joined"] = true
	return P07EarthDiscovery.REASON_ACCEPTED


## 改信离开大地：选用失效、给着的那一时机作废（和 1B 对试用的处理一样）
static func on_faith(run: RunState) -> void:
	if not preferred(run) or run.active_faith_id() == TempLayers.EARTH:
		return
	run.earth_pref["joined"] = false
	run.earth_pref["offer"] = ""


## 读档：只认这几个键和类型，坏了当没有。
## QA-Earth-Discovery 1F: prefer must be a real bool true, and this run's 1B state [param trial] must also say
## discovered + prefer (the snapshot taken at departure); if the two disagree the run has no preference.
static func load_pref(raw: Variant, trial: Dictionary = {}) -> Dictionary:
	if not (raw is Dictionary) or typeof((raw as Dictionary).get("prefer")) != TYPE_BOOL or not bool((raw as Dictionary)["prefer"]):
		return {}
	if typeof(trial.get("prefer")) != TYPE_BOOL or not bool(trial["prefer"]) or typeof(trial.get("discovered")) != TYPE_BOOL or not bool(trial["discovered"]):
		return {}
	var d: Dictionary = raw
	var p := PREF.duplicate()
	p["prefer"] = true
	p["offer"] = String(d["offer"]) if d.get("offer") is String else ""
	p["skipped"] = String(d["skipped"]) if d.get("skipped") is String else ""
	p["joined"] = typeof(d.get("joined")) == TYPE_BOOL and bool(d["joined"])
	return p
#endregion
