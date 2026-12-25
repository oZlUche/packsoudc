## P04-4 · 悬浮窗的构筑三层说明（[BuildTip]）：短提示写条件和差值；详情分列永久 / 包内 / 本局 / 失效原因；
## 失去效果时点名第二件或跨包；中英文同义，状态有字、差值有箭头和单位
extends RefCounted

const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Build := preload("res://tests/run/test_p04_build.gd")


static func _plain(rows: Array[Dictionary]) -> String:
	return Glossary.strip_bbcode("\n".join(BuildTip.short_lines(rows)))


static func _tip(inst: ItemInstance, board: GridInventory) -> Dictionary:
	return ItemTooltip.describe_full(inst, board)


static func run_solo_rows(t: TestCase) -> void:
	t.begin("P04-4 · 孤王行囊：独占写空格和差值；第二件进包点名；跨包点名；包自己写规则和现在的状态（中英文）")
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var db := Bags._db()
		var board := Build._board()
		var lone := Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
		var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
		var pack_name := Names.of_item(lone)
		var shield_name := Names.of_item(buckler)
		var block := Glossary.stat_name(&"block")
		var text := _plain(BuildTip.rows(buckler, board))
		t.check(text.contains(UiText.t("build.solo") % [pack_name, 4, block, 4]), "%s：盾独占写「空 4 格 → %s +4」（%s）" % [code, block, text])
		t.check(text.contains("✓") and text.contains("→"), "%s：生效有 ✓、差值有箭头" % code)
		var own := _plain(BuildTip.rows(lone, board))
		t.check(own.contains(UiText.t("build.solo_now") % [shield_name, 4, block, 4]), "%s：包自己写现在谁独占、加多少（%s）" % [code, own])
		t.check(own.contains(Glossary.stat_name(&"damage") + " +1") and own.contains(block + " +1") and own.contains(Glossary.stat_name(&"max_armor") + " +5"), "%s：规则列三种主属性" % code)
		t.check(not own.contains("护甲上限"), "%s：不说「护甲上限」" % code)
		var gauze := Bags._put(board, db, &"bandage", Vector2i(2, 0))
		var gauze_name := Names.of_item(gauze)
		text = _plain(BuildTip.rows(buckler, board))
		t.check(text.contains(UiText.t("build.why_crowded") % gauze_name), "%s：第二件进包点名「%s」（%s）" % [code, gauze_name, text])
		t.check(text.contains(UiText.t("build.off") % ""), "%s：写「失效」" % code)
		own = _plain(BuildTip.rows(lone, board))
		t.check(own.contains(shield_name) and own.contains(gauze_name), "%s：包自己点名两件（%s）" % [code, own])
		board.remove(gauze.uid)
		buckler.set_benched(true)
		text = _plain(BuildTip.rows(buckler, board))
		t.check(text.contains(UiText.t("build.why_benched") % shield_name), "%s：停用点名（%s）" % [code, text])
		buckler.set_benched(false)
		board.remove(buckler.uid)
		Bags._put(board, db, &"bag_small", Vector2i(3, 0))
		var plating := Bags._put(board, db, &"shortsword", Vector2i(2, 0), 1)     # 一格在孤王，两格在小包
		if plating != null:
			text = _plain(BuildTip.rows(plating, board))
			t.check(text.contains(UiText.t("build.why_straddle") % Names.of_item(plating)), "%s：跨包点名（%s）" % [code, text])
		else:
			t.check(false, "%s：放不下跨包短剑" % code)
	UiText.lang = lang


static func run_affix_rows(t: TestCase) -> void:
	t.begin("P04-4 · 词条：固定 / 比例直接写差值；贴边、留白写条件，休眠写原因；不在棋盘上只写条件（中英文）")
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var db := Bags._db()
		var board := Build._board(Vector2i(6, 4))
		Bags._put(board, db, &"bag_leather", Vector2i(0, 0))
		var sword := ItemInstance.create(db.get_def(&"broadsword"))
		sword.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "rolls": [{"id": "flat", "value": 1}, {"id": "pct", "value": 5}, {"id": "edge", "value": 2}, {"id": "room", "value": 2}]}
		var dmg := Glossary.stat_name(&"damage")
		var loose := _plain(BuildTip.rows(sword, null))
		t.check(loose.contains(UiText.t("build.flat") % [dmg, 1]) and loose.contains(UiText.t("build.pct") % [dmg, 5]), "%s：固定 +1、比例 +5%%（%s）" % [code, loose])
		t.check(loose.contains(UiText.t("build.cond") % UiText.t("build.edge_need")), "%s：不在棋盘上，贴边只写条件" % code)
		t.check(not loose.contains("✓") and not loose.contains(UiText.t("build.dormant") % ""), "%s：不在棋盘上不写状态" % code)
		t.check(board.place(sword, Vector2i(0, 0)), "%s：剑放进皮包、贴边" % code)
		var on := _plain(BuildTip.rows(sword, board))
		t.check(on.contains(UiText.t("build.edge") % [dmg, 2] + " ✓"), "%s：贴边生效 ✓（%s）" % [code, on])
		var rows := BuildTip.rows(sword, board)
		var room_row: Dictionary = rows.filter(func(r: Dictionary) -> bool: return String(r["text"]).begins_with(UiText.t("build.room") % [dmg, 2]))[0]
		var free := BuildLayers.free_cells(board, board.bag_of(sword.uid))
		t.eq(bool(room_row["ok"]), free >= 2, "%s：留白按包里空 %d 格判" % [code, free])
		var detail := Glossary.strip_bbcode(BuildTip.detail(rows))
		t.check(detail.contains(UiText.t("build.detail")) and detail.contains(UiText.t("build.perm")), "%s：详情有标题和「永久」组" % code)
		# 塞满皮包 → 留白休眠，原因写空几格、要几格
		var fill: Array[ItemInstance] = []
		for y in board.size.y:
			for x in board.size.x:
				var c := Vector2i(x, y)
				if board.bag_at(c) == board.bag_of(sword.uid) and board.cell_uid(c) == GridInventory.EMPTY_UID:
					var g := ItemInstance.create(db.get_def(&"bandage"))
					if board.place(g, c):
						fill.append(g)
		rows = BuildTip.rows(sword, board)
		var off := _plain(rows)
		t.check(off.contains(UiText.t("build.room_short") % [0, 2]), "%s：留白休眠写「只空 0 格，要 ≥ 2」（%s）" % [code, off])
		detail = Glossary.strip_bbcode(BuildTip.detail(rows))
		t.check(detail.contains(UiText.t("build.lost")), "%s：详情有「失效原因」组" % code)
	UiText.lang = lang


static func run_guard_rows(t: TestCase) -> void:
	t.begin("P04-4 · 大地守护：大地 +2、支柱 +1 并点名邻盾、邻盾写谁给的、穹顶没有、不奉大地休眠（中英文）")
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var db := Bags._db()
		var board := Build._earth_board(db)
		var guard := Bags._put(board, db, &"brass_plating", Vector2i(0, 0))
		guard.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
		var gname := UiText.t("build.guard")
		var text := _plain(BuildTip.rows(guard, board, [], &"earth"))
		t.check(text.contains(UiText.t("build.guard_self") % [gname, UiText.t("tip.role_ground"), 2]), "%s：大地 +2（%s）" % [code, text])
		text = _plain(BuildTip.rows(guard, board, [], &""))
		t.check(text.contains(UiText.t("build.dormant") % UiText.t("build.guard_sleep")), "%s：不奉大地写休眠（%s）" % [code, text])
		board.remove(guard.uid)
		board.place(guard, Vector2i(1, 1))
		text = _plain(BuildTip.rows(guard, board, [], &"earth"))
		t.check(text.contains(UiText.t("build.guard_none")), "%s：支柱没邻盾写明（%s）" % [code, text])
		var near := Bags._put(board, db, &"riposte_buckler", Vector2i(2, 1))
		text = _plain(BuildTip.rows(guard, board, [], &"earth"))
		t.check(text.contains(UiText.t("build.guard_give") % [Names.of_item(near), 1]), "%s：支柱点名邻盾（%s）" % [code, text])
		var got := _plain(BuildTip.rows(near, board, [], &"earth"))
		t.check(got.contains(UiText.t("build.guard_get") % [gname, Names.of_item(guard), UiText.t("tip.role_pillar"), 1]), "%s：邻盾写谁给的（%s）" % [code, got])
		board.remove(near.uid)
		board.remove(guard.uid)
		board.place(guard, Vector2i(3, 2))
		text = _plain(BuildTip.rows(guard, board, [], &"earth"))
		t.check(text.contains(UiText.t("build.guard_dome") % UiText.t("tip.role_dome")), "%s：穹顶写没有加成（%s）" % [code, text])
	UiText.lang = lang


static func run_tooltip_wiring(t: TestCase) -> void:
	t.begin("P04-4 · 悬浮窗接线：正文有短提示，详情（build_detail）分列；中英文都没有露出键名；没有构筑层的道具不多一行")
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var db := Bags._db()
		var board := Build._board()
		Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
		var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
		var full := _tip(buckler, board)
		var body := Glossary.strip_bbcode(String(full["body"]))
		t.check(body.contains(UiText.t("build.bag")), "%s：正文有「%s」那行（%s）" % [code, UiText.t("build.bag"), body])
		var detail := Glossary.strip_bbcode(String(full.get("build_detail", "")))
		t.check(detail.contains(UiText.t("build.detail")) and detail.contains(UiText.t("build.bag")), "%s：详情分列（%s）" % [code, detail])
		t.check(not body.contains("build.") and not detail.contains("build."), "%s：没露出键名" % code)
		var knife := Bags._put(board, db, &"knife", Vector2i(4, 0))
		if knife == null:
			Bags._put(board, db, &"bag_small", Vector2i(4, 0))
			knife = Bags._put(board, db, &"knife", Vector2i(4, 0))
		if knife != null:
			var plain := _tip(knife, board)
			t.eq(String(plain.get("build_detail", "")), "", "%s：没有构筑层的道具没有详情" % code)
			t.check(not Glossary.strip_bbcode(String(plain["body"])).contains(UiText.t("build.perm") + " · "), "%s：也没有短提示" % code)
	UiText.lang = lang


static func frame_pinned_detail(t: TestCase, root: Window) -> void:
	t.begin("P04-4 · 固定悬浮窗后展开构筑加成详情，重复展开不重复接")
	var db := Bags._db()
	var board := Build._board()
	Bags._put(board, db, &"lone_king_pack", Vector2i.ZERO)
	var buckler := Bags._put(board, db, &"riposte_buckler", Vector2i.ZERO)
	var w := HoverTip.TipWindow.new(420.0)
	root.add_child(w)
	w.set_item(ItemTooltip.describe_full(buckler, board))
	var raw := func() -> String: return String(w.body.get_meta(&"raw", ""))
	t.check(not String(raw.call()).contains(UiText.t("build.detail")), "没固定：没有详情")
	t.check(String(raw.call()).contains(UiText.t("build.bag")), "没固定：正文有短提示")
	w.pinned = true
	w.show_pinned_details()
	t.check(String(raw.call()).contains(UiText.t("build.detail")), "固定后展开详情")
	t.check(w.body.visible, "正文可见")
	w.show_pinned_details()
	t.eq(String(raw.call()).count(UiText.t("build.detail")), 1, "再展开一次也只有一份")
	w.set_item(ItemTooltip.describe_full(buckler, board))
	t.eq(String(raw.call()).count(UiText.t("build.detail")), 1, "固定着重填一次：还是一份")
	w.queue_free()


static func frame_trial_reasons(t: TestCase, root: Window) -> void:
	t.begin("P04-4 · 自己的装备从背包进试摆：纱布进孤王行囊，比较里点名「纱布也在这个包里」，拿走又回来；可以确认（中英文）")
	const Base := preload("res://tests/run/test_p00_baseline.gd")
	const Preview := preload("res://tests/run/test_action_preview.gd")
	var lang := UiText.lang
	for code in ["zh", "en"]:
		UiText.lang = code
		var c := Base._content()
		var s := Preview._run(c, 5)
		if s == null:
			t.check(false, "开局")
			continue
		s.board.clear()
		Bags._put(s.board, c.items, &"lone_king_pack", Vector2i.ZERO)
		var buckler := Bags._put(s.board, c.items, &"riposte_buckler", Vector2i.ZERO)
		var gauze := ItemInstance.create(c.items.get_def(&"bandage"))
		s.storage.admit(gauze)
		var win := preload("res://ui/game/layout_trial_window.gd").new()
		root.add_child(win)
		win.start(s)
		t.check(win.trial.move(gauze.uid, Vector2i(2, 0), 0), "%s：试放纱布" % code)
		win._refresh()
		var report: String = win._report.text
		var reason := UiText.t("build.why_crowded") % Names.of_item(gauze)
		t.check(report.contains("+ " + Names.of_item(buckler)) and report.contains(reason), "%s：比较里点名第二件（%s）" % [code, reason])
		t.check(report.contains("− " + Names.of_item(buckler)) and report.contains(UiText.t("build.solo") % [Names.of(c.items.get_def(&"lone_king_pack")), 4, Glossary.stat_name(&"block"), 4]), "%s：失去的那行也列出" % code)
		t.check(report.contains("8  ↓  4"), "%s：差值 8 ↓ 4" % code)
		t.check(win.trial.undo(), "%s：撤销" % code)
		win._refresh()
		t.check(not win._report.text.contains(reason), "%s：撤销后不再点名" % code)
		t.check(win.trial.move(gauze.uid, Vector2i(2, 0), 0), "%s：再放一次" % code)
		t.check(win.trial.confirm(), "%s：自己的装备可以确认" % code)
		t.check(s.board.has_item(gauze.uid), "%s：确认后纱布真的进包" % code)
		win._close()
		s.dispose()
	UiText.lang = lang
