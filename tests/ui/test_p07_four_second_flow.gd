## P07-L1-22 A2 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开，我方生命上限 10000；十牌与两处暗记构造持有）：
## 走进目标 → 战前屏原侦察一行（敌方首击）保留，下面多一块「前 4 秒 · 估算 ▶」，收着只写敌方首动 → 展开见四行与省略项 →
## 收起 / 再展开 / Esc 收起不重算、不碰次数和存档，Esc 后焦点回开关、仍在战前屏 → 拖起一件再取消：拖着不算、取消后与参照相同 →
## 拿走最先出手的武器（落定）：我方首动标延后 / 换了一件 → 放回原处：与参照相同 → 换敌：新参照 → 开战：这一块随页面消失。
## 另：开关关着、非安德烈乌斯没有这一块；英文文本。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Ten := preload("res://tests/ui/test_p07_andreus_ten_flow.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
const F := preload("res://core/run/p07/p07_four_second.gd")
const E := preload("res://tests/run/test_p07_encounter_actions.gd")


## 出发、持牌、两处暗记（洞察 2）、走进目标的战前屏；返回 [游戏, 目标, 战前屏]（失败 = []）
static func _page(t: TestCase, root: Window, on: bool = true) -> Array:
	var got := Ten._beside(root, on)
	t.check(not got.is_empty(), "出发、站到目标旁边")
	if got.is_empty():
		return []
	var g: Node = got[0]
	var flow: GameFlow = g.flow
	var tgt: MapNode = got[3]
	TT._hold(flow.run, ["01P4", "01S3", "01S1"])
	if on:
		P07AndreusTen._foe_for(flow.run, tgt)["marks"] = [1, 2]     # 构造：两处暗记 = 洞察 2
	t.check(Support.walk_to(flow, tgt.id, GameFlow.Screen.PREBATTLE), "走进目标 %d" % tgt.id)
	return [g, tgt, g.overlay()]


## 估算那一块：12-25 起只在探察页摆，这里挂在战前屏上试它自己的规则
static func _panel(pre: Node, run: RunState, tgt: MapNode) -> P07FourSecondPanel:
	var four := P07FourSecondPanel.for_page(run, tgt, pre._inv.drag_layer())
	if four != null:
		pre.add_child(four)
	return four


## 重算一次，并且这一次不占正式物品编号
static func _refresh(t: TestCase, four: P07FourSecondPanel) -> void:
	var uid0 := ItemInstance._next_uid
	four.refresh()
	t.eq(ItemInstance._next_uid, uid0, "重算不占物品编号（%d）" % uid0)


static func _board(run: RunState) -> String:
	return _board_of(U.snapshot(run))


## 快照里只取物品与位置那一段
static func _board_of(snap: String) -> String:
	return JSON.stringify((JSON.parse_string(snap) as Array)[0])


static func _texts(four: P07FourSecondPanel) -> Array:
	var out: Array = []
	for c in four.scroll().get_child(0).get_children():
		out.append([String(c.name), (c as Label).text])
	return out


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-22 A2 · 战前屏「前 4 秒」：收着一行、展开四行；收放与 Esc 只读；拖着不算、取消不变；落定的换装标提前延后与原因；换敌换参照；开战后消失")
	var was := UiText.lang
	UiText.lang = "zh"
	var got := _page(t, root)
	if got.is_empty():
		UiText.lang = was
		return
	var g: Node = got[0]
	var flow: GameFlow = g.flow
	var run := flow.run
	var tgt: MapNode = got[1]
	var pre = got[2]
	t.is_null(pre.find_child("FourSecond*", true, false), "作者 12-25：战前屏不摆估算")
	var four := _panel(pre, run, tgt)
	t.not_null(four, "安德烈乌斯、开关开、固定战点：有「前 4 秒」")
	if four == null:
		R._free(g)
		UiText.lang = was
		return
	t.not_null(pre.ten_note(), "原侦察一行（敌方首击）保留")
	var ten: Array = pre.ten_note().lines()
	t.check(ten.any(func(x: String) -> bool: return x.contains("洞察 2/5") and x.contains("敌方首击")), "侦察一行：%s" % " / ".join(ten))
	var est := F.of_run(run, tgt)
	t.eq(four.ref["rows"], est["rows"], "参照 = 这一刻的估算（同一组公开条件重算一样）")
	t.eq([four.expanded, four.rows_box().visible, four.toggle_button().text], [false, false, "前 4 秒 · 估算 ▶"], "收着：只有开关和一行")
	t.eq(four.summary(), F.row_text(est["rows"][F.FOE_FIRST]), "收着那一行 = 敌方首动：%s" % four.summary())
	t.eq(String(est["rows"][F.FOE_FIRST]["why"]), F.W_INSIGHT, "敌方首动带洞察推迟")
	var save0 := JSON.stringify(run.to_dict())
	var snap0 := U.snapshot(run)
	var chances := P07EncounterActions.chances(run)
	var started := BattleSim.started
	var run_rng := run.rng.to_dict()
	four.toggle()
	var rows := _texts(four)
	t.eq([four.expanded, four.rows_box().visible, rows.size() >= 5, four.toggle_button().text], [true, true, true, "前 4 秒 · 估算 ▼"], "展开：四行 + 省略项")
	t.eq([String(rows[0][0]), String(rows[3][0]), String(rows[rows.size() - 1][0])], ["Row_foe_first", "Row_me_hurt", "Omit"], "行的次序：敌方首动 … 首次掉血、省略项在末行")
	t.eq(String(rows[rows.size() - 1][1]).begins_with(F.tx("omit")), true, "省略项：%s" % rows[rows.size() - 1][1])
	for r in rows.slice(0, 4):
		t.check(not String(r[1]).contains("（"), "没换装：不标变化 · %s" % r[1])
	four.toggle()
	four.toggle()
	four.scroll().grab_focus()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	t.eq([four.expanded, four.toggle_button().has_focus(), flow.screen], [false, true, GameFlow.Screen.PREBATTLE], "Esc：收起、焦点回开关、仍在战前屏")
	t.eq([four.computed, JSON.stringify(run.to_dict()) == save0, U.snapshot(run) == snap0, P07EncounterActions.chances(run), BattleSim.started],
		[1, true, true, chances, started], "展开、收起、Esc：不重算，存档、物品编号、随机流、次数、战斗计数都不动")
	four.set_expanded(true)
	# 拖起一件再取消：拖着不读半截的摆法，取消后与参照相同
	var inv: Control = pre._inv
	var mine := int(est["rows"][F.ME_FIRST]["uid"])
	t.check(mine != 0 and run.board.has_item(mine), "我方首动那件在背包里（%s）" % est["rows"][F.ME_FIRST]["name"])
	U.grab(inv, mine)
	var drag: DragLayer = inv.drag_layer()
	t.check(drag.is_dragging(), "拿起来了")
	_refresh(t, four)
	t.eq(four.computed, 1, "拖着：不重算")
	drag.cancel()
	_refresh(t, four)
	t.eq([four.computed, four.now["rows"] == four.ref["rows"]], [2, true], "取消：重算一次，与参照相同")
	t.check(_texts(four).slice(0, 4).all(func(r: Array) -> bool: return not String(r[1]).contains("（")), "取消：不标变化")
	# 拿走最先出手的那件（落定）：我方首动变化，标原因
	var inst := run.board.get_item(mine)
	var at := inst.origin
	var rot := inst.rotation
	run.board.remove(mine)
	_refresh(t, four)
	var d: Dictionary = four.diff[F.ME_FIRST]
	t.check(String(d["move"]) in ["later", "gone"] or String(d["why"]) == "item", "拿走 %s：我方首动 %s（%s）" % [inst.def.id, d["move"], d["why"]])
	var line := String(four.lines()[1])
	t.check(line.contains("（") and line.contains(F.move_text(d)), "那一行括上变化：%s" % line)
	t.eq(four.ref["rows"], est["rows"], "参照不变（仍是打开时）")
	run.board.place(inst, at, rot)
	_refresh(t, four)
	t.eq([four.now["rows"] == four.ref["rows"], (four.diff.values().filter(func(x: Dictionary) -> bool: return String(x["move"]) != "same")).size()],
		[true, 0], "放回原处：与参照相同、不标变化")
	# 换敌（构造：同一点换强度档）：新参照
	var old := int(tgt.content.get("strength", 0))
	tgt.content["strength"] = old + 1
	_refresh(t, four)
	t.check(four.ref == four.now and four.diff.values().all(func(x: Dictionary) -> bool: return String(x["move"]) in ["same", "unknown"]), "换敌：旧参照不沿用，以新敌人为参照")
	tgt.content["strength"] = old
	t.eq([_board(run) == _board_of(snap0), run.rng.to_dict(), P07EncounterActions.chances(run), BattleSim.started], [true, run_rng, chances, started],
		"整理放回、重算之后：物品与位置、随机流、次数、战斗计数不动（每次重算不占物品编号见上；战前屏自己每次整理多占 5 个编号，原有，不归本卡）")
	pre.start_battle()
	t.check(flow.screen != GameFlow.Screen.PREBATTLE, "开战：离开战前屏")
	R._free(g)
	UiText.lang = was


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("LIVE-SIGHT-01 · 试用开关关着也有「前 4 秒」；别的角色也有，十牌那几项不出现")
	var got := _page(t, root, false)
	if not got.is_empty():
		t.check(got[2] != null and _panel(got[2], (got[0].flow as GameFlow).run, got[1]) != null, "开关关：照样有")
		R._free(got[0])
	var f := E._begin(TT._content(), &"marcus", true)
	if f != null:
		var tgt := E._point(f.run)
		t.check(F.shown(f.run, tgt), "马库斯：也给")
		var est := F.of_run(f.run, tgt)
		t.check(not bool(est.get("rush", false)), "马库斯：没有抢先一步")
		t.eq(int(est.get("insight", 0)), 0, "马库斯：没有十牌侦察")


static func frame_en(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-22 A2 · 英文：开关、四行、省略项")
	var was := UiText.lang
	var got := _page(t, root)
	if got.is_empty():
		return
	UiText.lang = "en"
	var four := _panel(got[2], (got[0].flow as GameFlow).run, got[1])
	four.set_expanded(true)
	var rows := _texts(four)
	t.eq(four.toggle_button().text, "First 4 s · estimate ▼", "开关")
	t.check(String(rows[0][1]).begins_with("Foe acts · ") and String(rows[1][1]).begins_with("You act"), "四行英文：%s / %s" % [rows[0][1], rows[1][1]])
	t.check(String(rows[rows.size() - 1][1]).begins_with("Ignores crits"), "省略项：%s" % rows[rows.size() - 1][1])
	R._free(got[0])
	UiText.lang = was

