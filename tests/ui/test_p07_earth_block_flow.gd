## P07-L1-02 看懂双盾的有效格挡 · 界面：
## 1E 正式路线（种子 38，铆接护板 (1,1) 守护、钢圆盾 (3,1)）走到附试用的普通选牌 → 试用提议里多一行「当前有效格挡 X → 采用后 Y」
## → 【为什么】展开最高那层是哪件、为什么只看它 → 展开收起都不动本局 → 接受后真实编译交战斗侧取层 = 那一行的 Y；
## →「先试摆」的借用双盾窗：两面钢圆盾 7 贴着放，有效格挡原规则 8 → 试用 9（手算：8、8 → 7、9）。
extends RefCounted

const P := preload("res://tests/ui/test_p07_1p_try_layout.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_l1_02_block"


## 本局现在的有效格挡（编译交战斗侧取最高层）
static func _top(run: RunState) -> int:
	return int(P07EarthBlock.side_of(run.compile_player(true), run.board)["top"])


static func frame_invite(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-02 · 试用提议：当前有效格挡 → 采用后，【为什么】展开收起不动本局；接受后实际编译 = 那一行")
	UiText.lang = "zh"
	var o := P.to_offer(root, PREFIX)
	var g: Node = o["g"]
	var run: RunState = o["run"]
	var box: EarthTrialBox = o["box"]
	t.not_null(box, "普通选牌附试用")
	if box == null or run == null:
		R._free(g)
		Support.cleanup(PREFIX)
		return
	var a := int(o["a"])
	var b := int(o["b"])
	t.eq(R._grants(run, a, b), [1, 1], "现在：护板自得 1、钢圆盾 1")
	var now := _top(run)
	var res := P07EarthBlock.for_run(run, a)
	t.eq(int(res["now"]["top_uid"]), b, "现在最高的是钢圆盾那层")
	t.eq(int(res["after"]["top"]), now + 1, "采用后：钢圆盾再多 1（护板自己那 +1 给它），最高层 +1")
	var line := box.find_child("TrialBlockLine", true, false) as Label
	t.check(line != null and line.text == P07EarthBlock.tx("line") % [now, now + 1], "提议里一行：当前有效格挡 %d → 采用后 %d" % [now, now + 1])
	var why := box.find_child("TrialWhy", true, false) as Control
	var key := box.find_child("TrialWhyKey", true, false) as Button
	t.check(why != null and not why.visible and key != null, "【为什么】默认收着")
	var before := P.snapshot(run)
	var disk := FileAccess.get_file_as_string(o["flow"].save_path)
	if key != null:
		key.pressed.emit()
	var texts: Array = why.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) if why != null else []
	var steel := Names.of(run.board.get_item(b).def)
	t.check(why != null and why.visible and texts.size() >= 3, "展开")
	t.check(texts.size() >= 3 and String(texts[0]).contains(steel) and String(texts[0]).ends_with(" %d" % now) and String(texts[1]).contains(steel) and String(texts[1]).ends_with(" %d" % (now + 1)),
		"现在最高：钢圆盾 %d；采用后最高：钢圆盾 %d（%s）" % [now, now + 1, str(texts)])
	t.check(texts.has(P07EarthBlock.tx("rule")), "写明格挡不相加、只用最高一层")
	if key != null:
		key.pressed.emit()
	t.check(why != null and not why.visible and key.text == P07EarthBlock.tx("why"), "再点收起")
	t.eq(P.snapshot(run), before, "展开收起：候选、试用提议、棋盘、编号、局内随机流都没动")
	t.eq(FileAccess.get_file_as_string(o["flow"].save_path), disk, "存档没动")
	box.answer(true)
	t.check(P07EarthTrial.active(run), "接受试用")
	t.eq(R._grants(run, a, b), [0, 2], "接受后：护板 0、钢圆盾 2")
	t.eq(_top(run), now + 1, "接受后真实编译交战斗侧取层 = 那一行的采用后")
	t.eq(String(P07EarthBlock.for_run(run, a)["mode"]), P07EarthBlock.MODE_REVERT, "已在分担：比的是回到原规则")
	R._free(g)
	Support.cleanup(PREFIX)


static func frame_try_window(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-02 · 先试摆（借用双盾窗）：两面钢圆盾贴着，有效格挡原规则 8 → 试用 9；拉开后不写")
	UiText.lang = "zh"
	var o := P.to_offer(root, PREFIX)
	var g: Node = o["g"]
	var box: EarthTrialBox = o["box"]
	if box == null:
		t.check(false, "普通选牌附试用")
		R._free(g)
		Support.cleanup(PREFIX)
		return
	var w := box.open_try()
	t.not_null(w, "开借用双盾窗")
	if w == null:
		R._free(g)
		Support.cleanup(PREFIX)
		return
	var trial = w.current()
	var a := P07EarthDemo.guard_uid(trial)
	var b := P07EarthDemo.other_uid(trial)
	var ia: ItemInstance = trial.board.remove(a)
	var ib: ItemInstance = trial.board.remove(b)
	t.check(trial.board.place(ia, Vector2i(1, 1)) and trial.board.place(ib, Vector2i(3, 1)), "借用布局：守护盾 (1,1)、另一面 (3,1) 贴着")
	var text: String = w.describe(trial.board)
	t.check(text.contains(P07EarthBlock.tx("line_demo") % [8, 9]), "有效格挡：原规则 8 → 试用 9")
	trial.board.remove(b)
	trial.board.place(ib, Vector2i(5, 1))
	t.check(not w.describe(trial.board).contains(P07EarthBlock.tx("line_demo").get_slice("%", 0)), "拉开（没有邻盾）：不写有效格挡")
	w._close()
	R._free(g)
	Support.cleanup(PREFIX)


static func frame_after_battle(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-02 · 战后明细：一场真实普通传递，钢圆盾那层确有命中，护板那层未触发；点开收起不动本局")
	UiText.lang = "zh"
	const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
	var o := U.route(root, PREFIX)
	var g: Node = o["g"]
	var flow: GameFlow = o["flow"]
	var run: RunState = o["run"]
	if run == null:
		t.check(false, "1E 路线摆好两面盾")
		R._free(g)
		Support.cleanup(PREFIX)
		return
	var a: int = (o["a"] as ItemInstance).uid
	var b: int = (o["b"] as ItemInstance).uid
	var top := _top(run)
	var p := R._battle(g, flow, run)
	var ev: Array = p.get("earth", [])
	t.eq(ev.size(), 1, "实战：一条普通传递")
	var screen = g.overlay()
	var box: BattleFactsBox = screen.view().earth_box() if screen != null and screen.view() != null else null     # QA-Earth-Facts：大地守护那几行在「继续」右边自己那一块
	t.not_null(box, "战后事实那一块")
	if box == null or ev.size() != 1:
		R._free(g)
		Support.cleanup(PREFIX)
		return
	var key := box.find_child("BlockDetailKey", true, false) as Button
	var detail := box.find_child("BlockDetail", true, false) as Control
	t.check(key != null and detail != null and not detail.visible, "大地守护那一行下面有【明细】，默认收着")
	var before := P.snapshot(run)
	var disk := FileAccess.get_file_as_string(flow.save_path)
	if key != null:
		key.pressed.emit()
	t.check(detail != null and detail.visible, "点开")
	var lines: Array = detail.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text) if detail != null else []
	var steel := Names.of(run.board.get_item(b).def)
	var plate := Names.of(run.board.get_item(a).def)
	t.check(lines.size() == 4, "两面盾各两行（%s）" % str(lines))
	if lines.size() == 4:
		t.eq(lines[0], P07EarthBlock.tx("detail_layer") % [steel, top - 1, top, "+1"], "钢圆盾：格挡层 %d → %d（大地守护 +1）" % [top - 1, top])
		t.check(String(lines[1]).begins_with(P07EarthBlock.tx("detail_hit").get_slice("%", 0)), "钢圆盾这一层本场确有命中（%s）" % lines[1])
		t.check(String(lines[2]).begins_with(plate) and String(lines[2]).ends_with("+1）"), "护板：格挡层变化，大地守护 +1（%s）" % lines[2])
		t.eq(lines[3], P07EarthBlock.tx("detail_none"), "护板那一层不是最高，本场未触发")
	var rows: Array = (box.facts().filter(func(f: Dictionary) -> bool: return f.get("kind", "") == PostBattleFacts.EARTH)[0] as Dictionary).get("block", [])
	if rows.size() == 2:
		var hits := int(rows[0]["hits"])
		t.check(hits > 0 and int(rows[0]["blocked"]) > 0 and int(rows[0]["blocked"]) <= hits * top, "命中次数 %d、挡下 %d 点，不超过次数 × 这一层（%d）" % [hits, int(rows[0]["blocked"]), top])
	if key != null:
		key.pressed.emit()
	t.check(detail != null and not detail.visible, "再点收起")
	t.eq(P.snapshot(run), before, "点开收起：棋盘、编号、局内随机流、试用状态都没动")
	t.eq(FileAccess.get_file_as_string(flow.save_path), disk, "存档没动")
	R._free(g)
	Support.cleanup(PREFIX)
