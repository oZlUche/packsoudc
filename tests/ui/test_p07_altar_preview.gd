## P07-1N 神坛改信前先看取舍 · 真实神坛屏（altar_screen.gd）：
## 开关关：原「改信」一步完成；开关开、奉大地：「查看改信」→ 预览（不改、不写档）→ 取消还原焦点 → 换目标再看 → 确认只改一次（连点不重复）；
## 预览后状态变了：确认被拒、要求重看，重看后能改；奉蛮神：选大地要先看、选日神照旧；Esc 先收起预览。
## 进入条件用构造样本（与 396 神坛改信测试同一做法：开局后给本局改信开放与三座神殿），正式出征路线见 tools/p07/altar_preview.gd。
extends RefCounted

const Rule := preload("res://tests/run/test_p07_altar_preview.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _screen(f: GameFlow, root: Window) -> Node:
	var screen = load("res://ui/game/altar_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"node": f.run.current_node()})
	return screen


static func _select(screen: Node, god: StringName) -> bool:
	var pick: OptionButton = screen.find_child("ConvertPick", true, false)
	if pick == null:
		return false
	var opts: Array = pick.get_meta("options")
	var i := opts.find(god)
	if i < 0:
		return false
	pick.select(i)
	pick.item_selected.emit(i)
	return true


static func _key(screen: Node) -> Button:
	return screen.find_child("Convert", true, false)


static func _file(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func frame_off_path(t: TestCase, root: Window) -> void:
	t.begin("P07-1N · 开关关：原「改信」一步完成，不弹预览")
	var f := Rule._flow(&"earth")
	f.settings.earth_trial = false
	var screen := _screen(f, root)
	var key := _key(screen)
	t.check(key != null and key.text == UiText.t("altar.convert"), "键上写「改信」")
	_select(screen, &"brute")
	key.pressed.emit()
	t.is_null(screen.altar_preview(), "没有预览")
	t.eq(f.run.selected_faith, &"brute", "一步改奉蛮神")
	screen.free()
	f.run.dispose()
	Support.cleanup(Rule.PREFIX)


static func frame_look_cancel_confirm(t: TestCase, root: Window) -> void:
	t.begin("P07-1N · 奉大地：「查看改信」→ 预览不改不写档 → 取消还原焦点 → 换目标再看 → 确认只改一次")
	var f := Rule._flow(&"earth")
	t.check(f.save(), "先存一次")
	var disk := _file(f.save_path)
	var before := P07EarthConvert.state_of(f.run)
	var screen := _screen(f, root)
	var holder := Button.new()     # 打开前拿着焦点的（神坛屏的石签不取焦点，用一个能取的代替）
	holder.focus_mode = Control.FOCUS_ALL
	screen.add_child(holder)
	holder.grab_focus()
	_select(screen, &"brute")
	var key := _key(screen)
	t.check(key != null and key.text == P07AltarPreview.tx("look"), "键上写「查看改信」")
	key.pressed.emit()
	var p: P07AltarPreview = screen.altar_preview()
	t.not_null(p, "打开预览")
	if p == null:
		screen.free()
		return
	key.pressed.emit()
	t.eq(screen.find_children("*", "", true, false).filter(func(c: Node) -> bool: return c is P07AltarPreview).size(), 1, "再点：不重开第二块")
	var texts: Array = p.find_children("PreviewLine*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	t.check(texts.size() >= 5 and String(texts[0]).contains(Names.of(f.faith_defs[&"earth"])) and String(texts[0]).contains(Names.of(f.faith_defs[&"brute"])), "第一行：原神 → 新神（%s）" % str(texts.slice(0, 1)))
	var tail: Array = p.find_children("PreviewTail*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	t.check(tail.any(func(s: String) -> bool: return s == P07AltarPreview.tx("once")), "写明本趟只能改一次（固定在确认键上方）")
	t.check(texts.any(func(s: String) -> bool: return s.begins_with(P07AltarPreview.tx("redraw").split("%")[0])), "写补选次数")
	t.eq(P07EarthConvert.state_of(f.run), before, "预览：本局不动")
	t.eq(_file(f.save_path), disk, "预览：不写档")
	p.cancel()
	t.is_null(screen.altar_preview(), "取消：收起")
	t.eq(root.gui_get_focus_owner(), holder, "焦点还给打开前那一个")
	t.eq(f.run.selected_faith, &"earth", "取消：还奉大地")
	# 换目标再看
	_select(screen, &"sun")
	t.eq(_key(screen).text, P07AltarPreview.tx("look"), "选日神（来源是大地）：还要先看")
	_key(screen).pressed.emit()
	p = screen.altar_preview()
	t.check(p != null and p.god == &"sun", "看日神")
	p.cancel()
	_select(screen, &"brute")
	_key(screen).pressed.emit()
	p = screen.altar_preview()
	var confirm: Button = p.find_child("PreviewConfirm", true, false) if p != null else null
	t.check(confirm != null and not confirm.disabled, "确认键亮着")
	var line := p.confirm()
	t.check(line != "", "确认：改了")
	t.eq(p.confirm(), "", "连点：不再改")
	t.eq([f.run.selected_faith, f.run.faith_converted], [&"brute", true], "改奉蛮神、记一次")
	t.check(_file(f.save_path) != disk and _file(f.save_path).contains("brute"), "走原改信：存了档")
	t.is_null(screen.altar_preview(), "预览收起")
	t.check(_key(screen) != null and _key(screen).disabled and _key(screen).text == UiText.t("altar.convert"), "改过了：灰着，回到原来的字")
	screen.free()
	f.run.dispose()
	Support.cleanup(Rule.PREFIX)


static func frame_stale(t: TestCase, root: Window) -> void:
	t.begin("P07-1N · 预览后状态变了：确认被拒、要求重看；重看后能改；Esc 先收起预览")
	var f := Rule._flow(&"earth")
	var screen := _screen(f, root)
	_select(screen, &"brute")
	_key(screen).pressed.emit()
	var p: P07AltarPreview = screen.altar_preview()
	LevelModule.of(f.run).gain(1.0, &"test")
	t.eq(p.confirm(), "", "状态变了：不改")
	t.eq(p.reason, P07AltarPreview.R_STALE, "原因：变了")
	t.eq(f.run.selected_faith, &"earth", "还奉大地")
	var note: Label = p.find_child("PreviewNote", true, false)
	t.check(note != null and note.visible and note.text == P07AltarPreview.tx("stale"), "写「情况变了，请重新查看」")
	t.check(p.find_children("PreviewLine*", "Label", true, false).is_empty(), "旧预览作废")
	var again: Button = p.find_child("PreviewAgain", true, false)
	t.check(again != null and again.visible, "「重新查看」")
	again.pressed.emit()
	t.check(p.still_valid(), "重看后有效")
	t.check(p.confirm() != "" and f.run.selected_faith == &"brute", "再确认：改了")
	screen.free()
	f.run.dispose()
	# Esc
	var g := Rule._flow(&"earth")
	var s2 := _screen(g, root)
	_select(s2, &"brute")
	_key(s2).pressed.emit()
	t.check(s2.escape() and s2.altar_preview() == null, "Esc：先收起预览")
	t.not_null(_key(s2), "神坛屏还在")
	s2.free()
	g.run.dispose()
	Support.cleanup(Rule.PREFIX)


static func frame_brute_side(t: TestCase, root: Window) -> void:
	t.begin("P07-1N · 奉蛮神：选大地要先看，选日神照旧一步")
	var f := Rule._flow(&"brute")
	var screen := _screen(f, root)
	t.check(_select(screen, &"earth"), "下拉选大地")
	t.eq(_key(screen).text, P07AltarPreview.tx("look"), "大地：「查看改信」")
	t.check(_select(screen, &"sun"), "下拉选日神")
	t.eq(_key(screen).text, UiText.t("altar.convert"), "日神：「改信」")
	_key(screen).pressed.emit()
	t.is_null(screen.altar_preview(), "日神：不弹预览")
	t.eq(f.run.selected_faith, &"sun", "一步改奉日神")
	screen.free()
	f.run.dispose()
	Support.cleanup(Rule.PREFIX)


const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX_FORMAL := "p07_1n_formal"


## 正式出征：万神院开大地、蛮神两座，万神院声望到改信那一档；出发页奉大地、开发试用开关开；
## 先升两级（普通选牌选第一张），走到最近的休息点，选「献祭或特殊操作，二选一」进神坛屏。返回 {g, flow, screen}
static func formal(root: Window, run_seed: int = 21, lang := "") -> Dictionary:
	var g := Formal.game(root, PREFIX_FORMAL)
	if lang != "":
		UiText.lang = lang     # 截图工具用：游戏读设置时会改回默认语言
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	Formal.open_temple(flow, &"brute")
	Formal.open_temple(flow, TempLayers.EARTH)
	var pf := Pantheon.faction()
	if pf != null:
		flow.meta.commissions.rep[String(pf.id)] = maxi(flow.meta.commissions.rep_of(pf.id), 50)
	var run := Formal.depart(g, run_seed, &"", -1, TempLayers.EARTH)
	var out := {"g": g, "flow": flow, "run": run, "screen": null}
	if run == null:
		return out
	var lv := LevelModule.of(run)
	var guard := 0
	while lv.picks_done < 2 and guard < 400:
		guard += 1
		if lv.pending() > 0:
			lv.pick(0)
		else:
			lv.gain(5.0, &"test")
	flow.pick_spawn(run.map.entry_ids[0])
	var best := -1
	var best_d := 1 << 30
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"rest" and not n.is_visited() and dist.has(id) and int(dist[id]) < best_d:
			best_d = int(dist[id])
			best = id
	out["rest"] = best
	if best < 0 or not Support.walk_to(flow, best, GameFlow.Screen.EVENT):
		return out
	var def: EventDef = flow.last_payload.get("def", null)
	var at := -1
	if def != null:
		for i in def.options.size():
			if (def.options[i] as EventOption).outcomes.any(func(o): return o is OpenAltar):
				at = i
	if at < 0 or not flow.choose_event(at):
		return out
	guard = 0
	while GameFlow.is_overlay(flow.screen) and flow.screen != GameFlow.Screen.ALTAR and guard < 6:
		guard += 1
		flow.resume()
	if flow.screen == GameFlow.Screen.ALTAR:
		out["screen"] = g.overlay()
	return out


static func frame_formal_route(t: TestCase, root: Window) -> void:
	t.begin("P07-1N · 正式出征进神坛：万神院声望到改信、开大地蛮神；奉大地出发、走到休息点进神坛 → 「查看改信」→ 确认 → 原补选接上 → 读档一致")
	var r := formal(root)
	var flow: GameFlow = r["flow"]
	var run: RunState = r["run"]
	t.not_null(run, "出发")
	if run == null:
		R_free(r["g"])
		return
	t.check(run.faith_convert and run.faith_temples.has(&"brute"), "本局开放改信，能改奉蛮神（来自万神院声望）")
	var screen = r["screen"]
	t.not_null(screen, "走到休息点 %d 进神坛屏" % int(r.get("rest", -1)))
	if screen == null:
		R_free(r["g"])
		return
	_select(screen, &"brute")
	t.eq(_key(screen).text, P07AltarPreview.tx("look"), "「查看改信」")
	_key(screen).pressed.emit()
	var p: P07AltarPreview = screen.altar_preview()
	t.not_null(p, "预览")
	var lv := LevelModule.of(run)
	var said: Dictionary = p.info.duplicate() if p != null else {}
	t.check(p != null and p.confirm() != "", "确认改信")
	t.eq([run.selected_faith, run.faith_converted], [&"brute", true], "改奉蛮神")
	if not said.is_empty():
		t.eq([int(lv.god_state.get(LevelModule.REPICK_QUAL, 0)), int(lv.god_state.get(LevelModule.REPICK_BASE, 0)), maxi(0, lv.level() - 1 - lv.picks_done)],
			[int(said["repick_qual"]), int(said["repick_base"]), int(said["regular"])], "接回原补选：质变、基础、普通欠的和预览说的一样（%s）" % str([said["repick_qual"], said["repick_base"], said["regular"]]))
		t.check(not (said["lost"] as Dictionary).is_empty() or int(said["repick_qual"]) + int(said["repick_base"]) == 0, "拿掉的牌和补选对得上")
	var g2 := Formal.game(root, PREFIX_FORMAL, true)
	var f2: GameFlow = g2.flow
	t.check(f2.continue_run() and f2.run != null and f2.run.selected_faith == &"brute" and f2.run.faith_converted, "读档：已改奉蛮神，只改过一次")
	if f2.run != null:
		t.eq(LevelModule.of(f2.run).pending(), LevelModule.of(run).pending(), "读档：欠的补选一样")
	R_free(r["g"])
	R_free(g2)
	Support.cleanup(PREFIX_FORMAL)


static func R_free(g: Node) -> void:
	if g != null and is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO
	HeartBreak.owed = 0
