## P07-1P 普通选牌时先试摆，再决定是否试用（docs/collaboration/推进/发布/P07-1P.md）：
## 1E 正式路线（种子 38，铆接护板 (1,1) + 钢圆盾 (3,1)）走到附试用的普通选牌 →「先试摆」开借用双盾窗（模态、只有免费试摆、写明借用不影响本局）
## → 窗开着时选牌框的「试用」不认 → 改摆、拖动中退出键先取消拖动、再按退出键才关 → 回到同一批牌和原焦点
## → 候选顺序、重选余次、试用提议、棋盘与库存、编号、存档、局内与全局随机流都没动 → 再进是新的一份 → 连开不重开、重复关闭只回一次
## → 接受后实战与不开试摆的同种子对照局一致；选牌框收起时开着的试摆窗一起关、旧回调不碰现在的界面；借用定义缺了不给键。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_1p_try"


## 1E 路线：到第一次附试用的普通选牌，选牌框开着。返回 {g, flow, run, map, box, a, b}
static func to_offer(root: Window, prefix: String = PREFIX, lang := "") -> Dictionary:
	var g := Formal.game(root, prefix)
	if lang != "":
		UiText.lang = lang
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	Formal.open_temple(flow, TempLayers.EARTH)
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	var out := {"g": g, "flow": flow, "run": run, "map": null, "box": null}
	if run == null:
		return out
	flow.pick_spawn(int(R.ROUTE["entry"]))
	flow.step_to(int(R.ROUTE["source_node"]))
	var a: ItemInstance = R._search_for(flow, run, String(R.ROUTE["source"]))["item"]
	if a != null:
		R._place(run, a.uid, R.ROUTE["source_at"], [Vector2i(1, 1), Vector2i(2, 1)])
	Support.walk_to(flow, int(R.ROUTE["receiver_node"]), GameFlow.Screen.EVENT)
	var b: ItemInstance = R._search_for(flow, run, String(R.ROUTE["receiver"]))["item"]
	if b != null:
		var at: Vector2i = R.ROUTE["receiver_at"]
		R._place(run, b.uid, at, [at, at + Vector2i(1, 0), at + Vector2i(0, 1), at + Vector2i(1, 1)])
	R._battle(g, flow, run)
	Support.settle(flow)
	R._to_normal_pick(LevelModule.of(run))
	if not flow.meta.coach_seen.has("level_pick"):
		flow.meta.coach_seen.append("level_pick")
	var map = g.base()
	map.show_level_pick()
	out["map"] = map
	out["box"] = map.earth_trial_box()
	out["a"] = a.uid if a != null else -1
	out["b"] = b.uid if b != null else -1
	return out


## 本局这一刻：候选、重选余次、试用提议、棋盘与库存、编号、局内随机流
static func snapshot(run: RunState) -> String:
	var lv := LevelModule.of(run)
	var items: Array = []
	for inst: ItemInstance in run.board.items() + run.storage.items():
		items.append([inst.uid, String(inst.def.id), inst.origin, inst.rotation])
	return JSON.stringify([lv.offer(), lv.rerolls_left(), lv.picks_done, P07EarthTrial.window_of(lv), run.earth_trial, items,
		ItemInstance._next_uid, run.rng.to_dict()])


static func _at(w: Window, c: Vector2i) -> Vector2:
	var g: InventoryView = w.get("grid")
	return g.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * g.cell_px


static func _esc(w: Window) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	w.call("_handle", ev)


## 关掉的窗只是排了释放（帧末才走）；测试方法不跨帧，这里替帧末把它释放掉，免得留着占「模态」
static func _gone(w: Node) -> void:
	if w != null and is_instance_valid(w):
		w.free()


static func frame_try_then_decide(t: TestCase, root: Window) -> void:
	t.begin("P07-1P · 选牌框「先试摆」→ 借用双盾窗 → 拖动中退出键先取消拖动 → 再按才关 → 回到同一批牌和原焦点，本局什么都没动 → 再进是新的 → 接受与对照局一致")
	var o := to_offer(root)
	var flow: GameFlow = o["flow"]
	var run: RunState = o["run"]
	var box: EarthTrialBox = o["box"]
	t.not_null(box, "1E 路线：普通选牌附试用")
	if box == null:
		R._free(o["g"])
		return
	var key: Button = box.find_child("TrialTry", true, false)
	t.check(key != null and key.text == EarthTrialBox.try_tx("key"), "「试用」「跳过」旁边多一个次要动作「先试摆」")
	t.check(box.find_child("TrialAccept", true, false) != null and box.find_child("TrialSkip", true, false) != null, "试用、跳过照旧")
	t.check(flow.save(), "存一次")
	var disk := FileAccess.get_file_as_string(flow.save_path)
	var before := snapshot(run)
	var holder := Button.new()     # 打开前拿着焦点的
	holder.focus_mode = Control.FOCUS_ALL
	box.add_child(holder)
	holder.grab_focus()
	var hub := AudioHub.instance()     # 按键音效挑文件和音高本就用全局随机，与试摆无关：这一段静音，只量试摆本身
	var sound_on := hub != null and hub.enabled
	if hub != null:
		hub.enabled = false
	seed(5150)
	var r0 := randi()
	seed(5150)
	key.pressed.emit()
	var w := box.try_window
	t.check(w != null and w.visible and w.exclusive, "开出借用双盾窗（模态：只接受这扇窗的输入）")
	if w == null:
		R._free(o["g"])
		return
	t.eq([w.free_only, w.route, w._routes.visible, w.title], [true, P07EarthDemoWindow.FREE, false, EarthTrialBox.try_tx("title")], "只有免费试摆，标题写借用示例")
	t.check(w.describe(w.current().board).contains(EarthTrialBox.try_tx("lead")), "右栏写「借用示例，不影响本局」，真实收益看选牌框")
	t.check(not w.describe(w.current().board).contains(P07EarthDemoWindow.tx("lead_pair")), "不写「回到单盾」（这里没有单盾底窗）")
	key.pressed.emit()
	t.eq(box.open_try(), w, "连开：不重开第二扇")
	box.answer(true)
	t.check(is_instance_valid(box) and not box.is_queued_for_deletion() and String(run.earth_trial.get("trial_run", "")) == "", "窗开着时选牌框的「试用」不认")
	# 改摆，拖动中退出键
	var bd := w.current()
	var a := P07EarthDemo.guard_uid(bd)
	w.call("_begin", a, Vector2i.ZERO, [] as Array[int])
	w.call("_hover", _at(w, Vector2i(1, 2)))
	w.call("_drop", _at(w, Vector2i(1, 2)))
	t.eq(bd.board.get_item(a).origin, Vector2i(1, 2), "借用的盾移到 (1,2)")
	w.call("_begin", a, Vector2i.ZERO, [] as Array[int])
	_esc(w)
	t.check(is_instance_valid(w) and w.visible and w._uid == 0, "拖动中按退出键：先取消拖动，窗还在")
	var tried := []
	box.tried.connect(func(changed: bool): tried.append(changed))
	_esc(w)
	t.check(box.try_window == null and tried == [true], "再按退出键：只结束这次试摆（改过布局）")
	w._close()
	t.eq(tried.size(), 1, "重复关闭：只回一次")
	t.eq(root.gui_get_focus_owner(), holder, "回到原焦点")
	t.check(o["map"].earth_trial_box() == box and o["map"].level_pick_open(), "回到同一批牌，选牌框和试用还在")
	t.eq(snapshot(run), before, "候选、重选余次、试用提议、棋盘与库存、编号、局内随机流都没动")
	t.eq(randi(), r0, "全局随机流没动")
	if hub != null:
		hub.enabled = sound_on
	_gone(w)
	t.eq(FileAccess.get_file_as_string(flow.save_path), disk, "存档没动")
	# 再进：新的一份
	key.pressed.emit()
	var w2 := box.try_window
	t.check(w2 != null and w2 != w, "再进：新的一扇")
	if w2 != null:
		var bd2 := w2.current()
		t.eq(bd2.board.get_item(P07EarthDemo.guard_uid(bd2)).origin, Vector2i(0, 0), "全新草稿：借用的盾在原处 (0,0)")
		w2.call("_finish")
	t.check(box.try_window == null, "「返回」也只结束试摆")
	_gone(w2)
	# 真实决定：接受
	var w_key := box.window
	box.answer(true)
	t.check(P07EarthTrial.active(run), "退出后照样能试用：本趟生效")
	var lv := LevelModule.of(run)
	o["map"].level_pick_panel().choose(0)
	o["map"].close_level_pick()
	var next := lv.offer().duplicate()
	var p := R._battle(o["g"], flow, run)
	var got := [p.get("earth", []).size(), bool(p.get("earth_found", false))]
	R._free(o["g"])
	# 对照局：同种子，不开试摆，做同样的决定
	var c := to_offer(root, PREFIX + "_c")
	var crun: RunState = c["run"]
	var cbox: EarthTrialBox = c["box"]
	t.check(cbox != null and cbox.window == w_key, "对照局：同一次普通选牌附试用")
	if cbox != null:
		cbox.answer(true)
		c["map"].level_pick_panel().choose(0)
		c["map"].close_level_pick()
		t.eq(LevelModule.of(crun).offer(), next, "下一批和不开试摆的一样")
		var cp := R._battle(c["g"], c["flow"], crun)
		t.eq([cp.get("earth", []).size(), bool(cp.get("earth_found", false))], got, "实战一样（事件数、首次发现）")
	R._free(c["g"])
	Support.cleanup(PREFIX)
	Support.cleanup(PREFIX + "_c")


static func frame_close_and_missing(t: TestCase, root: Window) -> void:
	t.begin("P07-1P · 选牌框收起时试摆窗一起关、旧回调不碰界面；跳过照常；借用定义缺了不给键，三张牌与试用照旧")
	var o := to_offer(root)
	var box: EarthTrialBox = o["box"]
	if box == null:
		t.check(false, "1E 路线")
		R._free(o["g"])
		return
	box.open_try()
	var w := box.try_window
	t.not_null(w, "开着试摆窗")
	var pick: Node = o["map"]._level_pick
	o["map"].close_level_pick()
	_gone(pick)     # 帧末释放选牌框
	t.check(w == null or not is_instance_valid(w) or w.is_queued_for_deletion(), "选牌框收起：试摆窗一起关")
	_gone(w)
	o["map"].show_level_pick()
	var box2: EarthTrialBox = o["map"].earth_trial_box()
	t.check(box2 != null and box2 != box, "重开选牌：新的试用块（同一时机）")
	if box2 != null:
		box2.open_try()
		var w2 := box2.try_window
		var at := box2._situation()
		LevelModule.of(o["run"]).gain(0.0, &"test")
		var fired := []
		box2.tried.connect(func(changed: bool): fired.append(changed))
		var other := Window.new()     # 另一扇（比如更早那扇）的回调
		box2._try_ended(false, other, at)
		other.free()
		t.check(box2.try_window == w2 and fired.is_empty(), "别的窗的旧回调：不动现在开着的这扇")
		box2._try_ended(false, w2, {"run": "other"})
		t.check(box2.try_window == null and fired.is_empty(), "局面对不上的回调：只认窗已关，不碰现在的界面（不回焦点、不发信号）")
		t.eq(box2._situation(), at, "选牌框局面没变")
		if w2 != null and is_instance_valid(w2):
			w2.on_end = Callable()
			w2._close()
		_gone(w2)
		box2.answer(false)
		t.eq(String(o["run"].earth_trial.get("skipped_window", "")), at["window"], "跳过照常")
	R._free(o["g"])
	Support.cleanup(PREFIX)
	# 借用定义缺了
	var m := to_offer(root)
	var flow: GameFlow = m["flow"]
	if m["box"] == null:
		R._free(m["g"])
		return
	m["map"].close_level_pick()
	var real := flow.run.items
	var thin := ItemDatabase.new()
	for id in real.all_ids():
		if StringName(id) != P07EarthDemo.SHIELD:
			thin.register(real.get_def(id))
	flow.run.items = thin
	t.check(not P07EarthDemo.available(thin), "前提：没有借用的盾")
	m["map"].show_level_pick()
	var bx: EarthTrialBox = m["map"].earth_trial_box()
	t.check(bx != null and bx.find_child("TrialTry", true, false) == null, "借用定义缺了：不给「先试摆」")
	t.check(bx != null and bx.find_child("TrialAccept", true, false) != null, "试用照旧")
	t.is_null(bx.open_try() if bx != null else null, "打不开")
	flow.run.items = real
	R._free(m["g"])
	Support.cleanup(PREFIX)
