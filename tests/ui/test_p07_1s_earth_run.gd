## P07-1S 同一趟里试摆、选用和改信（docs/collaboration/推进/发布/P07-1S.md）。一条连续的真实出征：
## 自由模式种子 38、奉大地、开大地试验、万神院声望到改信（开大地和蛮神两座神殿）、不跳开局选牌：
## 1 开局大地质变：「用背包试摆」→ 点牌 → 返回 → 正常选【修行】（1R）
## 2 1E 路线：铆接护板 (1,1) + 钢圆盾 (3,1) → 普通传递 → 普通选牌附试用：「先试摆」借双盾 → 返回 → 接受（1P）→ 实战首次发现
## 3 最近的休息点进神坛：「查看改信」写着本趟分担停止、已发现与下次选用保留（1N）→ 取消不撤收益 → 确认改奉蛮神只一次
##   → 旧提议提交不了、补选不附试用也不给试摆 → 下一战没有大地分担 → 存读一致
## 4 撤离结算：账号记下发现 → 开偏好 → 再奉大地出发：开局不自动选用，普通选牌只给「选用」提议（1F），接受才生效。
## 取消对照：同一起点在神坛取消改信，收益照旧、下一战照样分担。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const T1R := preload("res://tests/ui/test_p07_1r_pack_layout.gd")
const A := preload("res://tests/ui/test_p07_altar_preview.gd")
const PREFIX := "p07_1s_run"


static func _gone(n: Node) -> void:
	if n != null and is_instance_valid(n):
		n.free()


static func _esc(w: Window) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	w.call("_handle", ev)


static func _file(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## 从出发一直走到神坛屏（每一步的记录放进返回值 [code]notes[/code]）。中途走不通就停，[code]stop[/code] 写在哪一步
static func to_altar(root: Window, prefix: String = PREFIX, lang := "") -> Dictionary:
	var g := Formal.game(root, prefix)
	if lang != "":
		UiText.lang = lang
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	Formal.open_temple(flow, &"brute")
	Formal.open_temple(flow, TempLayers.EARTH)
	var pf := Pantheon.faction()
	if pf != null:
		flow.meta.commissions.rep[String(pf.id)] = maxi(flow.meta.commissions.rep_of(pf.id), 50)
	var out := {"g": g, "flow": flow, "run": null, "map": null, "screen": null, "stop": "", "notes": {}}
	var run := T1R._depart(g, TempLayers.EARTH)
	out["run"] = run
	if run == null:
		out["stop"] = "depart"
		return out
	var notes: Dictionary = out["notes"]
	notes["start"] = [String(run.chapter.id), String(run.character.id) if run.character != null else "", T1R.SEED, run.board.size, String(run.active_faith_id()), run.faith_convert]
	var map = g.base()
	out["map"] = map
	if not flow.meta.coach_seen.has("level_pick"):
		flow.meta.coach_seen.append("level_pick")
	# 1 开局大地质变：用背包试摆，再正常选
	var lv := LevelModule.of(run)
	map.show_level_pick()
	var panel: LevelPickPanel = map.level_pick_panel()
	if panel == null or not panel.layout_key.is_visible_in_tree():
		out["stop"] = "opening_entry"
		return out
	var batch := lv.offer().duplicate()
	notes["opening_batch"] = batch
	var w := panel.open_layout()
	var cards: Array[StringName] = w.practice().cards if w != null else ([] as Array[StringName])
	notes["opening_look"] = String((w.look_card(cards[0]) if not cards.is_empty() else {}).get("card", ""))
	notes["opening_try_box"] = map.earth_trial_box() != null
	if w != null:
		w.back_key.pressed.emit()
		_gone(w)
	var pick := batch.find(&"god_earth_practice")
	panel.choose(pick if pick >= 0 else 1)
	notes["opening_taken"] = lv.taken.keys()
	if map.level_pick_open():
		map.close_level_pick()
	# 2 1E 路线
	flow.pick_spawn(int(R.ROUTE["entry"]))
	flow.step_to(int(R.ROUTE["source_node"]))
	var a: ItemInstance = R._search_for(flow, run, String(R.ROUTE["source"]))["item"]
	if a == null or not R._place(run, a.uid, R.ROUTE["source_at"], [Vector2i(1, 1), Vector2i(2, 1)]):
		out["stop"] = "source"
		return out
	Support.walk_to(flow, int(R.ROUTE["receiver_node"]), GameFlow.Screen.EVENT)
	var b: ItemInstance = R._search_for(flow, run, String(R.ROUTE["receiver"]))["item"]
	var at: Vector2i = R.ROUTE["receiver_at"]
	if b == null or not R._place(run, b.uid, at, [at, at + Vector2i(1, 0), at + Vector2i(0, 1), at + Vector2i(1, 1)]):
		out["stop"] = "receiver"
		return out
	out["a"] = a.uid
	out["b"] = b.uid
	notes["cells"] = [String(a.def.id), a.origin, String(b.def.id), b.origin]
	var p1 := R._battle(g, flow, run)
	notes["normal_events"] = (p1.get("earth", []) as Array).map(func(e: Dictionary) -> Array: return [e["mode"], e["from_gain"], e["to_gain"]])
	Support.settle(flow)
	R._to_normal_pick(lv)
	if map.level_pick_open():
		map.close_level_pick()
		_gone(map.get("_level_pick"))
	map.show_level_pick()
	var box: EarthTrialBox = map.earth_trial_box()
	if box == null:
		out["stop"] = "normal_box %s %s %s" % [lv.current_pick(), run.earth_trial.get("offerable", false), run.earth_trial.get("offer_window", "")]
		return out
	panel = map.level_pick_panel()
	notes["normal_layout_entry"] = panel._layout_row.visible
	notes["rows"] = flow.earth_trial_rows().map(func(r: Dictionary) -> Array: return [r["self_before"], r["self_after"], r["to_before"], r["to_after"]])
	var tw := box.open_try()
	if tw != null:
		_esc(tw)
		_gone(tw)
	out["window"] = box.window
	box.answer(true)
	notes["accepted"] = P07EarthTrial.active(run)
	panel.choose(0)
	if map.level_pick_open():
		map.close_level_pick()
	var p2 := R._battle(g, flow, run)
	notes["trial_events"] = (p2.get("earth", []) as Array).map(func(e: Dictionary) -> Array: return [e["mode"], e["from_gain"], e["to_gain"]])
	notes["found"] = bool(p2.get("earth_found", false))
	Support.settle(flow)
	var pend := 0
	while lv.pending() > 0 and pend < 10:     # 打完升的级先选掉（普通选牌照常，不在这条路线上）
		pend += 1
		if P07EarthTrial.window_of(lv) != "" and flow.earth_trial_offer() != "":
			flow.earth_trial_answer(P07EarthTrial.window_of(lv), false)
		lv.pick(0)
	# 3 最近的休息点进神坛
	var best := -1
	var best_d := 1 << 30
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"rest" and not n.is_visited() and dist.has(id) and int(dist[id]) < best_d:
			best_d = int(dist[id])
			best = id
	notes["rest"] = best
	if best < 0 or not Support.walk_to(flow, best, GameFlow.Screen.EVENT):
		out["stop"] = "rest"
		return out
	var def: EventDef = flow.last_payload.get("def", null)
	var opt := -1
	if def != null:
		for i in def.options.size():
			if (def.options[i] as EventOption).outcomes.any(func(o): return o is OpenAltar):
				opt = i
	if opt < 0 or not flow.choose_event(opt):
		out["stop"] = "altar_option"
		return out
	var guard := 0
	while GameFlow.is_overlay(flow.screen) and flow.screen != GameFlow.Screen.ALTAR and guard < 6:
		guard += 1
		flow.resume()
	if flow.screen != GameFlow.Screen.ALTAR:
		out["stop"] = "altar_screen"
		return out
	out["screen"] = g.overlay()
	return out


static func _sharing(events: Array) -> int:
	return events.filter(func(e: Array) -> bool: return int(e[2]) > 0).size()


static func frame_one_trip(t: TestCase, root: Window) -> void:
	t.begin("P07-1S · 同一趟：开局用背包试摆 → 借双盾试摆后接受 → 首次发现 → 神坛预览写分担停止 → 取消不撤 → 确认改信一次 → 旧提议与补选都不给 → 下一战不分担 → 存读一致 → 撤离 → 开偏好再奉大地只给提议")
	var o := to_altar(root)
	var flow: GameFlow = o["flow"]
	var run: RunState = o["run"]
	var notes: Dictionary = o["notes"]
	print("1S 记录 ", JSON.stringify(notes))
	t.eq(String(o["stop"]), "", "一路走到神坛（停在：%s）" % o["stop"])
	if o["stop"] != "":
		R._free(o["g"])
		Support.cleanup(PREFIX)
		return
	t.eq(notes["start"], ["free_mode", "andreus", 38, Vector2i(7, 6), "earth", true], "自由模式、安德烈乌斯、种子 38、7×6、奉大地、本局能改信")
	t.check(String(notes["opening_look"]) != "" and not bool(notes["opening_try_box"]), "开局质变：用背包试摆能看牌，没有借盾（两个入口不同现）")
	t.check((notes["opening_taken"] as Array).has(&"god_earth_practice"), "开局正常选了【修行】：%s" % str(notes["opening_batch"]))
	t.eq(notes["cells"], ["brass_plating", Vector2i(1, 1), "steel_round_shield", Vector2i(3, 1)], "铆接护板 (1,1)、钢圆盾 (3,1)")
	t.eq(notes["normal_events"], [["normal", 1, 1]], "普通传递：护板自得 1、钢圆盾得 1")
	t.check(not bool(notes["normal_layout_entry"]), "普通选牌：只有借盾的「先试摆」，没有用背包试摆")
	t.eq(notes["rows"], [[1, 0, 1, 2]], "选牌框写：护板 +1 → +0、钢圆盾 +1 → +2")
	t.check(bool(notes["accepted"]), "借盾试摆返回后接受：本趟生效")
	t.eq(notes["trial_events"], [["trial", 0, 2]], "试用后的实战：护板 0、钢圆盾 2")
	t.check(bool(notes["found"]), "首次发现")
	var screen = o["screen"]
	A._select(screen, &"brute")
	t.eq(A._key(screen).text, P07AltarPreview.tx("look"), "神坛：「查看改信」")
	A._key(screen).pressed.emit()
	var p: P07AltarPreview = screen.altar_preview()
	t.not_null(p, "预览")
	var lines: Array[String] = p.lines() if p != null else ([] as Array[String])
	t.check(lines.has(P07AltarPreview.tx("share_stop")) and lines.has(P07AltarPreview.tx("share_keep")), "预览写：本趟分担停止；已发现、下次照旧可选用")
	var lv := LevelModule.of(run)
	var before := [run.selected_faith, run.faith_converted, lv.to_dict(), run.earth_trial.duplicate(true)]
	if p != null:
		p.cancel()
		_gone(p.get_parent())
	t.check(P07EarthTrial.active(run) and [run.selected_faith, run.faith_converted, lv.to_dict(), run.earth_trial] == before, "取消：收益照旧，什么都没动")
	A._key(screen).pressed.emit()
	p = screen.altar_preview()
	t.check(p != null and p.confirm() != "", "再看、确认改信")
	t.eq([run.selected_faith, run.faith_converted], [&"brute", true], "改奉蛮神、记一次")
	t.check(not P07EarthTrial.active(run), "本趟分担停了")
	t.eq(String(run.earth_trial.get("trial_run", "")), "", "旧确认失效")
	t.check(bool(run.earth_trial.get("discovered", false)), "本趟的发现留着")
	var repicks := lv.repicks_left()
	t.check(repicks > 0, "接上原补选（%d 次）" % repicks)
	flow.earth_trial_answer(String(o["window"]), true)
	t.check(not P07EarthTrial.active(run), "旧提议再提交：不生效")
	screen.queue_free()
	var map = o["map"]
	var guard := 0
	var boxes := 0
	var entries := 0
	while lv.repicks_left() > 0 and guard < 10:
		guard += 1
		if not map.level_pick_open():
			map.show_level_pick()
		if map.earth_trial_box() != null:
			boxes += 1
		if map.level_pick_panel() != null and map.level_pick_panel()._layout_row.visible:
			entries += 1
		map.level_pick_panel().choose(0)
	if map.level_pick_open():
		map.close_level_pick()
	t.eq([boxes, entries, lv.repicks_left()], [0, 0, 0], "补选：不附试用、不给试摆，选完为止")
	t.eq(run.faith_converted, true, "改信次数没被重置")
	var p3 := R._battle(o["g"], flow, run)
	t.eq((p3.get("earth", []) as Array).size(), 0, "下一战：没有大地分担")
	Support.settle(flow)
	t.check(flow.save(), "存档")
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	t.check(f2.continue_run() and f2.run != null, "读档继续")
	if f2.run != null:
		t.eq([f2.run.selected_faith, f2.run.faith_converted, P07EarthTrial.active(f2.run), bool(f2.run.earth_trial.get("discovered", false)), LevelModule.of(f2.run).pending()],
			[&"brute", true, false, true, lv.pending()], "读档：奉蛮神、改过一次、分担停着、发现留着、欠的选牌一样")
	R._free(g2)
	# 4 撤离结算 → 开偏好 → 再奉大地
	run.force_extract()
	flow.resume()
	t.check(flow.last_earth_found and P07EarthMemory.discovered(flow.meta), "撤离：账号记下发现")
	t.check(flow.earth_memory_prefer(true), "万神院开偏好")
	var r2 := Formal.depart(o["g"], 52, &"", -1, TempLayers.EARTH)
	t.not_null(r2, "再奉大地出发")
	if r2 != null:
		t.check(not P07EarthTrial.active(r2) and not P07EarthMemory.joined(r2), "开局不自动选用")
		var lv2 := LevelModule.of(r2)
		R._to_normal_pick(lv2)
		var map2 = o["g"].base()
		t.check(map2.show_level_pick() or map2.level_pick_open(), "普通选牌")
		var box2: EarthTrialBox = map2.earth_trial_box()
		t.check(box2 != null and box2.try_key != null, "给「选用」提议，旁边照旧能借盾试摆")
		if box2 != null:
			var title: Label = box2.find_child("TrialTitle", true, false)
			t.eq(title.text if title != null else "", UiText.t("share.again_title"), "写的是选用")
			t.check(not P07EarthTrial.active(r2), "没接受前不生效")
			box2.answer(true)
			t.check(P07EarthTrial.active(r2), "接受才生效")
		r2.force_extract()
		flow.resume()
	R._free(o["g"])
	Support.cleanup(PREFIX)


static func frame_cancel_control(t: TestCase, root: Window) -> void:
	t.begin("P07-1S · 取消对照：同一起点到神坛，看了改信又取消 → 奉大地照旧、分担照旧，下一战照样多给钢圆盾")
	var o := to_altar(root, PREFIX + "_c")
	var run: RunState = o["run"]
	t.eq(String(o["stop"]), "", "一路走到神坛（停在：%s）" % o["stop"])
	if o["stop"] != "":
		R._free(o["g"])
		Support.cleanup(PREFIX + "_c")
		return
	var screen = o["screen"]
	A._select(screen, &"brute")
	A._key(screen).pressed.emit()
	var p: P07AltarPreview = screen.altar_preview()
	t.not_null(p, "预览")
	if p != null:
		p.cancel()
	screen.queue_free()
	t.check(run.selected_faith == TempLayers.EARTH and not run.faith_converted and P07EarthTrial.active(run), "取消：奉大地、没改信、分担照旧")
	var map = o["map"]
	if map.level_pick_open():
		map.close_level_pick()
	var ev: Array = R._battle(o["g"], o["flow"], run).get("earth", [])
	t.eq(ev.map(func(e: Dictionary) -> Array: return [e["mode"], e["from_gain"], e["to_gain"]]), [["trial", 0, 2]], "下一战：护板 0、钢圆盾 2（照样分担）")
	R._free(o["g"])
	Support.cleanup(PREFIX + "_c")
