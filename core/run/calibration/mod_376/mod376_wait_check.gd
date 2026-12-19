## MOD-376：原地等待的倒计时与危险提示 —— 沿 [method ActionPreview.waiting]、[method ActionPreview._preview]、[method ActionPreview.lines]
## 在同一局上预览原地等待（预览前后存档文本逐字一样 = 不改行动钟、钱包、体力、随机流），再在独立副本（存档读回）上走原等待入口：
## [method MapTravel.wait]（计数 → 侵蚀推进 → 脚下结算）+ [signal NodeEvents.waited]（猎手走一步、倒计时到 0 判失败）。
## 逐项对：倒计时、行动点、侵蚀推进到第几档、一定 / 可能扣的体力与金币、看得见的猎手；一局中途结束只核已经发生的那部分。
## 和移动报价分开：等待没有距离、首次地点、探索、负重倍数，侵蚀道具那一层不算（待着不算走进）。不改 ActionPreview。
class_name Mod376WaitCheck
extends RefCounted


## 独立副本：存档文本读回来的新一局（随机流、行动钟、钱包都各自一份）。读回来只有难度 id，照 GameFlow 读档那一段
## 把定义接回去（[method RunState.resolve_difficulty] + 再装一次模块，侵蚀、猎手、倒计时多扣都靠它）
static func copy(run: RunState) -> RunState:
	var c := RunSave.from_text(RunSave.to_text(run), run.items, run.enemies, run.sets)
	if c == null:
		return null
	c.event_defs = run.event_defs
	c.meta = run.meta
	c.hunter_defs = run.hunter_defs
	c.faith_defs = run.faith_defs
	if c.difficulty == null and c.difficulty_id != &"":
		c.difficulty = c.resolve_difficulty(run.difficulty)
		c.install_modules()
	if c.events != null:
		c.events.difficulty_def = c.difficulty
	return c


## 一局此刻的读数（只读）
static func state(run: RunState) -> Dictionary:
	var cd := CountdownModule.of(run)
	var on := cd != null and cd.has_countdown()
	var field: ErosionField = run.travel.erosion if run.travel != null else null
	var hunters: Array = []
	if run.hunters != null:
		var seen := run.hunters.visible_hunters()
		for h in run.hunters.alive():
			hunters.append({"name": Names.of(run.hunters.def_of(h)), "node": h.node_id, "visible": seen.has(h)})
	return {"total": run.travel.clock.total, "cd_on": on, "cd_spent": cd.spent() if on else 0, "cd_left": cd.left() if on else -1,
		"bands": field.eroded_bands if field != null else -1, "next_at": field.next_at_action if field != null else 0,
		"balance": run.wallet.balance if run.wallet != null else 0, "vitality": run.vitality.current if run.vitality != null else 0,
		"phase": run.phase, "over": run.is_over(), "node": run.travel.current_id, "hunters": hunters,
		"spawned": run.hunters != null and run.hunters.has_spawned}


## 侵蚀推进到第几档：照 [method ErosionField.on_action] 的算法在数上走一遍（预览里也是这一段，只是不往外报）
static func bands_after(run: RunState, actions: int) -> int:
	var field: ErosionField = run.travel.erosion if run.travel != null else null
	if field == null or field.mechanic == null:
		return -1
	var bands := field.eroded_bands
	var next_at := field.next_at_action
	var total := run.module_actions(&"erosion", run.travel.clock.total + actions)
	while bands < field.max_band and total >= next_at:
		bands += 1
		next_at += maxi(1, field.mechanic.interval_actions)
	return bands


## 预览：{p, lines, untouched（存档文本前后一样）, bands}；预览本身调两遍也要一样（same_twice）
static func quote(run: RunState, actions: int) -> Dictionary:
	var before := RunSave.to_text(run)
	var p := ActionPreview.waiting(run, actions)
	var again := ActionPreview.waiting(run, actions)
	var after := RunSave.to_text(run)
	return {"p": p, "lines": ActionPreview.lines(p), "untouched": before == after, "same_twice": p == again, "bands": bands_after(run, actions)}


## 走原等待入口一次（在 [param run] 上，调用方给副本）：返回 {before, after, vit_erosion, coins_erosion}
static func wait_real(run: RunState, actions: int) -> Dictionary:
	var before := state(run)
	var lost := {"vit": 0}
	var on_vit := func(_c: int, _m: int, delta: int, why: StringName) -> void:
		if why == &"erosion":
			lost["vit"] = int(lost["vit"]) - delta
	if run.vitality != null:
		run.vitality.changed.connect(on_vit)
	var bal0 := run.wallet.balance if run.wallet != null else 0
	run.travel.wait(actions, &"event")
	var coins := bal0 - (run.wallet.balance if run.wallet != null else 0)
	if run.phase == RunState.Phase.ON_MAP and not run.is_over():
		run.events.waited.emit(run.map.get_node(run.travel.current_id), actions)
	if run.vitality != null and run.vitality.changed.is_connected(on_vit):
		run.vitality.changed.disconnect(on_vit)
	return {"before": before, "after": state(run), "vit_erosion": lost["vit"], "coins_erosion": coins}


## 预览和实走逐项对：[{key, kind: 必然|可能|只说看得见的, want, got, ok}]；一局中途结束（ended）时只对已经发生的
static func compare(q: Dictionary, real: Dictionary) -> Dictionary:
	var p: Dictionary = q["p"]
	var a: Dictionary = real["before"]
	var b: Dictionary = real["after"]
	var rows: Array = []
	var ended := bool(b["over"]) and not bool(a["over"])
	rows.append(_row("行动点", "必然", int(p[ActionPreview.ACTIONS]), int(b["total"]) - int(a["total"])))
	if int(p[ActionPreview.COUNTDOWN]) >= 0:
		rows.append(_row("倒计时", "必然", int(p[ActionPreview.COUNTDOWN]), int(b["cd_spent"]) - int(a["cd_spent"])))
	else:
		rows.append(_row("倒计时关闭", "必然", false, bool(a["cd_on"])))
	if int(q["bands"]) >= 0:
		rows.append(_row("侵蚀档", "必然", int(q["bands"]), int(b["bands"])))
	var vs := int(p[ActionPreview.VITALITY])
	var vm := int(p[ActionPreview.VITALITY_MAYBE])
	var vit := int(real["vit_erosion"])
	rows.append({"key": "侵蚀体力", "kind": "必然 %d + 可能 %d" % [vs, vm], "want": [vs, vs + vm], "got": vit, "ok": vit >= vs and vit <= vs + vm})
	var ms := int(p[ActionPreview.MONEY])
	var mm := int(p[ActionPreview.MONEY_MAYBE])
	var coins := int(real["coins_erosion"])
	rows.append({"key": "侵蚀金币", "kind": "必然 %d + 可能 %d" % [ms, mm], "want": [ms, ms + mm], "got": coins, "ok": coins >= ms and coins <= ms + mm})
	var named: Array = p[ActionPreview.HUNTERS]
	var visible: Array = (a["hunters"] as Array).filter(func(h): return bool(h["visible"])).map(func(h): return h["name"])
	var hidden: Array = (a["hunters"] as Array).filter(func(h): return not bool(h["visible"])).map(func(h): return h["name"])
	var leak: Array = named.filter(func(n): return not visible.has(n))
	rows.append({"key": "猎手", "kind": "可能（只说看得见的）", "want": visible, "got": named, "ok": leak.is_empty(), "hidden": hidden})
	rows.append(_row("等待不算移动", "必然", [0, 0, 0, 1, 0], [int(p[ActionPreview.DISTANCE]), int(p[ActionPreview.DISCOVERIES]),
		int(p[ActionPreview.EXPLORATION]), int(p[ActionPreview.LOAD_MULT]), int(p[ActionPreview.ITEM_LAYER])]))
	rows.append(_row("没挪人", "必然", int(a["node"]), int(b["node"])))
	if ended:
		rows = rows.filter(func(r): return r["key"] in ["行动点", "倒计时", "侵蚀档", "侵蚀体力", "侵蚀金币", "没挪人"])
	return {"rows": rows, "ended": ended, "ok": rows.all(func(r): return bool(r["ok"])), "engaged": _engaged(b)}


static func _row(key: String, kind: String, want: Variant, got: Variant) -> Dictionary:
	return {"key": key, "kind": kind, "want": want, "got": got, "ok": want == got}


## 实走之后有没有猎手和玩家同一个点（开打前那一刻）；只做记录，预览只说「可能」
static func _engaged(s: Dictionary) -> Array:
	return (s["hunters"] as Array).filter(func(h): return int(h["node"]) == int(s["node"])).map(func(h): return h["name"])


## 浮窗文字查：必然那行和可能那行分开；倒计时写的是实际扣的数；不写看不见的猎手名字（除非同名的也看得见），不写侵蚀会挑哪一件
static func text_ok(q: Dictionary, s: Dictionary) -> Dictionary:
	var text := String(q["lines"])
	var p: Dictionary = q["p"]
	var bad: Array = []
	if int(p[ActionPreview.COUNTDOWN]) >= 0 and not text.contains(UiText.t("preview.countdown") % int(p[ActionPreview.COUNTDOWN])):
		bad.append("倒计时数")
	var sure := int(p[ActionPreview.VITALITY]) > 0 or int(p[ActionPreview.MONEY]) > 0 or int(p[ActionPreview.ITEM_LOSS]) == 2
	var maybe := int(p[ActionPreview.VITALITY_MAYBE]) > 0 or int(p[ActionPreview.MONEY_MAYBE]) > 0 or int(p[ActionPreview.ITEM_LOSS]) == 1
	if sure != text.contains(UiText.t("preview.erosion")):
		bad.append("必然那行")
	if maybe != text.contains(UiText.t("preview.maybe")):
		bad.append("可能那行")
	var visible: Array = (s["hunters"] as Array).filter(func(h): return bool(h["visible"])).map(func(h): return h["name"])
	for h in s["hunters"]:
		if not bool(h["visible"]) and not visible.has(h["name"]) and text.contains(String(h["name"])):
			bad.append("说了看不见的 " + String(h["name"]))
	return {"ok": bad.is_empty(), "bad": bad}
