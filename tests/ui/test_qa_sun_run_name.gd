## QA-Sun-Run「同名装备辨认」：背包里同名的武器不止一件时，借明选择键、已定那一句、战前屏的键都带上它此刻所在的格
## （左上角那一格，从 1 数行、列）；只有一件的照旧只写名字。选择块开着时，正在看的那件在背包上描出原格，收起就收掉。
## 绑定仍按实例编号：挪了位置显示新格，拿出背包就不算已定，不会换成同名的另一件，放回原件又算。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const PREFIX := "qa_sun_run_name"
const Formal := preload("res://tests/run/p04_formal.gd")
const Route := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_sun_run_flow.gd")


## 奉日神、接受了借明的一局，背包里放两把同名武器。返回 {flow, a, b, solo}（a、b 同名，solo 另一件只有一把的武器，没有 = null）
static func _setup() -> Dictionary:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	if f.faith_defs.is_empty():
		f.faith_defs = FaithDef.load_all()
	f.begin(c.chapter, NodeScreens._kit(c), 38)
	f.pick_spawn(f.run.map.entry_ids[0])
	var run := f.run
	Support.follow(run, &"sun")
	P07SunRun.start(run)
	run.sun_run["trial_run"] = run.run_id
	var rows: Array = P07SunRun.receivers(run)["rows"]
	var a: ItemInstance = null
	for row in rows:
		if a == null:
			a = run.board.get_item(int(row["uid"]))
	var b: ItemInstance = ItemInstance.create(a.def) if a != null else null
	if b != null and not run.board.try_add(b, true):
		b = null
	var solo: ItemInstance = null
	for row in P07SunRun.receivers(run)["rows"]:
		var it := run.board.get_item(int(row["uid"]))
		if solo == null and it != null and it.def != a.def:
			solo = it
	return {"flow": f, "a": a, "b": b, "solo": solo}


static func _where(it: ItemInstance) -> String:
	return P07SunRunText.tx("where") % [Names.of_item(it), it.origin.y + 1, it.origin.x + 1]


static func run_labels(t: TestCase) -> void:
	t.begin("QA-Sun-Run 同名辨认 · 同名的两把各带所在格、互不相同；只有一把的只写名字；挪位写新格")
	var s := _setup()
	var f: GameFlow = s["flow"]
	var run := f.run
	var a: ItemInstance = s["a"]
	var b: ItemInstance = s["b"]
	t.check(a != null and b != null, "背包里两把同名武器")
	if a == null or b == null:
		run.dispose()
		Support.cleanup(PREFIX)
		return
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		t.eq(P07SunRun.label_of(run.board, a), _where(a), "%s：第一把带格（%s）" % [lang, _where(a)])
		t.eq(P07SunRun.label_of(run.board, b), _where(b), "%s：第二把带格（%s）" % [lang, _where(b)])
		t.check(P07SunRun.label_of(run.board, a) != P07SunRun.label_of(run.board, b), "%s：两把能分开" % lang)
		if s["solo"] != null:
			t.eq(P07SunRun.label_of(run.board, s["solo"]), Names.of_item(s["solo"]), "%s：只有一把的只写名字" % lang)
	UiText.lang = was
	var rows: Array = P07SunRun.receivers(run)["rows"]
	var by_uid := {}
	for row in rows:
		by_uid[int(row["uid"])] = row
	t.check(by_uid.has(a.uid) and by_uid.has(b.uid), "两把都列出来")
	if by_uid.has(a.uid) and by_uid.has(b.uid):
		t.eq([by_uid[a.uid]["name"], by_uid[a.uid]["label"], by_uid[b.uid]["label"]], [Names.of_item(a), _where(a), _where(b)], "列出来的：名字照旧，叫法带格")
	# 挪到别处：写新格
	var spot := Vector2i(-1, -1)
	var at := a.origin
	if run.board.remove(a.uid) != null:
		for y in run.board.size.y:
			for x in run.board.size.x:
				if spot.x < 0 and Vector2i(x, y) != at and run.board.can_place_item(a, Vector2i(x, y), a.rotation):
					spot = Vector2i(x, y)
		t.check(spot.x >= 0 and run.board.place(a, spot, a.rotation), "第一把挪到 %s" % str(spot))
		t.eq(P07SunRun.label_of(run.board, a), _where(a), "挪了：写新格")
		t.check(_where(a) != P07SunRunText.tx("where") % [Names.of_item(a), at.y + 1, at.x + 1], "新格和原格不一样")
	run.dispose()
	Support.cleanup(PREFIX)


static func run_plan_binds_uid(t: TestCase) -> void:
	t.begin("QA-Sun-Run 同名辨认 · 已定第二把：战前屏写第二把的格；拿出背包不算已定、不换成第一把；放回又算")
	var s := _setup()
	var f: GameFlow = s["flow"]
	var run := f.run
	var a: ItemInstance = s["a"]
	var b: ItemInstance = s["b"]
	if a == null or b == null:
		t.check(false, "背包里两把同名武器")
		run.dispose()
		Support.cleanup(PREFIX)
		return
	run.events.pending_battle = {"node": run.travel.current_id, "content": {"qa": 1}}
	run.sun_run["plan"] = {"battle": P07SunRun.pending_key(run), "uid": b.uid, "name": Names.of_item(b)}
	t.eq(P07SunRun.plan_label(run), _where(b), "已定第二把：写第二把的格")
	var origin := b.origin
	var rot := b.rotation
	t.not_null(run.board.remove(b.uid), "第二把拿出背包")
	t.check(P07SunRun.plan_now(run).is_empty() and P07SunRun.plan_label(run) == "", "拿出：不算已定")
	t.check(P07SunRun.plan_label(run) != _where(a), "不换成同名的第一把")
	t.check(run.board.place(b, origin, rot), "放回原处")
	t.eq([int(P07SunRun.plan_now(run).get("uid", 0)), P07SunRun.plan_label(run)], [b.uid, _where(b)], "放回：还是第二把")
	run.dispose()
	Support.cleanup(PREFIX)


static func frame_pick_keys(t: TestCase, root: Window) -> void:
	t.begin("QA-Sun-Run 同名辨认 · 选择键与已定那一句用带格的叫法；选第二把交出第二把的编号")
	var was := UiText.lang
	UiText.lang = "en"
	var data := {"why": "", "basic": 15.0, "rows": [
		{"uid": 11, "name": "Issue Shortsword", "label": "Issue Shortsword (row 1, col 1)", "why": ""},
		{"uid": 12, "name": "Knife", "label": "Knife", "why": ""},
		{"uid": 13, "name": "Issue Shortsword", "label": "Issue Shortsword (row 4, col 2)", "why": ""}]}
	var pick := P07SunRunPick.new(data)
	root.add_child(pick)
	var texts := [11, 12, 13].map(func(u: int) -> String:
		var k := pick.find_child("SunWeapon_%d" % u, true, false) as Button
		return k.text if k != null else "")
	t.eq(texts, ["Issue Shortsword (row 1, col 1)", "Knife", "Issue Shortsword (row 4, col 2)"], "三枚键：同名的带格")
	(pick.find_child("SunWeapon_13", true, false) as Button).pressed.emit()
	var sent := [0]
	pick.submitted.connect(func(x: int) -> void: sent[0] = x)
	(pick.find_child("SunConfirm", true, false) as Button).pressed.emit()
	t.eq(sent[0], 13, "交出第二把的编号")
	var set_line := pick.find_child("SunSet", true, false) as Label
	t.eq(set_line.text if set_line != null else "", P07SunRun.tx("set") % "Issue Shortsword (row 4, col 2)", "已定那一句写第二把的格")
	pick.free()
	var old := P07SunRunPick.new({"why": "", "basic": 15.0, "rows": [{"uid": 5, "name": "Knife", "why": ""}]})
	root.add_child(old)
	t.eq((old.find_child("SunWeapon_5", true, false) as Button).text, "Knife", "没有叫法的旧数据：照旧写名字")
	old.free()
	UiText.lang = was


static func frame_board_mark(t: TestCase, root: Window) -> void:
	t.begin("QA-Sun-Run 同名辨认 · 正式战前屏：选择块开着时背包上描出正在看的那件，换一件跟着换，收起收掉；同名的键带格")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	Formal.open_temple(flow, Flow.SUN)
	var run := Formal.depart(g, int(Route.ROUTE["seed"]), &"", -1, Flow.SUN)
	if run == null or not flow.pick_spawn(int(Route.ROUTE["entry"])):
		t.check(false, "出发奉日神、选出生点")
		Route._free(g)
		return
	run.sun_run["trial_run"] = run.run_id     # 测试控制：直接算本趟接受了借明（接受的路线见一线 frame_route）
	var target := Flow._next_battle(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到战斗点 %d 的战前屏" % target)
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		Route._free(g)
		return
	var pick: P07SunRunPick = pre.open_sun_pick()
	t.not_null(pick, "弹选择")
	if pick == null:
		Route._free(g)
		return
	t.eq(pre.sun_marked(), [pick.current] if pick.current > 0 else [], "打开：背包上描出正在看的那件")
	var rows: Array = P07SunRun.receivers(run)["rows"]
	var names := {}
	for row in rows:
		names[String(row["name"])] = int(names.get(String(row["name"]), 0)) + 1
	for row in rows:
		var k := pick.find_child("SunWeapon_%d" % int(row["uid"]), true, false) as Button
		var dup := int(names[String(row["name"])]) > 1
		t.check(k != null and (k.text != String(row["name"])) == dup, "%s：%s" % [k.text if k != null else "?", "同名带格" if dup else "只写名字"])
	var other := 0
	for row in rows:
		if other == 0 and String(row["why"]) == "" and int(row["uid"]) != pick.current:
			other = int(row["uid"])
	if other > 0:
		(pick.find_child("SunWeapon_%d" % other, true, false) as Button).pressed.emit()
		t.eq(pre.sun_marked(), [other], "换一件：描边跟着换")
	pre.close_sun_pick()
	t.eq(pre.sun_marked(), [] as Array[int], "收起：描边收掉")
	t.eq(P07SunRun.plan_now(run), {}, "只看不定：没有已定")
	Route._free(g)



## A battle with Borrowed Light lines only: [param a] gives up 1.5, waiting for [param b]; [param b] takes it back
## 背包里没有第三件时，代替「只有一件」的那件（不在棋盘上，也就不在同名表里）
const LONE_UID := 987654321
const LONE_NAME := "Lone"


static func _carry_result(a: int, b: int, hits: Array = []) -> BattleResult:
	var r := BattleResult.new()
	var diff := StatMath.from_float(1.5)
	r.log = [BattleEvent.make(BattleEvent.EFFECT_RESOLVED, StatMath.from_float(1.0), 0, {"effect": P07SunRunText.CARRY_KEY, "act": "give", "uid": a, "recv": b, "diff": diff}),
		BattleEvent.make(BattleEvent.EFFECT_RESOLVED, StatMath.from_float(4.0), 0, {"effect": P07SunRunText.CARRY_KEY, "act": "cash", "uid": b, "diff": diff})] as Array[BattleEvent]
	for i in hits.size():     # damage-labels：本方几件各打一下 9 点物理（普通命中句、伤害统计）
		r.log.append(BattleEvent.make(BattleEvent.DAMAGE, StatMath.from_float(2.0 + i), 1, {"uid": int(hits[i]), "source_side": 0, "type": "physical",
			"raw": StatMath.from_float(9.0), "amount": StatMath.from_float(9.0), "absorbed": 0, "route": DamagePacket.Route.ATTACK}))
	r.duration = StatMath.from_float(6.0)
	return r


## 普通命中句「谁使用什么造成了」那半句（数字之前）
static func _hit_head(actor: String, label: String) -> String:
	return (UiText.t("log.hit") % [actor, label, "§", "§"]).split("§")[0]


static func _text(ls: Array) -> String:
	return "\n".join(ls.map(func(l: Dictionary) -> String: return BattleNarrator.plain(l)))


static func run_log_twins(t: TestCase) -> void:
	t.begin("QA-Sun-Run 战记（裁定 2026-12-16）：借明那几句里同名的两把按开战时的位置写，分别对应让出者与取回者；只有一把照原名；战后挪位不反查；没记位置的旧战记照原名")
	var s := _setup()
	var f: GameFlow = s["flow"]
	var run := f.run
	var a: ItemInstance = s["a"]
	var b: ItemInstance = s["b"]
	var solo: ItemInstance = s["solo"]
	t.check(a != null and b != null, "背包里两把同名武器")
	if a == null or b == null:
		run.dispose()
		Support.cleanup(PREFIX)
		return
	var twins := P07SunRunText.twins(run.board)
	t.eq([twins.get(a.uid, null), twins.get(b.uid, null), solo == null or not twins.has(solo.uid)], [a.origin, b.origin, true], "同名的两把记左上格，只有一把的不记")
	var at_a := a.origin
	var at_b := b.origin
	var was := UiText.lang
	var names := {}
	for lang in ["zh", "en"]:
		UiText.lang = lang
		names = {a.uid: Names.of_item(a), b.uid: Names.of_item(b)}
		if solo != null:
			names[solo.uid] = Names.of_item(solo)
		var give := P07SunRunText.tx("l_give") % [P07SunRunText.where(Names.of_item(a), at_a), "1.5", P07SunRunText.where(Names.of_item(b), at_b)]
		var cash := P07SunRunText.tx("l_cash") % [P07SunRunText.where(Names.of_item(b), at_b), "1.5"]
		var text := _text(BattleNarrator.lines(_carry_result(a.uid, b.uid), ["我", "对手"], [names, {}], [], [twins, {}]))
		t.check(text.contains(give) and text.contains(cash), "%s：让出者、取回者各带开战时的格（%s）" % [lang, text.split("\n")[0]])
		var plain := _text(BattleNarrator.lines(_carry_result(a.uid, b.uid), ["我", "对手"], [names, {}]))
		t.check(plain.contains(P07SunRunText.tx("l_give") % [Names.of_item(a), "1.5", Names.of_item(b)]), "%s：没记位置的旧战记：照原名，不猜" % lang)
		if solo != null:
			var one := _text(BattleNarrator.lines(_carry_result(solo.uid, b.uid), ["我", "对手"], [names, {}], [], [twins, {}]))
			t.check(one.contains(P07SunRunText.tx("l_give") % [Names.of_item(solo), "1.5", P07SunRunText.where(Names.of_item(b), at_b)]), "%s：只有一把的照原名" % lang)
		var one_uid := solo.uid if solo != null else LONE_UID     # 背包里没有别的件时，用一件不在棋盘上的代替「只有一件」
		var one_name := Names.of_item(solo) if solo != null else LONE_NAME
		names[one_uid] = one_name
		var hits := [a.uid, b.uid, one_uid]
		var hit_text := _text(BattleNarrator.lines(_carry_result(a.uid, b.uid, hits), ["我", "对手"], [names, {}], [], [twins, {}]))
		t.check(hit_text.contains(_hit_head("我", P07SunRunText.where(Names.of_item(a), at_a))) and hit_text.contains(_hit_head("我", P07SunRunText.where(Names.of_item(b), at_b))),
			"%s：普通命中句同名两把也带开战时的格" % lang)
		t.check(hit_text.contains(_hit_head("我", one_name)), "%s：普通命中句只有一件的照原名" % lang)
		var hit_old := _text(BattleNarrator.lines(_carry_result(a.uid, b.uid, hits), ["我", "对手"], [names, {}]))
		t.check(hit_old.contains(_hit_head("我", Names.of_item(a))) and not hit_old.contains(P07SunRunText.where(Names.of_item(a), at_a)), "%s：没记位置的旧战记命中句照原名" % lang)
	UiText.lang = was
	names = {a.uid: Names.of_item(a), b.uid: Names.of_item(b)}
	run.board.remove(a.uid)
	var moved := false
	for y in run.board.size.y:
		for x in run.board.size.x:
			if not moved and Vector2i(x, y) != at_a and run.board.place(a, Vector2i(x, y), a.rotation):
				moved = true
	if not moved:
		run.board.place(a, at_a, a.rotation)
	t.check(moved and a.origin != at_a, "战后把让出的那把挪到别处")
	var after := _text(BattleNarrator.lines(_carry_result(a.uid, b.uid), ["我", "对手"], [names, {}], [], [twins, {}]))
	t.check(after.contains(P07SunRunText.where(Names.of_item(a), at_a)) and not after.contains(P07SunRunText.where(Names.of_item(a), a.origin)), "战记仍写开战时的格，不按战后背包反查")
	run.dispose()
	Support.cleanup(PREFIX)


static func frame_view_twins(t: TestCase, root: Window) -> void:
	t.begin("QA-Sun-Run 战记 · 战斗界面：放上开战时那张棋盘后，战记的借明句与伤害统计逐件行带位置；没放棋盘照原名；只辨本方")
	var s := _setup()
	var f: GameFlow = s["flow"]
	var run := f.run
	var a: ItemInstance = s["a"]
	var b: ItemInstance = s["b"]
	if a == null or b == null:
		t.check(false, "背包里两把同名武器")
		run.dispose()
		Support.cleanup(PREFIX)
		return
	var was := UiText.lang
	UiText.lang = "zh"
	var view := BattleView.new()
	root.add_child(view)
	view.play(_carry_result(a.uid, b.uid), ["我", "对手"])
	view.set_item_names(0, {a.uid: Names.of_item(a), b.uid: Names.of_item(b)})
	var before := _text(view.log_lines())
	t.check(before.contains(P07SunRunText.tx("l_give") % [Names.of_item(a), "1.5", Names.of_item(b)]), "还没放棋盘：照原名")
	view.set_board(0, run.board)
	var on := _text(view.log_lines())
	t.check(on.contains(P07SunRunText.tx("l_give") % [P07SunRunText.where(Names.of_item(a), a.origin), "1.5", P07SunRunText.where(Names.of_item(b), b.origin)]),
		"放上开战时的棋盘：让出者与取回者各带位置")
	view.set_board(1, run.board)
	t.eq(view.where_of(1, a.uid, "x"), "x", "对方那张棋盘不记（只辨本方）")
	root.remove_child(view)
	view.queue_free()

	# damage-labels：伤害统计逐件行用同一张开战位置表；汇总行不拆；没放棋盘照原名
	var solo: ItemInstance = s["solo"]
	var one_uid := solo.uid if solo != null else LONE_UID
	var one_name := Names.of_item(solo) if solo != null else LONE_NAME
	var hits := [a.uid, b.uid, one_uid]
	var names := {a.uid: Names.of_item(a), b.uid: Names.of_item(b), one_uid: one_name}
	for board_on in [false, true]:
		var v := BattleView.new()
		root.add_child(v)
		var res := _carry_result(a.uid, b.uid, hits)
		v.play(res, ["我", "对手"])
		v.set_item_names(0, names)
		if board_on:
			v.set_board(0, run.board)
		v.meter.reset()
		for e in res.log:
			v.meter.feed(e)
		var mw := DamageMeterWindow.new()
		mw.item_names = names
		mw.open = true
		root.add_child(mw)
		mw.attach(v)
		mw.refresh()
		var shown: Array = []     # 每行「名字 + 位置」（位置是名字后面单独一块、不截断的字）
		for h in mw.find_children("*", "HBoxContainer", true, false):
			var parts := (h as Node).get_children().filter(func(c: Node) -> bool: return c is Label)
			if parts.is_empty():
				continue
			var full := (parts[0] as Label).text
			var at := (h as Node).get_node_or_null("Cell") as Label
			if at != null:
				full += at.text
				var nl := parts[0] as Label
				t.check(not at.clip_text and not nl.clip_text and nl.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, "伤害统计 · 带位置的那行名字和位置都不截断（%s）" % full)
			shown.append(full)
		var want_a := P07SunRunText.where(Names.of_item(a), a.origin) if board_on else Names.of_item(a)
		var want_b := P07SunRunText.where(Names.of_item(b), b.origin) if board_on else Names.of_item(b)
		var tag := "放上开战棋盘" if board_on else "没放棋盘（旧记录）"
		t.check(shown.has(want_a) and shown.has(want_b), "伤害统计 · %s：同名两把的逐件行写「%s」「%s」" % [tag, want_a, want_b])
		t.check(shown.has(one_name), "伤害统计 · %s：只有一件的照原名" % tag)
		t.check(shown.has(UiText.t("meter." + String(DamageMeter.ITEM))), "伤害统计 · %s：汇总行照旧一行" % tag)
		root.remove_child(mw)
		mw.queue_free()
		root.remove_child(v)
		v.queue_free()
	UiText.lang = was
	run.dispose()
	Support.cleanup(PREFIX)
