extends SceneTree
## 游戏测试 v10.71（PR #1169）：结算屏委托只列这一局有进展的（「已完成」章 / N/M）；局内石板委托行悬停看全名 + 要做的事；长名字省略号。参数 <outdir>
## 新档拒教程 → 测试辅助接三份委托（《提交路标》局外已做 4/5、《协会登记证》0/2、《清出一条路》0/3）→ 出征到地图 → 石板逐行悬停 →
## 真走一步（优先搜索点）→ 石板再看 → 测试辅助撤离 → 结算屏左栏 → 测试辅助把名字换成长名看省略号
const TAG := "RC1171"
const D383 := preload("res://tests/ui/test_departure_383.gd")
##HEAD##
var _q: Array = []
var _hi := 0


func _dismiss() -> bool:
	for n in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and (b.text == "知道了" or b.text.to_lower() == "got it"): _click(b); return true
	return false


func _slate() -> Node:
	for n in root.find_children("*", "", true, false):
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("status_slate_widget.gd") and (n as Control).is_visible_in_tree(): return n
	return null


func _comm_rows() -> Array:
	var s := _slate()
	if s == null: return []
	var cm = s.find_child("Section_commissions", true, false)
	if cm == null: return []
	return cm.rows.get_children()


func _slate_line() -> String:
	var s := _slate()
	if s == null: return "（石板没出来）"
	var cm = s.find_child("Section_commissions", true, false)
	return "委托节 %s 标题「%s %s」行 %s；石板 %s" % [("显示" if cm != null and cm.visible else "不显示"), cm.title_l.text if cm != null else "-", cm.count_l.text if cm != null and cm.count_l.visible else "", str(cm.row_texts()) if cm != null else "-", str((s as Control).get_global_rect())]


func _tip_text() -> String:
	var s := _slate()
	var tip: HoverTip = s.screen.get("_tip") if s != null and s.screen != null else null
	if tip == null: return "（没有悬浮窗对象）"
	return "%s「%s」" % ["显示" if tip.is_visible_in_tree() else "不显示", tip.text().replace("\n", " / ")]


func _assist() -> void:
	var bk := _flow.meta.commissions
	for f in Commissions.factions():
		bk.arrived[String(f.id)] = 0
	for id in Commissions.FEATURES:
		bk.grants[String(id)] = true
	D383._two_menus(_flow)
	bk.entries["cartographers_permit"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 4, "keys": []}
	bk.entries["society_permit"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": []}
	bk.entries["legion_clear_road"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": []}
	_flow.sync_commissions(); _flow.save_meta(); _flow.meta.changed.emit()
	L("测试辅助接了：%s" % str(Array(bk.taken()).map(func(c): return "%s=%s" % [String(c), bk.state_of(c)])))


func _setup_go() -> void:
	var sp: Node = null
	for n in root.find_children("*", "", true, false):
		if n.has_method("step_difficulty") and n.has_method("depart"): sp = n
	if sp == null: return
	var gb = sp.god_book() if sp.has_method("god_book") else null
	if gb != null: sp.close_god_book(); return
	for c in root.find_children("*", "CoachOverlay", true, false):
		(c as CoachOverlay).next(); return
	if sp.needs_spawn(): sp.pick_spawn(sp._preview.entry_ids()[0]); return
	if not sp.next_page(): sp.depart()


func _settle() -> bool:
	var scr := _flow.screen
	if scr == GameFlow.Screen.SEARCH:
		L("　　（搜索点：关掉搜索 close_search = %s）" % str(_flow.close_search())); return false
	if scr == GameFlow.Screen.EVENT:
		if bool(_flow.last_payload.get("briefing", false)): _flow.close_briefing()
		else:
			var top = _game.overlay() if _game.overlay() != null else _game.base()
			if top != null and top.has_method("choose_event"): top.choose_event(0)
			elif top != null and top.has_method("proceed"): top.proceed()
			else: _flow.resume()
		return false
	if scr != GameFlow.Screen.MAP: return false
	for c in root.find_children("*", "CoachOverlay", true, false):
		(c as CoachOverlay).next(); return false
	for p in root.find_children("*", "LevelPickPanel", true, false):
		if (p as Control).is_visible_in_tree(): (p as LevelPickPanel).choose(0); return false
	return true


func _to_map() -> bool:
	var scr := _flow.screen
	if scr == GameFlow.Screen.META:
		if _dismiss(): _wait = 30; return false
		var sb: Button = _ms().get("_new_run_btn")
		if sb != null: sb.pressed.emit()
		_wait = 40; return false
	if scr == GameFlow.Screen.SETUP: _setup_go(); _wait = 20; return false
	if not _settle(): _wait = 10; return false
	if _flow.run.phase == RunState.Phase.PICK_SPAWN:
		_game.base().pick_spawn(_flow.run.map.entry_ids[0]); _wait = 20; return false
	return true


func _mod_line() -> String:
	var mod := CommissionModule.of(_flow.run)
	if mod == null: return "（没有委托模块）"
	return "带进局 %s；这一局记了 %s" % [str(mod.tracked.map(func(t): return "%s 第%d步 已做%d" % [t["id"], t["stage"], t["done"]])), str(mod.rows.map(func(r): return "%s %s" % [r["id"], r["key"]]))]


func _hover_rows(tag: String) -> void:
	var rows := _comm_rows()
	_q.clear()
	for i in rows.size():
		var row := rows[i] as Control
		_q.append([func(): _hover_at(row.get_global_rect().get_center()), 25])
		_q.append([func(): L("　　%s 悬停委托第 %d 行（%s，鼠标拦截 %d）：悬浮窗 %s" % [tag, i + 1, (row.get_child(0) as Label).text, row.mouse_filter, _tip_text()]); shot("%s_hover_%d" % [tag, i + 1]), 5])
		_q.append([func(): _hover_at(Vector2(900, 700)), 60])
	_q.append([func(): _hover_at(Vector2(900, 700)), 20])
	_q.append([func(): L("　　鼠标移开：悬浮窗 %s" % _tip_text()), 5])


func _rows_detail(col: Node) -> String:
	var o := []
	for r in col.get_children():
		if not String(r.name).begins_with("Row_"): continue
		var nm: Label = null
		for c in r.get_children():
			if c is Label: nm = c; break
		var right := "-"
		var st := r.find_child("Stamp", true, false)
		if st != null: right = "章「%s」" % (st.get_child(0) as Label).text
		elif r.get_child_count() >= 3 and r.get_child(2) is Label: right = "「%s」" % (r.get_child(2) as Label).text
		var full := 0.0
		if nm != null: full = nm.get_theme_font("font").get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, nm.get_theme_font_size("font_size")).x
		o.append("%s：名「%s」宽 %.0f 高 %.0f / 全长 %.0f，%d 行%s，右 %s（框 %s），悬停字「%s」，行框 %s" % [String(r.name).trim_prefix("Row_"), nm.text if nm != null else "-", nm.size.x if nm != null else 0.0, nm.size.y if nm != null else 0.0, full, nm.get_line_count() if nm != null else 0, "（截成省略号）" if nm != null and nm.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING and full > nm.size.x + 0.5 else "", right, str((r.get_child(r.get_child_count() - 1) as Control).get_global_rect()), nm.tooltip_text if nm != null else "-", str((r as Control).get_global_rect())])
	return " ｜ ".join(o)


func _process(_d: float) -> bool:
	_f += 1
	if _f % 300 == 0: print("%s ♥ f %d st %d 屏 %d" % [TAG, _f, _st, _flow.screen if _flow != null else -1])
	if _flow == null:
		_flow = _game.flow
		return false
	if _f > 14000: L("超时 st %d 屏 %d" % [_st, _flow.screen]); shot("timeout"); quit(1); return true
	if _wait > 0: _wait -= 1; return false
	var scr := _flow.screen
	if _st < 3:
		if _boot(): _st = 3
		return false
	match _st:
		1000:
			if _q.is_empty(): _st = int(get_meta("after")); return false
			var a: Array = _q.pop_front()
			(a[0] as Callable).call()
			_wait = int(a[1])
		3:
			L("教程做完 %s；委托可见 %s" % [str(_flow.tutorials_done()), str(_flow.commissions_visible())])
			_assist(); _tab("expedition"); _wait = 30; _st = 4
		4:
			if not _to_map(): return false
			L("到地图：%s" % _mod_line())
			L("　　石板：%s" % _slate_line())
			shot("slate_start")
			_hover_rows("start"); set_meta("after", 5); _st = 1000
		5:
			var moves: Array = _flow.run.travel.available_moves()
			var pick := -1
			for mv in moves:
				var n := _flow.run.map.get_node(int(mv))
				if String(NodeEvents.effective_type(n)) == "search" or String(n.type) == "search": pick = int(mv); break
			if pick < 0:
				for mv in moves:
					if not (NodeEvents.effective_type(_flow.run.map.get_node(int(mv))) in [&"battle", &"elite", &"core"]): pick = int(mv); break
			if pick < 0: pick = int(moves[0])
			L("可走 %s；走到 %d（%s）" % [str(moves.map(func(m): return "%d:%s" % [m, String(NodeEvents.effective_type(_flow.run.map.get_node(int(m))))])), pick, String(NodeEvents.effective_type(_flow.run.map.get_node(pick)))])
			_flow.step_to(pick); _wait = 60; _st = 6
		6:
			if scr == GameFlow.Screen.PREBATTLE and not has_meta("pb"):
				set_meta("pb", 1); L("　　走完后进了开战前屏（屏 11）：截图后直接看石板"); shot("prebattle")
			if scr != GameFlow.Screen.PREBATTLE and not _settle(): _wait = 10; return false
			L("走完一步：%s" % _mod_line())
			var mod := CommissionModule.of(_flow.run)
			if mod.progress_here(&"society_permit", 0) == 0:
				for n in _flow.run.map.nodes.values():
					if String((n as MapNode).type) == "search":
						L("　　没走到搜索点：测试辅助记一处登记（on_visit 节点 %d）→ %s" % [(n as MapNode).id, str(mod.on_visit(n))]); break
			_slate().refresh()
			_wait = 20; _st = 7
		7:
			L("　　石板：%s" % _slate_line())
			shot("slate_after_step")
			_hover_rows("step"); set_meta("after", 8); _st = 1000
		8:
			_flow.run.force_extract(); _flow.resume(); _wait = 40; _st = 9
		9:
			if scr == GameFlow.Screen.RESULT:
				L("测试辅助撤离到结算屏：last_commissions %s" % str(_flow.last_commissions))
				_wait = 360; _st = 10; return false
			if scr == GameFlow.Screen.EVENT or scr == GameFlow.Screen.MAP: _settle(); _wait = 10
		10:
			var rs: Node = _game.base()
			var col := rs.find_child("Commissions", true, false)
			L("结算屏：委托段 %s" % ("有" if col != null else "没有"))
			if col != null:
				L("　　委托段字：%s" % _labels_under(col).replace("\n", " / "))
				L("　　逐行：%s" % _rows_detail(col))
				L("　　委托段框 %s；排版 %s" % [str((col as Control).get_global_rect()), _overflow(rs)])
			L("　　局外：%s" % str(["cartographers_permit", "society_permit", "legion_clear_road"].map(func(c): return "%s=%s %s" % [c, _flow.meta.commissions.state_of(StringName(c)), str(_flow.meta.commissions.entry(StringName(c)).get("progress", "-"))])))
			shot("result")
			if col != null:
				var n := 0
				var longs := ["Check the Medicine Packs", "Register the Seed Stock and Report Back to the Growers"] if TranslationServer.get_locale().begins_with("en") else ["核对药包", "把四片高地的矿脉都画进新的勘察图里"]
				for r in col.get_children():
					if not String(r.name).begins_with("Row_"): continue
					for c in r.get_children():
						if c is Label: (c as Label).text = longs[mini(n, longs.size() - 1)]; (c as Label).tooltip_text = (c as Label).text; break
					n += 1
				_wait = 20; _st = 11; return false
			_st = 12
		11:
			var col: Node = _game.base().find_child("Commissions", true, false)
			L("测试辅助把名字换成长名：%s" % _rows_detail(col))
			shot("result_longname")
			var nm: Control = null
			for r in col.get_children():
				if String(r.name).begins_with("Row_"):
					for c in r.get_children():
						if c is Label: nm = c; break
			if nm != null: _hover_at(nm.get_global_rect().get_center())
			_wait = 60; _st = 12
		12:
			shot("result_longname_hover")
			L("完 err=0"); quit(0); return true
	return false
