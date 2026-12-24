class_name P07EarthTrial
extends RefCounted
## P07-1E 在普通选牌时试用「分担防护」（docs/collaboration/推进/发布/P07-1E.md）。
##
## 一线只做接线：状态推进全交二线 1B [P07EarthDiscovery]（纯函数），数值全交二线 1A [P07EarthShare]（只读预览）。
## - 状态：[member RunState.earth_trial] 存 1B 的整份状态（档键 = 存档槽，远征键 = 本局 run_id），随局内档走；
##   出发时候选开关开着才建（[method start]），旧局没有这个键 = 旧路径，什么都不变。跨趟记录与长期偏好归 1F，这里不写局外。
## - 普通传递：1D 收下的真实战斗事件（[P07EarthEvents]）按原战斗身份交给 1B（`transfer`，mode = normal），1B 记「可试用」。
## - 选牌：下一次已有的普通选牌（不是质变、初种、甄选、改信重选）时交 `pick_window`（窗口键 = 第几次普通选牌，重选不变），
##   1B 说给就在选牌框下面附一块可跳过的试用。跳过同一时机不重弹；接受后本趟有效。
## - 生效：编译时（[method RunState.compile_player]）本趟接受了试用且有效奉大地，就用 1A 按当前布局重算，
##   把每个支柱来源自己的那份额外格挡挪给原规则选出的邻盾一次（[method shared_grants]），不在原加成上叠。
##   移动、目标休眠、改信每次编译都重新判断；改信交 1B `faith_change`，旧确认失效。
## - 发现：试用后的真实战斗里目标确实因试用多得了防护，1D 事件带 mode = trial 交给 1B，首次才算新发现。

const PILLAR := &"pillar"
const TOOL_DRAG := "drag"
const TOOL_LAYOUT := "layout"


#region 状态
## 出发时（候选开关开着）建这一局的 1B 状态并交 `run_start`。
## P07-1F：[param meta] 给了就带上账号的发现与偏好、最近已结算的局（[P07EarthMemory]），偏好此刻拍进本局快照
static func start(run: RunState, slot: int, meta: MetaState = null) -> void:
	if run == null:
		return
	var s := {"save_key": save_key(slot), "faith": String(run.active_faith_id()), "discovered": P07EarthMemory.discovered(meta),
		"prefer": P07EarthMemory.prefer(meta), "offerable": false, "run_key": "", "past_runs": P07EarthMemory.past_runs(meta, run.run_id),
		"trial_run": "", "offer_window": "", "skipped_window": "", "seen": []}
	var r := P07EarthDiscovery.advance(s, {"save_key": s["save_key"], "run_key": run.run_id, "event_key": "run|" + run.run_id,
		"source": "run", "kind": "run_start"})
	run.earth_trial = r["next"] if r["next"] != null else {}
	run.earth_pref = P07EarthMemory.snapshot(meta) if not run.earth_trial.is_empty() else {}


## 出发时记下这一局开没开拖盾预览、背包试摆。都没开、也没有「分担防护」的局不记（存档不多键）
static func set_tools(run: RunState, drag: bool, layout: bool) -> void:
	if run == null:
		return
	run.earth_tools = {TOOL_DRAG: drag, TOOL_LAYOUT: layout} if drag or layout or not run.earth_trial.is_empty() else {}


## 这一局的 [param tool]（[constant TOOL_DRAG] / [constant TOOL_LAYOUT]）开着没有。没记过的局（拆开关之前出发的）照旧看「分担防护」的状态
static func tool_open(run: RunState, tool: String) -> bool:
	if run == null or run.is_over():
		return false
	if run.earth_tools.is_empty():
		return not run.earth_trial.is_empty() and String(run.earth_trial.get("run_key", "")) == run.run_id
	return bool(run.earth_tools.get(tool, false))


## 读档：认不全的当没记过
static func load_tools(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).get(TOOL_DRAG, null) is bool or not (raw as Dictionary).get(TOOL_LAYOUT, null) is bool:
		return {}
	return {TOOL_DRAG: raw[TOOL_DRAG], TOOL_LAYOUT: raw[TOOL_LAYOUT]}


static func save_key(slot: int) -> String:
	return "slot:%d" % slot


## 交一个事件给 1B；有下一状态就换上。返回 1B 的结果
static func step(run: RunState, kind: String, source: String, event_key: String, fields: Dictionary = {}) -> Dictionary:
	if run == null or run.earth_trial.is_empty():
		return {"reason": "", "next": null, "new_discovery": false}
	var ev := {"save_key": String(run.earth_trial.get("save_key", "")), "run_key": run.run_id, "event_key": event_key,
		"source": source, "kind": kind}
	ev.merge(fields, true)
	var r := P07EarthDiscovery.advance(run.earth_trial, ev)
	if r["next"] != null:
		run.earth_trial = r["next"]
	return r


## 本趟接受了试用、还在这一趟、有效奉大地
static func active(run: RunState) -> bool:
	if run == null or run.earth_trial.is_empty():
		return false
	if run.active_faith_id() != TempLayers.EARTH or String(run.earth_trial.get("run_key", "")) != run.run_id:
		return false
	var t := String(run.earth_trial.get("trial_run", ""))
	return (t != "" and t == run.run_id) or P07EarthMemory.joined(run)     # P07-1F：发现过、开了偏好、这一趟选用了


## 改信（[signal RunState.faith_changed]）：交 1B，奉的不是大地了就停用、旧确认失效
static func on_faith(run: RunState) -> void:
	if run == null or run.earth_trial.is_empty() or String(run.earth_trial.get("run_key", "")) != run.run_id:
		return
	P07EarthMemory.on_faith(run)     # P07-1F
	var faith := String(run.active_faith_id())
	if faith == String(run.earth_trial.get("faith", "")):
		return
	step(run, "faith_change", "run", "faith|%d|%s" % [(run.earth_trial.get("seen", []) as Array).size(), faith], {"faith": faith})
#endregion


#region 编译
## 试用生效时的大地守护分配：每个支柱来源交 1A 预览（开），说 shared 就把这一来源的几条换成预览后的值
## （自己 0、邻盾 +原来 + 自己那份），另记 trial = true、extra = 邻盾因试用多得的值；其余来源原样
static func shared_grants(board: GridInventory, fighters: Array[int], dormant: Dictionary, grants: Array) -> Array:
	var done := {}
	var out: Array = []
	for g in grants:
		var from := int((g as Dictionary)["from"])
		if done.has(from):
			if done[from] != null:
				continue     # 这一来源已经整份换过
			out.append(g)
			continue
		if StringName(String(g.get("role", ""))) != PILLAR:
			done[from] = null
			out.append(g)
			continue
		var p := P07EarthShare.preview(board, fighters, dormant, from, true)
		if String(p["reason"]) != P07EarthShare.REASON_SHARED:
			done[from] = null
			out.append(g)
			continue
		done[from] = true
		var before: Dictionary = p["before"]
		var after: Dictionary = p["after"]
		for uid in after:
			out.append({"from": from, "to": int(uid), "amount": int(after[uid]), "role": String(g.get("role", "")), "trial": true,
				"extra": maxi(0, int(after[uid]) - int(before.get(uid, 0)))})
	return out
#endregion


#region 战后
## 1D 收下的这一场事件交给 1B（按原战斗身份，同一结果再交 1B 认得是重复）。返回这一场有没有新发现
static func on_battle(run: RunState, events: Array) -> bool:
	var found := false
	for ev in events:
		var e := ev as Dictionary
		var trial := String(e.get("mode", "normal")) == "trial"
		var gain := int(e.get("extra", 0)) if trial else int(e.get("to_gain", 0))
		var r := step(run, "transfer", "battle", String(e["key"]), {"mode": "trial" if trial else "normal", "faith": String(e.get("faith", "")),
			"settled": true, "to_other": int(e.get("from", 0)) != int(e.get("to", 0)), "borrowed": false, "gain": gain})
		found = found or bool(r["new_discovery"])
	return found


## 这一局结束：交 `run_end`（胜负都留发现，本趟试用清掉）
static func on_end(run: RunState, won: bool) -> void:
	if run == null or run.earth_trial.is_empty() or String(run.earth_trial.get("run_key", "")) != run.run_id:
		return
	step(run, "run_end", "run", "end|" + run.run_id, {"result": "win" if won else "lose"})
#endregion


#region 选牌
## 普通选牌时机的窗口键（第几次普通选牌；重选、收起再开都不变）。不是普通选牌返回空串
static func window_of(level: LevelModule) -> String:
	if level == null:
		return ""
	var pick := level.current_pick()
	if pick.is_empty() or bool(pick.get("qual", false)) or bool(pick.get("seed", false)) or bool(pick.get("convert", false)):
		return ""
	return "pick|%d" % level.picks_done


## 到了一次普通选牌：交 `pick_window`。这一时机要附试用返回窗口键，否则空串
static func offer(run: RunState) -> String:
	if run == null or run.earth_trial.is_empty():
		return ""
	var w := window_of(LevelModule.of(run))
	if w == "" or String(run.earth_trial.get("run_key", "")) != run.run_id:
		return ""
	if P07EarthMemory.preferred(run):
		return P07EarthMemory.offer(run, w)     # P07-1F：发现过且开了偏好，直接给「选用」，不再走自然入口
	if String(run.earth_trial.get("offer_window", "")) != w:
		step(run, "pick_window", "pick", "window|" + w, {"window_key": w})
	return w if String(run.earth_trial.get("offer_window", "")) == w else ""


## 跳过 / 接受（[param w] = 附试用那一刻的窗口键）。返回 1B 的原因
static func answer(run: RunState, w: String, accept: bool) -> String:
	if P07EarthMemory.preferred(run):
		return P07EarthMemory.answer(run, w, accept)     # P07-1F
	var kind := "accept" if accept else "skip"
	return String(step(run, kind, "player", "%s|%s" % [kind, w], {"window_key": w})["reason"])


## 当前摆法下试用会怎样：每个能分出去的支柱来源一条 {from, to, from_def, to_def, from_cell, to_cell, self_before, self_after, to_before, to_after}
static func preview_rows(run: RunState) -> Array:
	var out: Array = []
	if run == null or run.board == null:
		return out
	var spec := run.compile_player(true)
	if spec == null or spec.earth_input.is_empty():
		return out     # 不是有效奉大地
	var fighters: Array[int] = []
	fighters.assign(spec.earth_input["fighters"])
	var dormant: Dictionary = spec.earth_input["dormant"]
	for uid in fighters:
		var inst := run.board.get_item(uid)
		if StringName(String(TempLayers.of(inst).get("kind", ""))) != TempLayers.EARTH_GUARD:
			continue
		var p := P07EarthShare.preview(run.board, fighters, dormant, uid, true)
		if String(p["reason"]) != P07EarthShare.REASON_SHARED:
			continue
		var to := int(p["target_uid"])
		var b := run.board.get_item(to)
		out.append({"from": uid, "to": to, "from_def": String(inst.def.id), "to_def": String(b.def.id), "from_name": Names.of(inst.def), "to_name": Names.of(b.def),
			"from_cell": [inst.origin.x, inst.origin.y], "to_cell": [b.origin.x, b.origin.y],
			"self_before": int(p["before"].get(uid, 0)), "self_after": int(p["after"].get(uid, 0)),
			"to_before": int(p["before"].get(to, 0)), "to_after": int(p["after"].get(to, 0))})
	return out
#endregion


#region 存读
static func load_state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var s := (raw as Dictionary).duplicate(true)
	for k in ["seen", "past_runs"]:
		if s.get(k, null) is Array:
			var a: Array = []
			for x in s[k]:
				a.append(String(x))
			s[k] = a
	return s if P07EarthDiscovery.valid_state(s) else {}     # QA-Earth-Discovery 1F: a damaged state = old path (no trial), never half-trusted
#endregion
