## MOD-558：地图悬停浮窗各段（普通说明 / 地面 / 行动预览 / 侵蚀预告 / 猎手）与两个开关（节点浮窗、MOD-09 行动预览）的组合。
## 真实悬停入口 = 地图视图的 node_hovered 信号；判定用 [Mod558HoverSources] 的独立状态表；界面只读，不改写
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Q := preload("res://core/run/mod_558/mod558_hover_sources.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_558"


static func open(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	Support.depart(setup)
	var map = game.base()
	if flow.run != null and flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	Support.skip_opening_pick(map, flow.run)
	return [game, flow, map]


## 富文本框会把样式码换成真颜色：同一段字走同一个 set_rich 再比（只借排版，不借判定）
static func rendered(bb: String) -> String:
	var l := RichTextLabel.new()
	UiTheme.set_rich(l, bb)
	var s := l.text
	l.free()
	return s


## 悬停一次：先按独立状态表算该怎样，再走真实入口，比结果
static func hover(map, flow: GameFlow, id: int, scene: String, combo: String) -> Dictionary:
	var run: RunState = flow.run
	var tip = map._tip
	var path: Array[int] = []
	if id >= 0:
		path.assign(map.preview_path(id))
	var src := Q.sources(run, id, path)
	var st := {"blocked": map._bag != null or map._confirm != null or map._pause != null,
		"valid": id >= 0 and run.map.has_node(id), "tips": flow.tooltips_enabled(), "pv_on": run.progress_on(Mod09Keys.PREVIEW),
		"path_n": path.size(), "preview": CoinLabel.inline_bbcode(String(src["preview_raw"]), map.PREVIEW_COIN_PX),
		"fallback": src["fallback"], "stash": src["stash"], "hunt": map._hunter_tip(id) if id >= 0 else "", "base": src["base"],
		"pinned": tip.is_pinned(), "showing": tip.is_showing(), "old": map.tooltip_text()}
	var want := Q.decide(st)
	map._view.node_hovered.emit(id)
	var got_vis: bool = tip.is_showing()
	var got: String = map.tooltip_text()
	var diffs: Array[String] = []
	if got_vis != bool(want["visible"]):
		diffs.append("显示 %s，判定 %s" % [got_vis, want["visible"]])
	elif got_vis:
		var expect := String(st["old"]) if bool(want["reuse_old"]) else rendered(String(want["bb"]))
		if got != expect:
			diffs.append("字不同：实显「%s」，判定「%s」" % [got.replace("\n", " / "), expect.replace("\n", " / ")])
	var kind := "离开" if id < 0 else ("原地" if id == run.travel.current_id else ("邻点" if run.travel.available_moves().has(id) else ("可连走" if not path.is_empty() else "不可达")))
	return {"combo": combo, "scene": scene, "id": id, "kind": kind, "action": want["action"], "segs": want["segs"],
		"reuse": want["reuse_old"], "visible": got_vis, "pinned": tip.is_pinned(), "path_n": path.size(),
		"src": _src_marks(st), "diffs": diffs, "text": got}


## 来源各段有没有原文（有 = 段名首字）
static func _src_marks(st: Dictionary) -> String:
	var out: Array[String] = []
	for k in ["base", "stash", "preview", "fallback", "hunt"]:
		if String(st.get(k, "")) != "":
			out.append(k)
	return ",".join(out)


static func _combo(flow: GameFlow, tips: bool, pv: bool) -> String:
	flow.settings.node_tooltips_preview = tips
	flow.run.mod09 = Mod09Config.from({"assist.preview": pv})
	return "浮窗%s·预览%s" % ["开" if tips else "关", "开" if pv else "关"]


## 一组开关下走完八种场景；返回行
static func scenes(map, flow: GameFlow, tips: bool, pv: bool) -> Array[Dictionary]:
	var run: RunState = flow.run
	var combo := _combo(flow, tips, pv)
	var here := run.travel.current_id
	var moves := run.travel.available_moves()
	var nb: int = moves[0]
	var nb2: int = moves[1] if moves.size() > 1 else nb
	var far := -1
	for id in run.map.node_ids():
		if id != here and not moves.has(id) and map.preview_path(id).is_empty():
			far = id
			break
	var rows: Array[Dictionary] = []
	map._tip.hide_tip()
	rows.append(hover(map, flow, here, "原地", combo))
	rows.append(hover(map, flow, nb, "邻点", combo))
	rows.append(hover(map, flow, far, "不可达", combo))
	hover(map, flow, nb, "切换目标·前", combo)
	rows.append(hover(map, flow, nb2 if nb2 != nb else far, "切换目标", combo))
	hover(map, flow, nb, "离开节点·前", combo)
	rows.append(hover(map, flow, -1, "离开节点", combo))
	map._tip.hide_tip()
	hover(map, flow, nb, "钉住·前", combo)
	if map._tip.is_showing():
		map._tip.pin(map._tip._panel)
	rows.append(hover(map, flow, far, "钉住后换点", combo))
	rows.append(hover(map, flow, -1, "钉住后离开", combo))
	hover(map, flow, nb, "背包·前", combo)
	map.toggle_bag()
	rows.append(hover(map, flow, nb, "打开背包", combo))
	map.toggle_bag()
	map._tip.hide_tip()
	map.toggle_pause()
	rows.append(hover(map, flow, nb, "暂停", combo))
	map.toggle_pause()
	map._tip.hide_tip()
	return rows


## 侵蚀回退（注入）：把邻点所在档侵蚀上、开深层侵蚀道具效果；预览开时出预览、关时出回退预告
static func fallback_rows(map, flow: GameFlow) -> Array[Dictionary]:
	var run: RunState = flow.run
	var field: ErosionField = run.travel.erosion
	var rows: Array[Dictionary] = []
	var made := field == null
	if made:     # 这一章没有侵蚀：临时装一个侵蚀场（注入），测完拆掉
		var m := ErosionMechanic.new()
		field = ErosionField.new()
		field.setup(run, m)
		run.travel.erosion = field
	if field.mechanic == null:
		return rows
	var nb: int = run.travel.available_moves()[0]
	var node := run.map.get_node(nb)
	var saved := field.eroded_bands
	var added: ErodeItemLayer = null
	var flips: Array[ErodeItemLayer] = []
	var has := false
	for e in field.mechanic.effects:
		if e is ErodeItemLayer:
			has = true
			if not (e as ErodeItemLayer).enabled:
				(e as ErodeItemLayer).enabled = true
				flips.append(e)
	if not has:
		added = ErodeItemLayer.new()
		field.mechanic.effects.append(added)
	field.eroded_bands = maxi(saved, node.erosion_band)
	for pv in [true, false]:
		var combo := _combo(flow, false, pv) + "（侵蚀注入）"
		map._tip.hide_tip()
		rows.append(hover(map, flow, nb, "邻点·侵蚀", combo))
	map._tip.hide_tip()
	field.eroded_bands = saved
	for e in flips:
		e.enabled = false
	if added != null:
		field.mechanic.effects.erase(added)
	if made:
		run.travel.erosion = null
	return rows


## 行动前后：预览开时报的价 = 关掉预览后真走一步的时钟增量
static func step_rows(map, flow: GameFlow) -> Dictionary:
	var run: RunState = flow.run
	_combo(flow, true, true)
	var nb: int = run.travel.available_moves()[0]
	var p := ActionPreview.of(run, [nb] as Array[int])
	var quoted := run.travel.cost_of(MapNavigator.resolve_step(run.map, run.travel.current_id, nb))
	_combo(flow, true, false)
	map._view.node_hovered.emit(nb)
	var off_text: String = map.tooltip_text()
	var c0 := run.travel.clock.total
	var ok: bool = map.step(nb)
	return {"to": nb, "preview": int(p.get(ActionPreview.ACTIONS, -1)), "quoted": quoted, "ok": ok,
		"spent": run.travel.clock.total - c0, "off_has_preview": off_text.contains(rendered(ActionPreview.lines(p)).split("\n")[0]) if ActionPreview.lines(p) != "" else false}


## 全套（工具也用）：四组开关 × 八场景、侵蚀回退、悬停前后快照、行动前后对照
static func collect(root: Window) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var out := {"rows": [] as Array[Dictionary], "ok": flow.run != null and map.has_method("preview_path")}
	if not out["ok"]:
		game.queue_free()
		return out
	flow.settings.leave_ground_warn = false
	if flow.run.storage != null:     # 脚下地上一件：原地那一行带地面清单
		flow.run.storage.insert(ItemInstance.create(flow.items.get_def(&"knife")))
	var before := Q.snap(flow.run)
	for combo in [[true, true], [true, false], [false, true], [false, false]]:
		(out["rows"] as Array[Dictionary]).append_array(scenes(map, flow, combo[0], combo[1]))
	(out["rows"] as Array[Dictionary]).append_array(fallback_rows(map, flow))
	var mid := Q.snap(flow.run)
	for _i in 20:
		for id in flow.run.map.node_ids():
			map._view.node_hovered.emit(id)
	out["snap_before"] = before
	out["snap_mid"] = mid
	out["snap_after"] = Q.snap(flow.run)
	out["step"] = step_rows(map, flow)
	game.queue_free()
	Support.cleanup(PREFIX)
	return out


static func frame_hover_sources(t: TestCase, root: Window) -> void:
	t.begin("MOD-558 · 地图悬停：各段出不出现、收 / 放手 / 钉住沿用旧窗，按独立状态表逐行对上；反复悬停不动扣费与随机数")
	var r := collect(root)
	t.check(bool(r["ok"]), "进了地图")
	if not bool(r["ok"]):
		return
	var rows: Array = r["rows"]
	t.check(rows.size() >= 36, "四组开关 × 9 行，加侵蚀回退（%d 行）" % rows.size())
	for row in rows:
		t.check((row["diffs"] as Array).is_empty(), "%s %s（%s %d）：%s" % [row["combo"], row["scene"], row["kind"], row["id"], "；".join(row["diffs"])])
	t.eq(r["snap_mid"], r["snap_before"], "四组开关、八种场景悬停前后：时钟、步数、钱、已知地点、随机数都不变")
	t.eq(r["snap_after"], r["snap_mid"], "全图每个点悬停 20 遍：同上不变")
	var by := {}
	for row in rows:
		by["%s|%s" % [row["combo"], row["scene"]]] = row
	var a: Dictionary = by.get("浮窗开·预览开|邻点", {})
	var b: Dictionary = by.get("浮窗开·预览关|邻点", {})
	t.check(a.get("segs", []).has("preview") and not b.get("segs", []).has("preview"), "邻点：预览开有预览段，关了没有")
	t.check(String(by.get("浮窗关·预览开|邻点", {}).get("action", "")) == Q.SHOW, "节点浮窗关、预览开：邻点照样出（只有预览等段）")
	t.check(String(by.get("浮窗关·预览关|邻点", {}).get("action", "")) == Q.RELEASE or not (by.get("浮窗关·预览关|邻点", {}).get("segs", []) as Array).is_empty(), "两个都关：没有别的段就放手")
	t.check(not (by.get("浮窗开·预览开|原地", {}).get("segs", []) as Array).has("preview"), "原地：没有预览段（不算脚下）")
	t.eq(by.get("浮窗关·预览关|原地", {}).get("segs", []), ["stash"] as Array[String], "两个开关都关：原地的地面清单照样出（不归开关管）")
	t.check(not (by.get("浮窗开·预览开|不可达", {}).get("segs", []) as Array).has("preview"), "不可达：没有预览段")
	for c in ["浮窗开·预览开", "浮窗关·预览开"]:
		var pin: Dictionary = by.get(c + "|钉住后换点", {})
		t.check(bool(pin.get("reuse", false)) and bool(pin.get("visible", false)), "%s：钉住后换点沿用旧窗" % c)
		t.check(not bool(by.get(c + "|打开背包", {}).get("visible", true)), "%s：背包开着悬停收掉（钉住的也收）" % c)
		t.check(not bool(by.get(c + "|暂停", {}).get("visible", true)), "%s：暂停时悬停收掉" % c)
	var fb := rows.filter(func(x: Dictionary) -> bool: return String(x["combo"]).contains("侵蚀注入"))
	if fb.size() == 2:
		t.check((fb[0]["segs"] as Array).has("preview") and not (fb[0]["segs"] as Array).has("fallback"), "侵蚀注入、预览开：出预览，不出回退预告")
		t.check((fb[1]["segs"] as Array).has("fallback") and not (fb[1]["segs"] as Array).has("preview"), "侵蚀注入、预览关：出回退预告（这是回退，不是预览没关）")
	else:
		t.uncovered("这一章没有侵蚀机制，回退预告没测")
	var st: Dictionary = r["step"]
	t.check(bool(st["ok"]), "真走一步")
	t.eq(int(st["spent"]), int(st["preview"]), "预览开时报的价 = 预览关掉后真走的时钟增量")
	t.eq(int(st["spent"]), int(st["quoted"]), "= cost_of")
	t.check(not bool(st["off_has_preview"]), "预览关：悬停浮窗里没有预览那一行")


static func run_table(t: TestCase) -> void:
	t.begin("MOD-558 · 独立状态表本身")
	var base := {"valid": true, "tips": true, "pv_on": true, "path_n": 1, "preview": "P", "fallback": "F", "stash": "S", "hunt": "H", "base": "B"}
	var d := Q.decide(base)
	t.eq(d["segs"], ["base", "stash", "preview", "hunt"] as Array[String], "全开：说明、地面、预览、猎手；有预览就不出回退")
	t.eq(d["bb"], "B\nS\nP\nH", "按次序拼")
	var off := base.duplicate()
	off["pv_on"] = false
	t.eq(Q.decide(off)["segs"], ["base", "stash", "fallback", "hunt"] as Array[String], "预览关：回退预告顶上")
	var nopath := base.duplicate()
	nopath["path_n"] = 0
	t.eq(Q.decide(nopath)["segs"], ["base", "stash", "fallback", "hunt"] as Array[String], "没路（原地 / 不可达）：同样回退")
	var bare := {"valid": true, "tips": false, "pv_on": false}
	t.eq(Q.decide(bare)["action"], Q.RELEASE, "什么段都没有、浮窗关：放手")
	var pinned := bare.duplicate()
	pinned["pinned"] = true
	pinned["showing"] = true
	pinned["old"] = "旧"
	t.eq([Q.decide(pinned)["visible"], Q.decide(pinned)["bb"]], [true, "旧"], "钉住了放手：旧窗留着")
	var blocked := pinned.duplicate()
	blocked["blocked"] = true
	t.eq(Q.decide(blocked)["action"], Q.HIDE, "背包 / 暂停开着：钉住的也收")
	var leave := {"valid": false}
	t.eq(Q.decide(leave)["visible"], false, "离开节点、没钉住：收")
